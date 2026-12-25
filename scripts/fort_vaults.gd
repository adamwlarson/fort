class_name FortVaults
extends RefCounted
## One opt-in run per expedition. Room changes and rosters travel reliably.
## Unreliable snapshots only animate the current revision. No live room or
## temporary position can become the player's saved world on disk.
const B:=preload("res://scripts/fort_vault_book.gd")
const Theatre:=preload("res://scripts/fort_vault_scene.gd")
const Menu:=preload("res://scripts/fort_vault_ui.gd")
const D:=preload("res://scripts/fort_deep_book.gd")
const DODGE_REST:=.34
var deep:=preload("res://scripts/fort_deep.gd").new()
var w:FortWorld
var theatre:Theatre
var ui:Menu
var ledger:=B.clean()
var s:Dictionary={"phase":"idle","crew":[],"gate":-1,"run":0}
var portals:Array[Vector3]=[]
var entry:Dictionary={}
var revision:=0
var elapsed:=0.
var seen_time:=-1.
var rng:=RandomNumberGenerator.new()
var next_scan:=0.
var recovery:Dictionary={}
var cannon:Dictionary={}
var salve:Dictionary={}
var last_dodge:Dictionary={}
var combo:=0
var sequence:=0

func _init(world:FortWorld)->void:
	w=world

func setup()->void:
	deep.v=self;w.add_child(deep)
	theatre=Theatre.new(self);w.add_child(theatre)
	ui=Menu.new();ui.v=self;w.add_child(ui)
	expand()

func expand()->void:
	if not theatre:return
	while portals.size()<mini(3,w.hearth_level):
		var i:=portals.size()
		var wish:Vector3=B.GATES[i]
		portals.append(clearing(wish))
	if not deep.shaft.is_finite():deep.shaft=clearing(D.SITE)
	theatre.gates()

func clearing(wish:Vector3)->Vector3:
	var pos:=FortGround.on(FortGround.dry(wish))
	# Pick a flat clearing without displacing trees, earlier buildings or landmarks.
	for n in 400:
		var q:=FortGround.on(wish+Vector3(sin(n*2.4),0,cos(n*2.4))*sqrt(n)*1.36)
		if q.y<FortGround.WATER+.9 or B.flat(q).length()>w.frontier_radius()-6:continue
		var clear:=true
		for d in [Vector3.RIGHT,Vector3.FORWARD,Vector3.LEFT,Vector3.BACK]:
			if absf(FortGround.on(q+d*3.).y-q.y)>1.05:clear=false;break
		if not clear:continue
		for r in w.resource_nodes.values():
			if B.flat(q).distance_squared_to(B.flat(r.node.position))<27.:clear=false;break
		if not clear:continue
		for point in FortProgression.SITES:
			if B.flat(point.pos).distance_squared_to(B.flat(q))<121.:clear=false;break
		if not clear or w.castle.blocks_resource(q) or (w.kingdom and w.kingdom.covers(q,4.)):continue
		if deep.shaft.is_finite() and q.distance_to(deep.shaft)<9.:continue
		for other in portals:
			if q.distance_to(other)<9.:clear=false;break
		if not clear:continue
		for item in w.home.items.values():
			if B.flat(q).distance_squared_to(B.flat(item.pos))<49.:clear=false;break
		if not clear:continue
		for d in w.defenses.values():
			if B.flat(q).distance_squared_to(B.flat(d.node.position))<49.:clear=false;break
		if not clear:continue
		for k in w.pieces.pieces:
			if B.flat(q).distance_squared_to(B.flat(FortPieces.place(k)))<49.:clear=false;break
		if clear:pos=q;break
	return pos

func obstructs(pos:Vector3,margin:float)->bool:
	if pos.distance_to(deep.shaft)<3.7+margin:return true
	for q in portals:
		if absf(pos.y-q.y)<6. and B.flat(pos).distance_to(B.flat(q))<3.7+margin:return true
	return false

func inside(id:int)->bool:return running() and id in s.crew
func running()->bool:return s.phase not in ["idle","rally"]
func local()->bool:return inside(w.multiplayer.get_unique_id())
func found(i:int)->bool:return (ledger.found & (1<<i))!=0
func relic(p:FortPlayer)->int:return int(ledger.active.get(p.class_id,-1))
func near(p:FortPlayer)->int:
	if deep.at_lift(p):return 3
	for i in portals.size():
		if p.position.distance_to(portals[i])<5.2:return i
	return -1

func persist()->Dictionary:
	return {"deep":deep.bank.duplicate(true),"shaft":deep.shaft,"ledger":ledger.duplicate(true),"portals":portals.duplicate()}

