extends RefCounted
## A travelling encounter belongs to the expedition. Use class slots for the
## escort so changing peer IDs on rejoin cannot hand a companion to a stranger.
const Art:=preload("res://scripts/fort_trail_art.gd")
const LIGHT:=0
const MOTH:=1
const CART:=2
const CHIMES:=3
const TITLES:=["The lantern run","Wings of gold","A wheel short","The singing stones"]
const HELP:=["Light the three signal lamps in any order. Once you touch the first flame, you have 35 seconds to finish.","Meet the golden moth and bring it back inside the hearth gates. The light waits on the road if its guide goes down.","A wheel has split on the merchant's wagon. Carry three wood in your own pack and use it to mend the cart.","The chimes remember an ancient tune. Read the order below, then play the matching stones. A wrong note restarts the tune."]
const NOTES:=["Sun","Tide","Rose"]
const TONES:=[Color("#ffc062"),Color("#55efdb"),Color("#ff7bba")]
const ORDERS:=[[2,0,1],[0,2,1],[1,0,2],[1,2,0],[2,1,0],[0,1,2]]
var w:FortWorld
var art:Art
var current:Dictionary={}
var sequence:=0
var finished:=0
var next_at:=14.

func _init(world:FortWorld)->void:
	w=world
	art=Art.new(w)

func live()->bool:return not current.is_empty()
func leader()->int:return int(current.get("slot",-1))
func state()->Dictionary:
	return {"current":current.duplicate(true),"sequence":sequence,"finished":finished,"next":next_at}

static func valid(data:Variant)->bool:
	if not data is Dictionary or not data.get("current") is Dictionary:return false
	for k in ["sequence","finished"]:
		if not data.get(k) is int or data[k]<0:return false
	if not FortSave.number(data.get("next")):return false
	var e:Dictionary=data.current
	if e.is_empty():return true
	if not e.get("kind") in [LIGHT,MOTH,CART,CHIMES] or not e.get("points") is Array:return false
	if not e.get("mask") is int or e.mask<0 or e.mask>=7:return false
	if not e.get("slot") is int or e.slot< -1 or e.slot>=GameData.MAX_PLAYERS:return false
	if not e.get("order") is int or e.order not in range(ORDERS.size()) or not FortSave.number(e.get("limit")):return false
	if e.kind!=MOTH and e.slot!=-1:return false
	if e.kind in [MOTH,CART] and e.mask!=0:return false
	if e.points.size()!=(3 if e.kind in [LIGHT,CHIMES] else 1):return false
	for p in e.points:
		if not p is Vector3 or not p.is_finite() or p.length()>690.:return false
	return true

func receive(data:Dictionary,_restoring:bool)->void:
	current=data.get("current",{}).duplicate(true)
	sequence=data.get("sequence",0)
	finished=data.get("finished",0)
	next_at=data.get("next",14.)
	art.sync(self)

func changed()->void:
	art.sync(self)
	w.roads.changed()

func reset(delay:float)->void:
	current={}
	next_at=w.clock+delay
	art.sync(self)

func available(pos:Vector3,wide:bool)->bool:
	if pos.y<FortGround.WATER+.6 or pos.length()>w.frontier_radius()-3.:return false
	var radius:=2. if wide else 1.13
	for p in w.players.values():
		if FortGround.flat(p.position,pos)<radius+1.8:return false
	for offset in [Vector3.RIGHT,Vector3.LEFT,Vector3.FORWARD,Vector3.BACK]:
		if absf(FortGround.on(pos+offset*radius).y-pos.y)>.55:return false
	for s in w.scenery_keepouts:
		if FortGround.flat(s.pos,pos)<s.radius+radius:return false
	for r in w.resource_nodes.values():
		if r.amount>0 and r.node.position.distance_squared_to(pos)<pow(radius+1.25,2):return false
	for d in w.defenses.values():
		if FortGround.flat(d.node.position,pos)<3.1+radius:return false
	for k in w.pieces.pieces:
		if FortGround.flat(FortPieces.place(k),pos)<2.8+radius:return false
	for s in w.expedition.realms.shrines:
		if FortGround.flat(s.node.position,pos)<4.+radius:return false
	return true

func find_plot(kind:int)->Array:
	var rng:=RandomNumberGenerator.new()
	rng.seed=w.expedition.seed_value+sequence*1229+w.wave*37
	var extent:float=w.frontier_radius()-12.
	var center:=Vector3.ZERO
	# Follow the party into newly opened country instead of spawning every
	# encounter at the far edge of an already enormous map.
	for p in w.players.values():
		if p.health>0 and p.position.length_squared()>center.length_squared():center=p.position
	var size:=1 if kind in [CART,MOTH] else 3
	for i in 48:
		var heading:=rng.randi_range(0,3)*PI*.5
		var distance:=rng.randf_range(33.,minf(extent,64.))
		var site:=Vector3(rng.randf_range(3.8,8.3)*(-1. if i%2 else 1.),0,-distance).rotated(Vector3.UP,heading)
		if center.length()>54. and i<30:
			heading=rng.randf_range(0.,TAU)
			site=center+Vector3.FORWARD.rotated(Vector3.UP,heading)*rng.randf_range(17.,36.)
		if FortGround.flat(site,Vector3.ZERO)<28.:continue
		var spots:Array=[]
		var span:=6. if kind==LIGHT else 2.72
		for j in size:
			var delta:=Vector3.ZERO if size==1 else Vector3.RIGHT.rotated(Vector3.UP,heading+TAU*j/3.)*span
			var here:=FortGround.on(site+delta)
			if not available(here,kind==CART):break
			spots.append(here)
		if spots.size()==size:return spots
	return []

