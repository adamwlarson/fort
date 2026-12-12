extends RefCounted
## One shared contract per settlement. A second crew can work at another board
## while the first party explores. Only the host advances jobs and pays rewards.
const Trails:=preload("res://scripts/fort_trails.gd")
const VILLAGES:=[6,7,8]
const NAMES:=["Bramblewick","Coppercross","Starfall"]
const SPEAKERS:=["Mira the Miller","Borin the Tinker","Lyra the Keeper"]
const FIRST:=["wood","stone","crystal"]
const TITLES:={"wood":"A roof before the rain","stone":"Stone for the aqueduct","crystal":"Starlight for the lens","build":"A place to call home","trail":"Keep the road open","post":"Letters to the hearth","guard":"The night watch","iron":"The bellfounder's order","aether":"Fire in the sky"}
const DEEDS:={"wood":"Gather timber by hand","stone":"Quarry stone by hand","crystal":"Gather crystals by hand","build":"Expand the fort with new pieces","trail":"Finish a roadside event","post":"Carry letters to the hearth","guard":"Defeat invaders or camp guards","iron":"Mine iron by hand","aether":"Collect aether by hand"}
const FLAVOR:={
	"wood":"A gale lifted half the shingles off the mill. We can mend the roof if you bring down some timber.",
	"stone":"Our spring is running low. Help the cutters find sound stone for a new watercourse.",
	"crystal":"The great lens lies dark. Find fresh crystal to catch the light of the evening star.",
	"build":"There are families coming home along the old road. Add a few more pieces to your settlement for them.",
	"trail":"No carts have come through today. Follow the trail beacon and help whoever is stranded there.",
	"post":"It's been a long winter. Carry our letters inside the hearth gates and come back with news.",
	"guard":"The raiders have been driving travellers off the roads. Thin their ranks at a camp or on the night watch.",
	"iron":"The bell has a crack down its spine. The smiths need a good seam of iron before they can cast another.",
	"aether":"We chart our route by the northern lights. A little aether will keep the needle true."}
const GIFTS:=[["Spring well","Harvest mill"],["Road market","Clock tower"],["Star lantern","Orrery"]]
var w:FortWorld
var trails:Trails
var ranks:Dictionary={}
var jobs:Dictionary={}
var revision:=0
var selected:=-1
var next_check:=0.
var art_rank:Dictionary={}
var last_day:=-1

func _init(owner_world:FortWorld)->void:
	w=owner_world
	trails=Trails.new(w)

func level(id:int)->int:return int(ranks.get(id,0))
func village_pos(id:int)->Vector3:return FortProgression.SITES[id].pos
func board(id:int)->Vector3:
	var root:Node3D=w.progression.sites[id].node
	var node:=root.get_node_or_null("QuestBoard") as Node3D
	if node:return node.global_position
	return FortGround.on(root.global_position+FortVillages.board_pos(id-5))

func state()->Dictionary:
	return {"rank":ranks.duplicate(),"jobs":jobs.duplicate(true),"trail":trails.state(),"revision":revision,"dawn":last_day}

static func valid(data:Variant)->bool:
	if not data is Dictionary:return false
	if data.is_empty():return true
	if not data.get("rank") is Dictionary or not data.get("jobs") is Dictionary:return false
	if not data.get("revision") is int or data.revision<0 or not data.get("dawn") is int:return false
	for id in data.rank:
		if id not in VILLAGES or not data.rank[id] is int or data.rank[id]<1:return false
	for id in data.jobs:
		var j:Variant=data.jobs[id]
		if id not in VILLAGES or not data.rank.has(id) or not j is Dictionary or not TITLES.has(j.get("task")):return false
		for k in ["goal","value","base"]:
			if not j.get(k) is int or j[k]<0:return false
		if j.goal<1 or j.goal>100 or j.value>j.goal:return false
	return Trails.valid(data.get("trail"))

func receive(data:Dictionary,restoring:=false)->void:
	if not restoring and (data.is_empty() or int(data.get("revision",0))<=revision):return
	ranks=data.get("rank",{}).duplicate()
	jobs=data.get("jobs",{}).duplicate(true)
	revision=data.get("revision",0)
	last_day=data.get("dawn",-1)
	trails.receive(data.get("trail",{}),restoring)
	if restoring:
		for id in VILLAGES:
			if w.progression.sites.has(id) and w.progression.sites[id].opened and not ranks.has(id):
				ranks[id]=1
		revision=maxi(revision,1)
	refresh()