static func valid(data:Variant)->bool:
	if not data is Dictionary:return false
	if data.is_empty():return true
	if data.has("deep") or data.has("shaft"):
		if not D.valid(data.get("deep")):return false
		if not data.get("shaft") is Vector3 or not data.shaft.is_finite() or data.shaft.distance_to(D.SITE)>91.:return false
	if not B.valid(data.get("ledger")) or data.ledger.is_empty():return false
	if not data.get("portals") is Array or data.portals.size()>3:return false
	for i in data.portals.size():
		var pos:Variant=data.portals[i]
		if not pos is Vector3 or not pos.is_finite() or B.flat(pos).distance_to(B.flat(B.GATES[i]))>90. or absf(pos.y)>200.:return false
	return true

func restore(data:Dictionary)->void:
	if not valid(data):return
	portals.clear()
	deep.bank=data.get("deep",D.blank()).duplicate(true);deep.shaft=data.get("shaft",Vector3.INF)
	if not data.is_empty():
		ledger=data.ledger.duplicate(true);portals.assign(data.portals)
	expand()

func checkpoint(p:FortPlayer,save:Dictionary)->void:
	if not entry.has(p.peer_id):return
	var back:Dictionary=entry[p.peer_id]
	save.position=back.pos;save.health=back.hp;save.down_time=0.
	save.travel_mode=back.travel;save.yaw=back.yaw
	save.look_yaw=back.look_yaw;save.look_pitch=back.look_pitch

func state()->Dictionary:
	var data:=persist()
	data.merge({"s":s.duplicate(true),"revision":revision,"elapsed":elapsed})
	return data

func pulse()->Dictionary:
	if not running():return {}
	return {"rev":revision,"t":elapsed,"center":s.center,"yaw":s.yaw,"foes":s.foes.duplicate(true),"life":s.life,"evade":s.evade.duplicate(),"points":s.points.duplicate()}

func receive(data:Dictionary)->void:
	if w.multiplayer.is_server() or data.is_empty() or data.revision<revision:return
	if data.revision==revision and data.elapsed<seen_time:return
	revision=data.revision;elapsed=data.elapsed;seen_time=elapsed
	s=data.s.duplicate(true);ledger=data.ledger.duplicate(true)
	deep.bank=data.deep.duplicate(true);deep.shaft=data.shaft
	portals.assign(data.portals);theatre.gates()
	switched()

func follow(data:Dictionary)->void:
	if w.multiplayer.is_server() or data.is_empty() or data.rev!=revision or data.t<=seen_time or not running():return
	seen_time=data.t;elapsed=data.t
	for key in ["center","yaw","foes","life","evade","points"]:s[key]=data[key]

func sync()->void:
	revision+=1
	switched()
	if w.players.size()>1:w.broadcast("recv_vault",[state()])

func switched()->void:
	if not ui:return
	theatre.change()
	ui.changed()

func send(cmd:String,arg:=0,depth:=1)->void:
	w.request_action("vault",{"cmd":cmd,"arg":arg,"depth":depth,"run":s.run})

func eligible(p:FortPlayer)->bool:
	return p.health>0 and p.mounted_ballista<0 and is_zero_approx(p.dash_time) and p.position.y<200.

