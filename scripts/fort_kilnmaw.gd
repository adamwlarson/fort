class_name FortKilnmaw
extends RefCounted
## Fort 56: Kilnmaw, the first boss. It walks in with the raid on night three, on the side the raid
## was announced for. The host runs everything here; the other machines only see its body move and
## the `maw_` effects, each of which starts a clip, a warning or a blow.
## The fight in one line: walk out of the slam, sidestep the charge, hit the open furnace.
const NIGHT:=3
const KIND:="Kilnmaw"
enum {UNMET,ESCAPED,BEATEN}
const NOTICE:=14.
const SPEED:=2.15
const SLAM_AT:=32/24.
const SLAM_RADIUS:=5.
const LOB_AT:=22/24.
const FLIGHT:=.95
const WIND:=26/24.
const RUSH:=11.5
const WIDTH:=1.7
const STAGGER:=3.5
const ROAR:=54/24.
const RAID_SHARE:=.8
const TINT:=Color(1.,.55,.20)
## Clips that nothing else may talk over while they run.
const CLIPS:=["Slam","Lob","Charge_Up","Charge","Stagger","Roar"]
var world:FortWorld
var fate:=UNMET

func _init(w:FortWorld)->void:world=w

func due(night:int)->bool:
	return fate!=BEATEN and night%10!=0 and (night==NIGHT or fate==ESCAPED)

func share(night:int)->float:return RAID_SHARE if due(night) else 1.

func warn()->bool:
	if not due(world.wave+1):return false
	world.broadcast("recv_notice",["DAY %d / Kilnmaw %s tonight, from the %s. Dodge its charge, then strike the open furnace."%[world.wave+1,"returns" if fate==ESCAPED else "comes",FortBalance.FRONT_NAMES[world.director.lanes()[0]].to_lower()]])
	return true

func night_start()->void:
	if not due(world.wave) or alive()>=0:return
	var angle:float=world.director.lanes()[0]*PI/2
	var at:=Vector3.ZERO
	for i in 33:
		# Search within the announced side, exactly as the raiders do.
		var turn:=angle+(1 if i%2 else -1)*ceili(i/2.)*.047
		var out:=maxf(52,world.build_radius()+15)
		at=Vector3(sin(turn)*out,0,cos(turn)*out)
		if world.hearth_level<2 or not (FortRustscar.on_terrace(at) or (world.expedition.terrain_enabled and FortTerrain.reserved(at,world.expedition.seed_value,4))):break
	var hp:=1200.*FortBalance.colossus_multiplier(world.players.size())*(.75 if fate==ESCAPED else 1.)*world.retry.mercy()
	world.broadcast("recv_enemy",[910000+world.wave,KIND,FortGround.on(at),hp,-10])
	world.broadcast("recv_notice",["NIGHT %d / KILNMAW. Dodge the charge, then strike the open furnace!"%world.wave])

func alive()->int:
	for id in world.enemies:
		if world.enemies[id].kind==KIND:return int(id)
	return -1

## Dawn. Unlike the Colossus it runs, and comes back weaker the next night.
func dawn()->void:
	var id:=alive()
	if id<0:return
	fate=ESCAPED
	world.broadcast("recv_fx",[world.enemies[id].node.position,TINT,str(id),"maw_flee"])

func fallen()->void:
	fate=BEATEN
	world.shared.crystal+=8;world.credit_crystals(8);world.shared.iron+=10
	world.fort_health=minf(world.fort_max_health,world.fort_health+world.fort_max_health*.25)
	world.broadcast("recv_loot",["Kilnmaw's hoard",{"crystal":8,"iron":10},[],{}])
	world.broadcast("recv_full",[world.full_state()])
	world.broadcast("recv_notice",["KILNMAW IS BROKEN / Its fire feeds the hearth: +25% health, 8 crystal, 10 iron."])

# ------------------------------------------------------------------ the fight (host)
func _tell(e:Dictionary,cue:String,end:=Vector3.INF)->void:
	world.broadcast("recv_fx",[e.node.position,TINT,str(int(e.node.get_meta("enemy_id"))),cue,end])

func _enter(e:Dictionary,state:String,seconds:float)->void:
	e.maw=state;e.maw_at=world.clock+seconds;e.moving=false;e.attack=0.
	e.erase("swing_target")