func refresh()->void:
	for id in VILLAGES:
		if not w.progression.sites.has(id) or int(art_rank.get(id,-1))==level(id):continue
		var site:Dictionary=w.progression.sites[id]
		art_rank[id]=level(id)
		if level(id)>0:
			site.active=true;site.opened=true;site.return_wave=-1
			site.label.text="ALLIED / "+FortProgression.SITES[id].name
			var lid:=site.chest.find_child("Lid*",true,false) as Node3D
			if lid:lid.rotation.x=-1.2
		FortVillages.refresh(site.node,level(id))
	if DisplayServer.get_name()=="headless":return
	for id in ranks:
		if not w.progression.sites.has(id):continue
		var node:Node3D=w.progression.sites[id].node
		var sign:=node.get_node_or_null("Request") as Label3D
		if not sign:
			sign=Visuals.label_3d("",FortInterface.GOLD,0.)
			sign.font_size=23;sign.pixel_size=.0085;sign.visibility_range_end=23.
			sign.name="Request";node.add_child(sign)
			sign.global_position=board(id)+Vector3.UP*3.08
		sign.text=("TURN IN" if complete(id) else ("IN PROGRESS" if jobs.has(id) else "NEW JOB"))+"   ·   "+SPEAKERS[id-6]
		sign.modulate=FortInterface.JADE if jobs.has(id) and not complete(id) else FortInterface.GOLD

func changed()->void:
	revision+=1
	refresh()
	w.broadcast("recv_roads",[state()])

func rescue(id:int)->void:
	if level(id)>0:return
	ranks[id]=1
	changed()

func offer(id:int)->Dictionary:
	var rank:=level(id)
	var task:String
	match rank:
		0,1:task=FIRST[id-6]
		2:task="build"
		3:task="trail"
		_:
			var rotation:=["post","guard","wood","build","trail","stone","guard","crystal"]
			if id>=7:rotation[2]="iron"
			if id==8:rotation[5]="aether"
			task=rotation[(rank-4+(id-6)*2)%rotation.size()]
	var rounds:=mini(5,rank/4)
	var target:=1
	match task:
		"build":target=3+rounds
		"wood","stone":target=8+rounds*2
		"crystal","iron","aether":target=4+rounds
		"guard":target=6+rounds*3
	return {"task":task,"goal":target,"value":0,"base":0}

func job(id:int)->Dictionary:return jobs[id] if jobs.has(id) else offer(id)
func complete(id:int)->bool:return jobs.has(id) and jobs[id].value>=jobs[id].goal
func fee(id:int)->int:return 12+(id-6)*4+mini(12,level(id))*2
func xp(id:int)->int:return 36+mini(12,level(id))*8+(id-6)*10
func prize(id:int)->String:
	match level(id):
		1:return GIFTS[id-6][0]+" plan"
		2:return "Market  ·  +4 gold each dawn"
		3:return GIFTS[id-6][1]+" plan"
	return "Festival chest" if level(id)%4==0 else "Village supplies"

func enroll(id:int)->void:
	var j:=offer(id)
	j.base=w.pieces.pieces.size() if j.task=="build" else 0
	jobs[id]=j
	if j.task=="post":collect_mail(id)
	changed()
	w.broadcast("recv_notice",["%s   /   %s    ·    N  Journal"%[NAMES[id-6],TITLES[j.task]]])

# A letter follows a dwarf slot across save and reconnect. Another runner
# may also pick it up at the board, so a departing player cannot strand it.
func collect_mail(id:int)->void:
	for p in w.players.values():
		if p.health>0 and p.position.distance_to(board(id))<3.15:
			jobs[id].base|=1<<p.class_id

func credit(task:String,n:int)->void:
	if jobs.is_empty() or n<=0 or not w.multiplayer.is_server():return
	var dirty:=false
	for id in jobs:
		var j:Dictionary=jobs[id]
		if j.task!=task or complete(id):continue
		j.value=mini(j.goal,j.value+n);dirty=true
		if complete(id):w.broadcast("recv_notice",["Job complete   ·   Return to the board in "+NAMES[id-6]] )
	if dirty:changed()

func recount()->void:
	var dirty:=false
	for id in jobs:
		var j:Dictionary=jobs[id]
		if j.task!="build":continue
		var now:=clampi(w.pieces.pieces.size()-int(j.base),0,j.goal)
		if now==j.value:continue
		j.value=now;dirty=true
		if complete(id):w.broadcast("recv_notice",["Buildings ready   ·   Return to "+NAMES[id-6]] )
	if dirty:changed()

func pay(at:Vector3,title:String,points:int,gold:int,bonus:Dictionary)->void:
	w.shared.gold=int(w.shared.get("gold",0))+gold
	for key in bonus:w.shared[key]=int(w.shared.get(key,0))+int(bonus[key])
	if bonus.has("crystal"):w.credit_crystals(bonus.crystal)
	for peer in w.players:
		if w.players[peer].health>0:FortStats.award(w,peer,points)
	w.broadcast("recv_fx",[at+Vector3.UP,FortInterface.GOLD,"+%d XP"%points,"chest"])
	w.broadcast("recv_notice",["%s    ·    +%d XP    +%d gold    %s"%[title,points,gold,GameData.supplies_text(bonus,true)]])