func action(id:int,data:Dictionary)->void:
	if w.ended or not w.multiplayer.is_server() or not w.players.has(id):return
	if not data.get("cmd") is String or not data.get("arg") is int or data.get("run")!=s.run:return
	var p:FortPlayer=w.players[id]
	var arg:int=data.arg
	var cmd:String=data.cmd
	if not w._allow(id,"vault_"+("dodge" if cmd=="dodge" else "input"),.1):return
	if cmd=="leave" and id in s.crew:
		if running() and s.phase in ["win","lost"]:return
		depart(id);return
	if running():
		if not inside(id) or p.health<=0:return
		if deep.active() and data.get("depth") is int:
			if cmd=="route":deep.choose(id,arg,data.depth);return
			if cmd=="grab":deep.rail_key(id,arg,data.depth);return
		if cmd=="bless" and s.phase=="feast" and arg>=0 and arg<3:
			s.gifts[id]=arg;sync()
		if cmd=="dodge" and s.phase in ["trial","boss"] and elapsed>=s.evade.get(id,0.):
			s.evade[id]=elapsed+(1.45 if s.gifts.get(id,-1)==2 else 2.9)*(.8 if deep.active() and deep.worn(p)==1 else 1.)
			last_dodge[id]=elapsed
			# A vault dodge never locks the arms: it can only shorten what is left of a swing.
			var key:="%d/attack"%id
			var ready:=float(w.cooldowns.get(key,-100.))
			FortStrike.break_off(w,p)
			w.cooldowns[key]=minf(ready,w.clock+DODGE_REST) if not GameData.ranged(p.weapon) else ready
			w.broadcast("recv_vault_step",[id])
		return
	if cmd=="charm":deep.equip(p,arg);return
	if cmd=="wear" and arg>=0 and arg<3 and (int(ledger.relics.get(p.class_id,0))&(1<<arg))!=0:
		if relic(p)==arg:ledger.active.erase(p.class_id)
		else:ledger.active[p.class_id]=arg
		sync();return
	if w.is_night or not eligible(p):return
	if cmd=="delve" and s.phase=="idle" and data.get("depth") is int:
		deep.rally(id,data.depth);return
	if cmd=="call" and s.phase=="idle":
		if arg<0 or arg>=portals.size() or near(p)!=arg:return
		var depth:Variant=data.get("depth")
		if not depth is int or depth<1 or depth>mini(20,ledger.depth[arg]+1):return
		ledger.found|=1<<arg
		elapsed=0.
		s={"phase":"rally","run":s.run+1,"gate":arg,"crew":[id],"lead":id,"depth":depth,"until":38.}
		w.broadcast("recv_notice",["%s is calling the crew   ·   %s   /   L to join"%[p.display_name,B.ROOMS[arg]]])
		sync();return
	if s.phase!="rally":return
	if cmd=="join" and id not in s.crew:
		s.crew.append(id);sync()
	elif cmd=="start" and id==s.lead:
		if near(p)!=(3 if deep.active() else s.gate):w.personal(id,"Return to the gate to open it.");return
		start()

func dodge(id:int)->void:
	if not w.players.has(id) or not inside(id):return
	var p:FortPlayer=w.players[id]
	p.invulnerable=maxf(p.invulnerable,.43)
	var run:=p.velocity if p.motion.frames.is_empty() else p.motion.velocity
	var way:=Vector3(run.x,0,run.z)
	if p.is_local_player():
		var input:=Input.get_vector("move_left","move_right","move_forward","move_back")
		p.vault_dir=Vector3(input.x,0,input.y).rotated(Vector3.UP,p.look_yaw).normalized() if input.length()>.1 else p.aim_direction()
		p.vault_dash=.17
		way=p.vault_dir
		if not GameData.ranged(p.weapon):p.attack_cooldown=minf(p.attack_cooldown,DODGE_REST)
	p.start_dodge(way.normalized() if way.length()>.5 else p.visual_root.basis.z,false,DODGE_REST)
	p.roll_left=0.
	w.sound.play_at("swing",p.position,-5.,1.28)

func idle()->void:
	s={"phase":"idle","crew":[],"gate":-1,"run":s.run+1}
	entry.clear();cannon.clear();last_dodge.clear();elapsed=0.
	sync()

func depart(id:int,disconnect:=false)->void:
	if id not in s.crew:return
	if s.phase=="rally" and id==s.lead:idle();return
	if entry.has(id) and not disconnect:home(id)
	entry.erase(id);s.crew.erase(id)
	if s.has("votes"):
		s.votes.erase(id)
		if s.votes.is_empty() and s.phase=="route":s.next=0.
	if s.crew.is_empty():idle();return
	if id==s.lead:s.lead=s.crew[0]
	sync()

func home(id:int)->void:
	if not w.players.has(id) or not entry.has(id):return
	var p:FortPlayer=w.players[id]
	var back:Dictionary=entry[id]
	w.broadcast("recv_teleport",[id,back.pos])
	w.broadcast("recv_health",[id,minf(back.hp,p.max_health),0.])
	p.set_travel_mode(back.travel)
	p.vault_dash=0.;p.invulnerable=3.;p.visual_root.rotation.y=back.yaw;p.target_yaw=back.yaw
	w.revive_progress.erase(id)