func _leave(e:Dictionary)->void:
	e.erase("maw")
	e.maw_next=world.clock+(2.4 if e.get("maw_fury",false) else 4.)
	e.think_at=0.

func _stand(e:Dictionary,delta:float)->void:
	var body:CharacterBody3D=e.node
	e.moving=false
	body.velocity=Vector3(0,body.velocity.y-22*delta,0)
	if not FortGround.standing(body):FortGround.walk(body)

func simulate(id:int,e:Dictionary,delta:float)->bool:
	# Too heavy to be knocked out of a blow; stuns only ever slow lesser raiders.
	var now:=world.clock
	if not e.get("maw_fury",false) and e.hp<e.max_hp*.5 and not e.has("maw"):
		e.maw_fury=true
		_enter(e,"roar",ROAR);_tell(e,"maw_roar")
	match str(e.get("maw","")):
		"":return _choose(id,e)
		"slam":
			_stand(e,delta)
			if now>=float(e.maw_at):
				_burst(e.maw_spot,SLAM_RADIUS,30.,95.)
				_tell(e,"maw_slam",e.maw_spot);_enter(e,"rest",1.)
		"lob":
			_stand(e,delta)
			if now>=float(e.maw_at):_lob(e);_enter(e,"rest",.95)
		"wind":
			_stand(e,delta)
			if now>=float(e.maw_at):
				_enter(e,"charge",float(e.maw_reach)/RUSH+.1);_tell(e,"maw_charge")
		"charge":_charge(id,e,delta)
		_:
			_stand(e,delta)
			if now>=float(e.maw_at):_leave(e)
	return true

func _choose(id:int,e:Dictionary)->bool:
	if world.clock<float(e.get("maw_next",0.)) or e.has("swing_target"):return false
	var body:CharacterBody3D=e.node
	var pos:=body.position
	var prey:FortPlayer=null;var gap:=NOTICE
	for p:FortPlayer in world.players.values():
		if p.health<=0 or absf(p.position.y-pos.y)>3.:continue
		var d:=Vector2(p.position.x-pos.x,p.position.z-pos.z).length()
		if d<gap:gap=d;prey=p
	if not prey:return false
	var way:=Vector3(prey.position.x-pos.x,0,prey.position.z-pos.z).normalized()
	var last:=str(e.get("maw_last",""))
	var pick:=""
	if gap<4.6 and last!="slam":pick="slam"
	elif gap>=4. and last!="wind" and FortNavigation.clear(world,pos,prey.position,.9):pick="wind"
	elif gap>=5.:pick="lob"
	else:pick="slam"
	if way.length_squared()>.01:body.rotation.y=atan2(way.x,way.z)
	e.maw_last=pick
	match pick:
		"slam":
			e.maw_spot=FortGround.on(pos+way*1.9) if pos.y<FortCastle.BASE+.4 and Vector2(pos.x,pos.z).length()>14. else pos+way*1.9
			_enter(e,"slam",SLAM_AT);_tell(e,"maw_windup",e.maw_spot)
		"lob":
			e.maw_prey=prey.peer_id
			_enter(e,"lob",LOB_AT);_tell(e,"maw_lob")
		"wind":
			e.maw_way=way;e.maw_reach=clampf(gap+4.,8.,14.)
			var goal:=pos+way*float(e.maw_reach);goal.y=prey.position.y
			e.maw_hits=[];e.maw_past=[]
			_enter(e,"wind",WIND);_tell(e,"maw_wind",goal)
	return true

## What a blow of its own does: dwarves, towers, walls and rooms, never the hearth in one go.
func _burst(at:Vector3,radius:float,dwarf:float,built:float)->void:
	world.pieces.blast(at,radius,built)
	for id in world.defenses.keys():
		if not world.defenses.has(id):continue
		var d:Dictionary=world.defenses[id]
		var distance:float=d.node.position.distance_to(at)
		if FortPlacement.is_wall(d.kind):distance=maxf(0,distance-FortPlacement.wall_width(d.kind)*.5)
		if distance<radius:world._damage_defense(id,built)
	FortCastleFeatures.damage_rooms(world.castle,at,radius,built)
	for p:FortPlayer in world.players.values():
		if p.health>0 and p.position.distance_to(at)<radius:world._set_health(p.peer_id,p.health-dwarf)
	if Vector2(at.x,at.z).length()<radius:
		world.damage_fort(built*.5)
		if world.fort_health<=0:world.broadcast("recv_end",[false])