func deliver(id:int)->void:
	var rank:=level(id)
	var bonus:Dictionary={FIRST[id-6]:6}
	if rank%4==0:
		bonus={"wood":16,"stone":12,"crystal":6}
		if w.hearth_level>=4:
			var key:String=w.expedition.biome(4+(rank/4-1)%(w.hearth_level-3)).rare
			bonus[key]=3
	var reward:=prize(id)
	var points:=xp(id);var gold:=fee(id)
	jobs.erase(id);ranks[id]=rank+1
	changed()
	pay(board(id),NAMES[id-6]+"   /   "+reward,points,gold,bonus)

func near_board(pos:Vector3)->int:
	for id in ranks:
		if not w.progression.sites.has(id):continue
		if pos.distance_squared_to(board(id))<3.15*3.15:return id
	return -1

func prompt(pos:Vector3)->String:
	var id:=near_board(pos)
	if id==-1:return trails.prompt(pos)
	var j:=job(id)
	if not jobs.has(id):return "E   Accept   ·   %s   /   %s"%[TITLES[j.task],DEEDS[j.task]]
	if complete(id):return "E   Turn in   ·   %s    +%d XP   /   %s"%[TITLES[j.task],xp(id),prize(id)]
	return "%s    %d / %d    ·    N   Field journal"%[DEEDS[j.task],j.value,j.goal]

func interact(peer:int,held:bool)->bool:
	var id:=near_board(w.players[peer].position)
	if id<0:return trails.interact(peer,held)
	if held:return true
	recount()
	if not jobs.has(id):enroll(id)
	elif complete(id):deliver(id)
	elif jobs[id].task=="post":
		collect_mail(id);changed()
		w.personal(peer,"Letters collected    ·    Return to the hearth")
	else:w.personal(peer,prompt(w.players[peer].position))
	return true

func dawn()->void:
	if last_day>=w.wave:return
	last_day=w.wave
	var goods:Dictionary={}
	for id in ranks:
		if level(id)>=3:goods.gold=int(goods.get("gold",0))+4
	var seen_kinds:Dictionary={}
	for key in w.pieces.stations:
		var kind:String=w.pieces.pieces[key].kind
		var spec:Dictionary=FortPieces.KINDS[kind]
		if not spec.has("gift") or seen_kinds.has(kind):continue
		seen_kinds[kind]=true
		goods[spec.goods]=int(goods.get(spec.goods,0))+int(spec.yield_count)
	for key in goods:w.shared[key]=int(w.shared.get(key,0))+goods[key]
	if goods.has("crystal"):w.credit_crystals(goods.crystal)
	for key in goods:w.broadcast("recv_gain",[-1,Vector3.UP*3.,key,goods[key],"VILLAGE DELIVERY"])
	trails.reset(7.)
	changed()

func tick()->void:
	if w.clock<next_check:return
	next_check=w.clock+.25
	trails.tick()
	var history:Dictionary=w.pieces.plans.history
	for peer in history.keys():
		if w.clock>history[peer].expires:w.pieces.plans.settle(peer)
	if not jobs.is_empty():
		recount()
		for id in jobs:
			var j:Dictionary=jobs[id]
			if j.task!="post" or complete(id):continue
			for p in w.players.values():
				if p.health>0 and (j.base&(1<<p.class_id)) and p.position.length_squared()<81.:
					j.value=1
					changed()
					w.broadcast("recv_notice",["Mail delivered    ·    Return to "+NAMES[id-6]])
					break

func focus(pos:Vector3)->int:
	if selected==0 and trails.live():return 0
	if selected in VILLAGES and w.progression.sites.has(selected):return selected
	for id in jobs:
		if complete(id):return id
	if trails.live() and (trails.leader()>=0 or pos.distance_to(trails.target(pos))<23.):return 0
	if not jobs.is_empty():return jobs.keys()[0]
	if trails.live():return 0
	for id in VILLAGES:
		if w.progression.sites.has(id) and level(id)<4:return id
	return 6

func target(id:int,pos:Vector3)->Vector3:
	if id==0:return trails.target(pos)
	if level(id)==0:return village_pos(id)
	if not jobs.has(id) or complete(id):return board(id)
	match jobs[id].task:
		"post":return Vector3.ZERO if jobs[id].base&(1<<w.local_player().class_id) else board(id)
		"build":return Vector3.ZERO
		"trail":
			if trails.live():return trails.target(pos)
		"wood","stone","crystal","iron","aether":
			var nearest:=Vector3.INF
			var distance:=INF
			for r in w.resource_nodes.values():
				if r.kind!=jobs[id].task or r.amount<=0:continue
				var d:=pos.distance_squared_to(r.node.position)
				if d<distance and FortForestry.requirement(r,w.local_player()).is_empty():
					nearest=r.node.position;distance=d
			if nearest.is_finite():return nearest
	return Vector3.INF

static func bearing(origin:Vector3,point:Vector3)->String:
	if not point.is_finite():return ""
	var d:=point-origin
	return "%s  %d m"%[["N","NE","E","SE","S","SW","W","NW"][posmod(roundi(atan2(d.x,-d.z)*4./PI),8)],roundi(d.length())]