func start()->void:
	for peer in s.crew.duplicate():
		if not w.players.has(peer) or not eligible(w.players[peer]):s.crew.erase(peer)
	if s.lead not in s.crew:idle();return
	rng.seed=int(w.expedition.seed_value)+s.run*191+s.gate*7897+int(ledger.wins[s.gate])*29
	var first:=rng.randi_range(0,2)
	elapsed=0.;sequence=0;combo=0;recovery.clear();cannon.clear();last_dodge.clear()
	s.merge({"phase":"trial","index":0,"path":[first,(first+1+rng.randi_range(0,1))%3],"foes":[],"hazards":[],"cast":"","hit":0.,"began":0.,"next":2.8,"life":0.,"max":0.,"center":Vector2.ZERO,"yaw":0.,"breaks":0,"gifts":{},"evade":{},"points":{},"until":420.,"fx":0,"impact":[],"burst":-10.,"mercy":0.,"party_size":s.crew.size(),"finale":false,"united":false,"haven":Vector2.ZERO},true)
	for id in s.crew:
		var p:FortPlayer=w.players[id]
		entry[id]={"pos":p.position,"hp":p.health,"travel":p.travel_mode,"yaw":p.visual_root.rotation.y,"look_yaw":p.look_yaw,"look_pitch":p.look_pitch}
		p.set_travel_mode(0);s.points[id]=0
		w.broadcast("recv_health",[id,p.max_health,0.])
		w.revive_progress.erase(id)
	w.ready_votes.clear()
	if deep.active():deep.begin();return
	trial()
	move_in()

func move_in()->void:
	for n in s.crew.size():
		var x:float=(n%4-(mini(s.crew.size(),4)-1)*.5)*2.2
		w.broadcast("recv_teleport",[s.crew[n],B.at(Vector2(x,10.+2.2*(n/4)),.12),false])

func enemy(kind:String,pos:Vector2,hp:float)->Dictionary:
	return {"kind":kind,"pos":pos,"hp":hp,"max":hp,"strike":0.}

func trial()->void:
	sequence=0;combo=0
	s.phase="trial";s.foes=[];s.next=elapsed+2.5;s.hazards=[];s.cast="";s.impact=[]
	var task:int=s.path[s.index]
	var count:int=[5,4,3][task]+mini(3,s.crew.size()/3)
	var offset:=rng.randf_range(0.,TAU)
	for j in count:
		var pos:=B.ring(offset+j*TAU/count,rng.randf_range(7.,12.))
		s.foes.append(enemy(["rune","ward","guard"][task],pos,[1.,84.,122.][task]*(1.+.16*(s.party_size-1)+.08*(s.depth-1))))
	sync()

func finish_trial()->void:
	s.index+=1;s.hazards=[];s.foes=[];s.impact=[];s.cast=""
	s.phase="feast" if s.index==2 else "passage"
	s.next=elapsed+(9. if s.index==2 else 3.)
	for id in s.crew:
		var p:FortPlayer=w.players[id]
		w._set_health(id,maxf(p.health+p.max_health*.35,p.max_health*.5))
		p.invulnerable=2.
	sync()

func summon()->void:
	s.phase="boss";s.next=elapsed+3.25;s.center=Vector2(0,-2.);s.yaw=0.;s.began=elapsed
	s.max=roundf([2280.,3510.,5100.][s.gate]*(1.+.63*(s.party_size-1))*(1.+.22*(s.depth-1)))
	s.life=s.max;s.mercy=elapsed+2.35
	sequence=0;combo=0
	for id in s.crew:
		if not s.gifts.has(id):s.gifts[id]=0
		w._set_health(id,w.players[id].max_health)
	sync()
	move_in()

func live()->Array:
	var a:=[]
	for id in s.crew:
		if w.players.has(id) and w.players[id].health>0:a.append(id)
	return a

func tick(dt:float)->void:
	if w.ended:return
	var host:=w.multiplayer.is_server()
	if s.phase!="idle":elapsed+=dt
	if host and not running() and w.clock>=next_scan:
		next_scan=w.clock+.35
		for i in portals.size():
			if found(i):continue
			for p in w.players.values():
				if p.health>0 and p.position.distance_to(portals[i])<15.:
					ledger.found|=1<<i;sync()
					w.broadcast("recv_notice",["Gate discovered   ·   "+B.ROOMS[i]+"   /   L"])
					break
	if host:
		if s.phase=="rally":
			if w.is_night or elapsed>=s.until or not w.players.has(s.lead) or w.players[s.lead].health<=0:idle()
		elif running():advance(minf(dt,.12))
	theatre.animate(dt)