# The first circuit teaches each event. Later circuits shuffle the stops,
# with no repeats across the boundary and all four guaranteed each time.
func next_kind()->int:
	if sequence<4:return sequence
	var circuit:=sequence/4
	var offset:=posmod(w.expedition.seed_value,3)
	var order:Array=[[1,3,0,2],[0,2,1,3],[1,2,3,0]][posmod(circuit-1+offset,3)]
	return order[sequence%4]

func start()->void:
	if live() or w.is_night:return
	var kind:=next_kind()
	var points:=find_plot(kind)
	if points.is_empty():next_at=w.clock+10.;return
	sequence+=1
	current={"kind":kind,"points":points,"slot":-1,"limit":0.,"mask":0,"order":posmod(w.expedition.seed_value+sequence/4,ORDERS.size())}
	changed()
	w.broadcast("recv_notice",["On the road   /   %s    ·    N  Track event"%TITLES[kind]])

func order()->Array:return ORDERS[current.order]
func tune()->String:return "%s   ›   %s   ›   %s"%[NOTES[order()[0]],NOTES[order()[1]],NOTES[order()[2]]]
func steps()->int:
	var total:=0
	for j in 3:
		if current.mask&(1<<j):total+=1
	return total

func target(pos:Vector3)->Vector3:
	if not live():return Vector3.INF
	if leader()!=-1:return Vector3.ZERO
	if current.kind==CHIMES:return current.points[order()[steps()]]
	var found:=Vector3.INF
	for i in current.points.size():
		if (current.mask&(1<<i))==0 and pos.distance_squared_to(current.points[i])<pos.distance_squared_to(found):found=current.points[i]
	return found

func line()->String:
	if not live():return "New trails open by day"
	match current.kind:
		LIGHT:return "Light the lamps  ·  %d / 3"%steps()+("  ·  %ds"%maxi(0,ceili(w.phase_time-current.limit)) if current.mask else "")
		MOTH:return "Guide the moth home" if leader()!=-1 else "Befriend the golden moth"
		CART:return "Bring 3 wood in your pack"
	return "Play "+NOTES[order()[steps()]]+"   ·   %d / 3"%steps()

func near(pos:Vector3)->int:
	if not live() or leader()!=-1:return -1
	var best:=-1
	var d:=9. if current.kind==CART else 6.76
	for j in current.points.size():
		var range2:=pos.distance_squared_to(current.points[j])
		if range2<d:best=j;d=range2
	return best

func prompt(pos:Vector3)->String:
	var j:=near(pos)
	if j<0:return ""
	match current.kind:
		LIGHT:return "Lamp lit   ·   "+line() if current.mask&(1<<j) else "E   Light the signal lamp"
		MOTH:return "E   Lead the golden moth to the hearth"
		CART:return "E   Mend the wagon   /   Spend 3 wood from your pack"
	return "E   Play %s    ·    %s"%[NOTES[j],tune()]

func finish(at:Vector3)->void:
	finished+=1
	var title:String=TITLES[current.kind]
	var payout:Dictionary={"crystal":2}
	if w.hearth_level>=4:
		payout[w.expedition.biome(4+(finished-1)%(w.hearth_level-3)).rare]=2
	reset(24.)
	changed()
	w.roads.credit("trail",1)
	w.roads.pay(at,title,25+5*w.hearth_level,10+2*w.hearth_level,payout)

func interact(peer:int,held:bool)->bool:
	var p:FortPlayer=w.players[peer]
	var j:=near(p.position)
	if j<0 or w.is_night:return false
	if held:return true
	if current.kind==MOTH:
		current.slot=p.class_id
		changed()
		w.broadcast("recv_notice",[p.display_name+" is leading the moth. Bring it to the hearth."])
		return true
	if current.kind==CART:
		if int(p.carrying.get("wood",0))<3:w.personal(peer,"Chop 3 wood and carry it to the wagon.");return true
		p.carrying.wood-=3
		finish(p.position)
		return true
	if current.kind==CHIMES:
		w.broadcast("recv_chime",[j,current.points[j]])
		if j!=order()[steps()]:
			current.mask=0
			changed()
			w.personal(peer,"Try the melody again   ·   "+tune())
			return true
	elif current.mask&(1<<j):return true
	elif current.mask==0:current.limit=w.phase_time-35.
	current.mask|=1<<j
	if steps()==3:finish(p.position)
	else:
		w.broadcast("recv_fx",[current.points[j]+Vector3.UP*2.,TONES[j],"LIT" if current.kind==LIGHT else NOTES[j],"deposit"])
		changed()
	return true

func tick()->void:
	if w.is_night:
		if live():reset(7.);changed()
		return
	if not live():
		if w.clock>=next_at and w.phase_time>36.:start()
		return
	if leader()!=-1:
		for p in w.players.values():
			if p.class_id!=leader() or p.health<=0:continue
			if p.position.length_squared()<100.:finish(p.position)
			return
		current.slot=-1;changed()
	elif current.kind==LIGHT and current.mask and w.phase_time<=current.limit:
		current.mask=0;changed()
		w.broadcast("recv_notice",["The lights went out   ·   Try the run again"] )