func _lob(e:Dictionary)->void:
	var body:CharacterBody3D=e.node
	var mouth:=body.position+Vector3.UP*2.3+body.basis.z*1.4
	var spots:Array[Vector3]=[]
	for p:FortPlayer in world.players.values():
		if p.health>0 and p.position.distance_to(body.position)<20. and spots.size()<3:spots.append(p.position)
	if spots.is_empty():spots.append(body.position+body.basis.z*7.)
	var first:=spots[0];var turn:=randf()*TAU
	while spots.size()<5:
		turn+=TAU*.38
		var side:=first+Vector3(cos(turn),0,sin(turn))*randf_range(3.2,5.2)
		side.y=FortGround.height(side.x,side.z) if first.y<FortCastle.BASE+.3 and Vector2(side.x,side.z).length()>14. else first.y
		spots.append(side)
	for at in spots:
		world.raiders.projectiles.append({"at":world.clock+FLIGHT,"pos":at,"radius":2.4,"damage":42.,"owner":-1,"fire":true})
		world.broadcast("recv_fx",[mouth,TINT,"","maw_coal",at])

func _charge(id:int,e:Dictionary,delta:float)->void:
	var body:CharacterBody3D=e.node
	var start:=body.position
	if not e.has("maw_past"):e.maw_past=[] # a save from before Fort 57
	e.grid=false;e.climbing=false;e.bumped=false
	world.horde._move(e,body,e.maw_way,delta,RUSH)
	var end:=body.position
	for p:FortPlayer in world.players.values():
		if p.health<=0 or p.peer_id in e.maw_hits or p.peer_id in e.maw_past or absf(p.position.y-end.y)>2.2:continue
		var near:=Geometry3D.get_closest_point_to_segment(p.position,start,end) if start!=end else end
		if Vector2(p.position.x-near.x,p.position.z-near.z).length()>WIDTH:continue
		# Someone who rolled through it was missed, and stays missed for the rest of this charge.
		if FortStrike.slips(world,p):e.maw_past.append(p.peer_id);continue
		e.maw_hits.append(p.peer_id)
		world._set_health(p.peer_id,p.health-28.)
		_tell(e,"maw_bump",p.position+Vector3.UP)
	if e.bumped:_burst(end+(e.maw_way as Vector3)*1.4,2.4,0.,140.)
	if e.bumped or world.clock>=float(e.maw_at):
		# A charge that found nobody, or found a wall, leaves the furnace hanging open.
		if e.bumped or e.maw_hits.is_empty():_enter(e,"stagger",STAGGER);_tell(e,"maw_stagger")
		else:_enter(e,"rest",.7);_tell(e,"maw_stop")

static func exposed(e:Dictionary)->bool:return e.get("maw","")=="stagger"

# ------------------------------------------------------------------ what everyone sees
static func _clear(e:Dictionary)->void:
	var marker:Variant=e.get("maw_marker")
	if is_instance_valid(marker):marker.queue_free()
	e.erase("maw_marker")

static func _act(w:FortWorld,e:Dictionary,clip:String)->void:
	var anim:AnimationPlayer=e.anim
	if not anim or not anim.has_animation(clip):return
	e.maw_clip=clip;e.maw_clip_until=w.clock+anim.get_animation(clip).length
	if clip=="Charge":anim.get_animation(clip).loop_mode=Animation.LOOP_LINEAR
	anim.play(clip,.10)

## True while a clip of its own is running, so walking and being hit must not replace it.
static func busy(e:Dictionary)->bool:
	var anim:AnimationPlayer=e.get("anim")
	return anim!=null and anim.is_playing() and str(anim.current_animation) in CLIPS