func advance(dt:float)->void:
	if s.phase in ["win","lost"]:
		if elapsed>=s.next:
			for id in s.crew:home(id)
			idle()
		return
	var alive:=live()
	if alive.is_empty() or elapsed>=s.until:finish(false);return
	if deep.active() and deep.advance(alive,dt):return
	if s.phase=="passage" or s.phase=="feast":
		if elapsed>=s.next:
			if s.phase=="passage":trial();move_in()
			else:summon()
		return
	if s.phase=="trial" and not deep.active():
		if s.foes[0].kind=="rune":
			for id in alive:
				if B.flat(w.players[id].position).distance_to(s.foes[0].pos)<2.05:
					s.foes.pop_front();s.points[id]+=1
					if s.foes.is_empty():finish_trial();return
					sync();break
		elif s.foes[0].kind=="guard":
			for i in s.foes.size():
				var f:Dictionary=s.foes[i]
				var target:=int(alive[i%alive.size()])
				var dest:=B.flat(w.players[target].position)
				if f.strike<=elapsed:
					if f.pos.distance_to(dest)<2.35:
						harm(target,10.);f.strike=elapsed+1.7
					else:f.pos=f.pos.move_toward(dest,dt*2.25)
	elif s.phase=="boss":
		if s.cast=="" and s.foes.is_empty() and elapsed>=s.mercy:
			var to:Vector2=B.flat(w.players[alive[sequence%alive.size()]].position)-s.center
			if to.length()>3.1:s.center=(s.center+to.normalized()*dt*(1.68+.29*s.breaks)).limit_length(10.)
			if to.length()>.01:s.yaw=lerp_angle(s.yaw,atan2(to.x,to.y),dt*3.)
	for id in cannon.keys():
		if not id in alive or elapsed>=cannon[id].ends:cannon.erase(id);continue
		if elapsed<cannon[id].next:continue
		cannon[id].next=elapsed+.9
		if s.phase=="trial" and s.foes.is_empty():continue
		if s.finale or (not s.foes.is_empty() and s.foes[0].kind=="rune"):continue
		var at:Vector2=s.foes[0].pos if not s.foes.is_empty() else s.center
		w.broadcast("recv_fx",[B.at(cannon[id].pos,1.),Color("#9eeaff"),"bolt","crossbow",B.at(at,1.2)])
		hit(id,0,23.,at)
		if s.phase not in ["boss","trial"]:return
	if s.cast!="":
		if elapsed>=s.hit:impact(alive)
	elif elapsed>=s.next:telegraph(alive)

func harm(id:int,amount:float)->void:
	var p:FortPlayer=w.players[id]
	if p.health<=0:return
	if elapsed-float(last_dodge.get(id,-2.))<.43:FortStrike.evade(w,p);return
	if elapsed<recovery.get(id,0.) or w.clock<p.leap_until:return
	recovery[id]=elapsed+.34
	var scale:float=(.70 if s.gifts.get(id,-1)==1 else 1.)*(1.+.055*(s.depth-1))
	if s.gate==0:scale*=1.-.01*int(p.boons.get("resist",0))
	w._set_health(id,p.health-amount*scale)

func telegraph(alive:Array)->void:
	if deep.active():deep.telegraph(alive);return
	var aim:=B.flat(w.players[alive[sequence%alive.size()]].position)
	var center:Vector2=s.center
	var direction:=(aim-center).normalized()
	if direction.length_squared()<.1:direction=Vector2.DOWN
	var side:=direction.orthogonal()
	var shapes:=[]
	var title:=""
	var power:=17.
	var warn:=1.65
	var beat:=sequence%4
	var extra:int=s.breaks
	if s.phase=="trial" or not s.foes.is_empty():
		title=["Cinderfall","Briar snare","Astral rain"][s.gate]
		for id in alive:shapes.append(B.disc(B.flat(w.players[id].position),2.45))
		power=13.;warn=1.65
	elif s.gate==0:
		if beat==0 or beat==3:
			title="Bellbreaker"
			shapes.append(B.disc(center,5.9))
			if (aim-center).length()>5.:shapes.append(B.disc(aim,3.6))
			power=30.;warn=1.58
		elif beat==1:
			title="Hollow toll"
			shapes.append(B.disc(center,14.,5.2))
			warn=2.03;power=24.
		else:
			title="Fault lines"
			for i in 2+extra:shapes.append(B.lane(center,direction.rotated(i*PI/(2+extra)),1.48))
			warn=1.68;power=24.
	elif s.gate==1:
		if beat==0 or beat==2:
			title="Thorn loom"
			for n in range(-2,3):shapes.append(B.lane(aim+side*(n*6.6),direction,1.68+.13*extra))
			power=23.;warn=1.59
		elif beat==1:
			title="Night bloom"
			for id in alive:shapes.append(B.disc(B.flat(w.players[id].position),3.35))
			for i in 6+extra:shapes.append(B.disc(center+B.ring(i*TAU/(6.+extra),7.2),2.8))
			power=22.;warn=1.72
		else:
			title="Closing petals"
			shapes.append(B.disc(center,32.,5.8));warn=2.85;power=32.
	else:
		if beat==0 or beat==1:
			title="Turning stars"
			var angle:=.34*sequence+.37*combo
			for i in 3+extra:shapes.append(B.lane(Vector2.ZERO,B.ring(angle+i*PI/(3.+extra),1.),1.28))
			warn=1.46 if combo==0 else 1.13;power=21.
		elif beat==2:
			title="Event horizon"
			for i in 2:shapes.append(B.disc(Vector2.ZERO,6.4+i*9.1,i*9.1))
			warn=2.14;power=27.
		else:
			title="Falling sky"
			for id in alive:shapes.append(B.disc(B.flat(w.players[id].position),3.85))
			shapes.append(B.lane(center,side,1.74));warn=1.8;power=28.
	s.cast=title;s.hazards=shapes;s.power=power
	s.began=elapsed;s.hit=elapsed+warn;s.yaw=atan2(direction.x,direction.y);s.fx+=1
	sync()

## One shared refuge across the arena. Dodge can save a straggler, but the
## extra crafting material requires the whole surviving team to reach it.
func last_stand()->void:
	s.finale=true;s.shield=true;s.mercy=0.
	s.haven=B.ring(rng.randf_range(0.,TAU),7.7)
	s.hazards=[B.disc(s.haven,32.,B.CIRCLE)]
	s.cast=D.HAVEN[s.zone] if deep.active() else B.LAST[s.gate];s.power=42.
	s.began=elapsed;s.hit=elapsed+4.6;s.fx+=1
	s.yaw=atan2(s.haven.x,s.haven.y)
	sync()

func impact(alive:Array)->void:
	if deep.active():deep.shatter()
	for id in alive:
		for shape in s.hazards:
			if B.danger(shape,B.flat(w.players[id].position)):harm(id,s.power);break
	if s.finale:
		s.finale=false;s.shield=false
		s.united=alive.size()==s.crew.size()
		for id in alive:
			if B.danger(s.hazards[0],B.flat(w.players[id].position)):s.united=false
		s.mercy=elapsed+(3.8 if s.united else 1.5)
		if s.united:
			for id in alive:w._set_health(id,w.players[id].health+18.)
	if s.cast=="Turning stars" and combo<2:combo+=1
	else:combo=0;sequence+=1
	s.cast="";s.impact=s.hazards;s.hazards=[];s.burst=elapsed
	s.next=maxf(s.mercy,elapsed+(.32 if combo else (1.2 if s.phase=="trial" else 1.48-.23*s.breaks)))
	if deep.active() and s.phase=="trial":s.next=elapsed+(1.54 if s.hard else 2.86)
	sync()

## What stands on the floor to be struck, for a lunge.
func bodies()->Array:
	var found:=[]
	if s.phase not in ["trial","boss"] or s.finale:return found
	for f in s.foes:
		if f.kind!="rune":found.append({"key":"foe","at":B.at(f.pos),"body":1.24 if f.kind!="keeper" else 2.37})
	if s.foes.is_empty() and s.phase=="boss":found.append({"key":"boss","at":B.at(s.center),"body":2.48})
	return found

func strike(p:FortPlayer,direction:Vector3,weapon:String,slam:=false,move:="light1",charge:=0.)->void:
	if not inside(p.peer_id):return
	var melee:=not slam and not GameData.ranged(weapon)
	var landed:=[]
	if s.phase in ["trial","boss"] and not s.finale and not (s.phase=="trial" and (s.foes.is_empty() or s.foes[0].kind=="rune")):
		landed=_strike(p,direction,weapon,slam,move,charge)
	if melee:w.broadcast("recv_landed",[p.peer_id,move,[-1] if not landed.is_empty() else [],landed[0] if not landed.is_empty() else p.position+direction*2.+Vector3.UP,charge])
	elif slam and not landed.is_empty():w.broadcast("recv_strike",[p.peer_id,[],3])