static func fx(w:FortWorld,pos:Vector3,end:Vector3,message:String,cue:String)->void:
	if cue=="maw_coal":
		w.sound.play_at("frost_shell",pos,-9.,.7)
		if DisplayServer.get_name()=="headless":return
		FortBurst.warning(w,end,2.4,FLIGHT,Color(1.,.36,.10))
		FortShell.launch(w,"enemy_shell",pos,end,FLIGHT)
		FortBurst.sparks(w,pos,TINT,4.5,.4)
		return
	var e:Dictionary=w.enemies.get(int(message),{})
	if e.is_empty():return
	var body:Node3D=e.node
	_clear(e)
	match cue:
		"maw_windup":
			_act(w,e,"Slam");w.sound.play_at("brute_roar",pos,-1.,.8,70.)
			e.maw_marker=FortBurst.warning(w,end,SLAM_RADIUS,SLAM_AT)
		"maw_slam":
			w.sound.play_at("slam",end,4.,.72,140.)
			FortBurst.slam(w,end,SLAM_RADIUS,TINT,1.45)
			FortBurst.light(w,end+Vector3.UP,TINT,4.,11.,.35)
			FortStrike.quake(w,end,1.,24.)
		"maw_lob":_act(w,e,"Lob");w.sound.play_at("fuse",pos,-3.,.7,60.)
		"maw_wind":
			_act(w,e,"Charge_Up");w.sound.play_at("brute_roar",pos,1.,.95,80.)
			e.maw_marker=FortBurst.lane(w,pos,end,WIDTH,WIND+.1)
			FortBurst.dust(w,pos,2.2,.7,1.)
		"maw_charge":
			_act(w,e,"Charge");e.maw_dust=w.clock
			FortStrike.quake(w,pos,.4,18.)
		"maw_bump":
			w.sound.play_at("slam",end,-1.,1.2);FortBurst.hit(w,end,TINT,2.);FortStrike.quake(w,end,.6,10.)
		"maw_stop":
			_act(w,e,"Idle");e.erase("maw_clip");FortBurst.dust(w,pos,2.6,.8,.9)
		"maw_stagger":
			_act(w,e,"Stagger");w.sound.play_at("blast",pos,-4.,.8,70.)
			FortStrike.quake(w,pos,.55,16.)
			FortBurst.dust(w,pos,3.,.95,1.,false)
			FortBurst.sparks(w,pos+Vector3.UP*1.8+body.basis.z*1.2,TINT,6.5,.8,false,.06)
			e.maw_open=w.clock+STAGGER
		"maw_roar":
			_act(w,e,"Roar");w.sound.play_at("brute_roar",pos,6.,.62,160.)
			FortStrike.quake(w,pos,.7,26.)
			FortBurst.wave(w,pos,9.,TINT,1.1,1.3)
			FortBurst.sparks(w,pos+Vector3.UP*2.4,TINT,8.,1.1,false,.06)
			FortBurst.light(w,pos+Vector3.UP*2.4,TINT,4.5,13.,.9)
		"maw_flee":
			w.sound.play_at("brute_roar",pos,0.,.7,120.)
			FortBurst.puffs(w,pos+Vector3.UP,3.,1.9,1.5,Color(.62,.55,.55),Color(.42,.36,.38),Color(.24,.20,.24,.85),false,2.,.8)
			w.crowd.release(e,w.clock)
			w.enemies.erase(int(message));body.queue_free()

## Dust under a charge, and the clip watch. Every machine, once a frame.
static func watch(w:FortWorld,e:Dictionary)->void:
	if e.get("maw_clip","")=="Charge" and w.clock>=float(e.get("maw_dust",0.)):
		e.maw_dust=w.clock+.13
		FortBurst.dust(w,e.node.position+Vector3.UP*.35,1.9,1.15,.9)
		if FortGraphics.shake:FortStrike.quake(w,e.node.position,.28,14.)

## The last of it: a held breath, then the oven bursts.
static func perish(w:FortWorld,body:Node3D)->void:
	if DisplayServer.get_name()=="headless":return
	var at:=body.position
	FortBurst.sparks(w,at+Vector3.UP*2.,TINT,6.,1.1,false,.06)
	var fuse:=body.create_tween()
	fuse.tween_interval(1.25)
	fuse.tween_callback(func():
		w.sound.play_at("blast",at,5.,.72,160.)
		FortBurst.explosion(w,at+Vector3.UP*.3,6.5)
		FortBurst.wave(w,at,12.,Color(1.,.80,.42),1.1,1.7)
		FortStrike.quake(w,at,1.,40.))