## Returns where it landed, or nothing.
func _strike(p:FortPlayer,direction:Vector3,weapon:String,slam:bool,move:String,charge:float)->Array:
	var specs:Dictionary=GameData.WEAPONS[weapon]
	var ranged:=GameData.ranged(weapon) and not slam
	var toward:=B.flat(direction).normalized()
	var point:=B.flat(p.position)
	var selected:=-1
	var best:=INF
	var spot:=Vector2.ZERO
	var radius:=2.67 if s.foes.is_empty() else (2.37 if s.foes[0].kind=="keeper" else 1.24)
	var melee:=not slam and not ranged
	var spread:=melee and FortMoves.arc(weapon,move)<0.
	var reach:float=(6. if slam else (FortMoves.reach(weapon,move) if melee else float(specs.range)))+radius
	var also:=[]
	for i in maxi(1,s.foes.size()):
		var target:Vector2=s.foes[i].pos if not s.foes.is_empty() else s.center
		var diff:=target-point
		var dist:=diff.length()
		if dist>reach:continue
		if not slam and not spread and dist>radius:
			if toward.dot(diff.normalized())<(.0 if not ranged else .25):continue
			if ranged and absf(toward.cross(diff))>radius+.72:continue
		if not s.foes.is_empty() and s.foes[i].kind!="rune":also.append([dist,s.foes[i]])
		# A light blow takes the foe the dwarf turned to, not one that is a hand closer to the side.
		var worth:=dist+((1.-toward.dot(diff.normalized()))*3. if melee and dist>.1 else 0.)
		if worth<best:best=worth;selected=i;spot=target
	var power:=float(specs.damage)+(13. if p.role_id==0 and not ranged else 0.)
	if weapon=="Hammer" and "Embermaul" in p.relics:power+=28
	if weapon=="Crossbow" and "Stormstring" in p.relics:power+=25
	if ranged:
		var end:Vector3=B.at(spot,1.4) if selected>=0 else p.position+Vector3.UP+direction*specs.range
		w.broadcast("recv_fx",[p.position+Vector3.UP,Color("#9eeaff"),"bolt","crossbow",end])
	if selected<0:return []
	if melee:power*=FortMoves.damage(weapon,move,charge)
	power=79. if slam else power*p.weapon_power(weapon)
	var target:Variant=s.foes[selected] if not s.foes.is_empty() else null
	var run:int=s.run;var room:String=s.phase
	hit(p.peer_id,selected,power,spot)
	# Light blows stay on one target. The big moves reach whoever else is close.
	var more:=int(FortMoves.MOVES[move].targets) if melee and not move in FortMoves.LIGHTS else 0
	also.sort_custom(func(a,b):return a[0]<b[0])
	for row in also:
		if more<=0 or s.run!=run or s.phase!=room or s.finale:break
		if is_same(row[1],target):continue
		for i in s.foes.size():
			if is_same(s.foes[i],row[1]):
				more-=1;hit(p.peer_id,i,power,row[1].pos);break
	return [B.at(spot,1.2)]

func hit(id:int,index:int,power:float,spot:Vector2)->void:
	if not inside(id) or s.phase not in ["trial","boss"] or s.finale:return
	var p:FortPlayer=w.players[id]
	if p.health<=0:return
	if deep.active():
		if s.phase=="boss" and s.breaks==0 and elapsed<s.mercy:return
		power=deep.power_for(p,power)
	if s.gifts.get(id,-1)==0:power*=1.25
	if s.phase=="boss" and elapsed<s.mercy and s.breaks>0 and s.foes.is_empty():power*=1.6
	if not s.foes.is_empty():
		if index>=s.foes.size() or s.foes[index].kind=="rune":return
		var f:Dictionary=s.foes[index]
		f.hp-=power
		if f.hp<=0:
			s.foes.remove_at(index)
			if deep.active() and s.phase=="boss":
				deep.ward_fell(id)
				if not s.foes.is_empty():sync()
	else:
		if s.phase!="boss":return
		var threshold:float=s.max*[.67,.33,0.][s.breaks]
		power=minf(power,s.life-threshold)
		s.life=threshold if power>=s.life-threshold else s.life-power
	s.points[id]=int(s.points.get(id,0))+roundi(power)
	heal_on_hit(p)
	w.broadcast("recv_vault_hit",[s.run,spot,roundi(power),id])
	if s.phase=="trial":
		if s.foes.is_empty():
			if deep.active():deep.combat_clear()
			else:finish_trial()
		return
	if s.life<=0.:
		if deep.active():deep.complete()
		else:finish(true)
		return
	if s.foes.is_empty() and s.get("shield",false):
		if s.breaks==2:last_stand();return
		s.shield=false;s.mercy=elapsed+3.9;s.cast="";s.hazards=[];s.next=s.mercy
		sync()
	elif s.breaks<2 and s.life<=s.max*(.67 if s.breaks==0 else .33) and s.foes.is_empty():
		s.breaks+=1;s.shield=true;s.hazards=[];s.cast="";s.next=elapsed+1.9;combo=0
		s.center=Vector2.ZERO
		if deep.active():
			s.duet=false;deep.ward_by=-1;s.fall=[]
		var count:int=2+mini(2,(s.party_size-1)/3)
		for j in count:s.foes.append(enemy("ward",B.ring(TAU*j/count+.96*s.breaks,8.2),56.+s.gate*18.+s.depth*4.))
		sync()

func heal_on_hit(p:FortPlayer)->void:
	if relic(p)!=1 or w.clock<salve.get(p.peer_id,0.) or p.health<=0 or p.health>=p.max_health:return
	salve[p.peer_id]=w.clock+6.
	w._set_health(p.peer_id,p.health+5.)

func finish(won:bool)->void:
	if not running() or s.phase in ["win","lost"]:return
	if deep.active():deep.finish(false);return
	s.phase="win" if won else "lost"
	s.finale=false;s.shield=false
	s.next=elapsed+(9. if won else 5.);s.clear_time=ceili(elapsed)
	s.cast="";s.hazards=[];s.impact=[];s.foes=[]
	if won:
		var i:int=s.gate
		ledger.wins[i]+=1
		ledger.depth[i]=maxi(ledger.depth[i],s.depth)
		if ledger.best[i]==0 or ledger.best[i]>s.clear_time:ledger.best[i]=s.clear_time
		var loot:=B.reward(i,s.depth,s.united)
		for k in loot:w.shared[k]=int(w.shared.get(k,0))+loot[k]
		w.credit_crystals(loot.crystal)
		for id in s.crew:
			var slot:int=w.players[id].class_id
			var first:bool=(int(ledger.relics.get(slot,0)) & (1<<i))==0
			ledger.relics[slot]=int(ledger.relics.get(slot,0))|(1<<i)
			if first and not ledger.active.has(slot):ledger.active[slot]=i
			FortStats.award(w,id,B.fortune(i,s.depth))
		w.broadcast("recv_notice",[B.NAMES[i]+" defeated!   ·   "+FortSmith.C.supplies(loot)+" for the crew"])
	sync()

func controls(p:FortPlayer,event:InputEvent)->bool:
	var press:bool=event is InputEventKey and event.pressed and not event.echo
	var code:int=event.physical_keycode if press else 0
	if ui.panel.visible:
		if code in [KEY_ESCAPE,KEY_L]:ui.close()
		elif code==KEY_ENTER:ui.activate()
		return true
	if code==KEY_L and not w.menu_open and not w.local_build_mode and w.hud.house.tool.kind=="":
		ui.open();return true
	if not local():return false
	if code==KEY_ESCAPE:ui.open();return true
	if w.menu_open:return true
	if deep.active() and deep.controls(code):return true
	if code in [KEY_Q,KEY_CTRL]:send("dodge");return true
	if s.phase=="feast" and code in [KEY_1,KEY_2,KEY_3]:
		send("bless",code-KEY_1);return true
	if event is InputEventMouseMotion or event is InputEventMouseButton:return false
	if event.is_action_pressed("ability") or event.is_action_pressed("jump") or event.is_action_pressed("cycle_weapon") or event.is_action_pressed("interact"):return false
	return event is InputEventKey

func constrain(p:FortPlayer)->void:
	var pos:=B.flat(p.position)
	if s.phase=="boss" and pos.distance_to(s.center)<2.48:
		var offset:Vector2=pos-s.center
		pos=s.center+(offset.normalized() if offset.length()>.001 else Vector2.DOWN)*2.48
		p.position.x=pos.x;p.position.z=pos.y
	if deep.active() and not s.tiles.is_empty():
		pos=D.snap(pos,s.tiles)
		p.position.x=pos.x;p.position.z=pos.y
	elif pos.length()>B.LIMIT:
		pos=pos.limit_length(B.LIMIT)
		p.position.x=pos.x;p.position.z=pos.y
	if p.position.y<B.ORIGIN.y-.2 or p.position.y>B.ORIGIN.y+5.:
		p.position.y=B.ORIGIN.y+.05;p.velocity.y=0.

func valid_move(p:FortPlayer,pos:Vector3)->bool:
	if w.kingdom and w.kingdom.inside(p.peer_id):return w.kingdom.underground_valid(p.peer_id,pos)
	if not inside(p.peer_id):return pos.y<=FortGround.height(pos.x,pos.z)+35
	if absf(pos.y-B.ORIGIN.y)>=4.:return false
	if deep.active():
		if s.phase=="rail":return false
		if not s.tiles.is_empty():return D.snap(B.flat(pos),s.tiles).distance_to(B.flat(pos))<.08
	return B.flat(pos).length()<=B.LIMIT+.1

func focus_gate(p:FortPlayer)->bool:
	var index:=near(p)
	if index<0 or p.mounted_ballista>=0:return false
	for ally in w.players.values():
		if ally.health<=0 and ally.position.distance_to(p.position)<2.7:return false
	ui.open(index)
	return true
