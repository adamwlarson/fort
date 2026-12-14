class_name FortMounts
extends RefCounted
## IDs 0, 1 and 2 match the original workshop gear and old checkpoints.
## Sky companions are earned by the crew. The choice and input are personal.
enum { FOOT, HORSE, JET, HART, DRAKE, RAY }
const MODELS:=["","horse","kiln_ride_jet","kiln_ride_hart","kiln_ride_drake","kiln_ride_ray"]
const TITLES:=["On foot","Brassbell","Jetpack","Moonhart","Cinderwing","Tidefin"]
const TYPES:=["Dwarf","Mountain cob","Workshop flight","Spirit stag","Ember dragon","Storm ray"]
const TINTS:=["ffdd93","ffbb6d","ff9550","71ffca","ff974d","79dbff"]
const TIPS:=[
	"Walk, gather and build. T cycles your workshop gear.",
	"Hold Shift to gallop. Space jumps walls and fences.",
	"Hold Space to climb. Land to refill your fuel.",
	"Jump, then tap Space again in midair to leap in a new direction.",
	"Space climbs. Release to glide. Shift dives. Land or cross a gold spiral to refill lift.",
	"Skim water for a surge of speed that lasts onto land. Space launches you forward."]
const MAX_WIND:=4.8
const SKIM_TIME:=4.
var wind:=MAX_WIND
var air_jump:=false
var surge:=0.
var wake:=0.
var burst:=0.
var flight_hold:=0.
var current:=-1
var splash_clock:=0.
var trails:Array[CPUParticles3D]=[]

static func riding(mode:int)->bool:return mode==HORSE or mode in [HART,DRAKE,RAY]

static func available(w:FortWorld,mode:int)->bool:
	match mode:
		FOOT:return true
		HORSE,JET:return w.workshop_level>mode
		HART:return w.expedition.tales.count()>=1
		DRAKE:return w.expedition.tales.count()>=3
		RAY:return w.expedition.tales.done(3)
	return false

static func requirement(w:FortWorld,mode:int)->String:
	match mode:
		HORSE:return "Deposit crystal   %d / 8"%w.lifetime_crystal
		JET:return "Deposit crystal   %d / 20"%w.lifetime_crystal
		HART:return "Complete one Sky Tale"
		DRAKE:return "Sky Tales   %d / 3"%w.expedition.tales.count()
		RAY:return "Finish The Cloud Skater"
	return ""

static func clue(w:FortWorld,mode:int)->int:
	var tales:=w.expedition.tales
	if mode==RAY:return 3
	for level in range(1,9):
		for i in tales.KEYS.size():
			if tales.tier(i)==level and not tales.done(i):return i
	return 0

static func unlock_text(w:FortWorld,i:int)->String:
	var fresh:=PackedStringArray()
	var count:=w.expedition.tales.count()
	if count==1:fresh.append(TITLES[HART])
	if count==3:fresh.append(TITLES[DRAKE])
	if i==3:fresh.append(TITLES[RAY])
	return "" if fresh.is_empty() else "    ·    P   Ride "+" & ".join(fresh)

static func request(w:FortWorld,p:FortPlayer,mode:int)->void:
	if not available(w,mode) or p.mounted_ballista>=0:return
	if not w._allow(p.peer_id,"travel",.3):return
	if riding(mode) and FortRecovery.horse_blocked(p,p.position,p.visual_root.rotation.y):
		w.personal(p.peer_id,"Move to open ground to call "+TITLES[mode])
		return
	p.set_travel_mode(mode)
	if mode>=HART:w.personal(p.peer_id,TITLES[mode]+"   /   "+TIPS[mode])

func readout(mode:int)->String:
	match mode:
		HART:return "Moonhart   ·   "+("Leap" if air_jump else "Land")
		DRAKE:return "Updraft   %.1f s"%wind if current>=0 else "Lift   %.1f s"%wind
		RAY:return "Surge   %.1f s"%wake if wake>0. else ("Launch  %.1f s"%surge if surge>0. else "Launch ready")
	return ""

func reset()->void:
	# A change of gear in the air cannot restore lift or a spent double jump.
	trails.clear()
	burst=0.;flight_hold=0.;current=-1

func find_current(p:FortPlayer)->int:
	var tales:FortExpedition.Tales=p.world.expedition.tales
	for i in tales.KEYS.size():
		if tales.tier(i)>p.world.hearth_level or FortGround.flat(p.position,tales.center(i))>9.:continue
		var height:=p.position.y-tales.marker(i,1).y
		if height>=2. and height<=24.:return i
	return -1

func speed(p:FortPlayer,dt:float,sprint:bool)->float:
	if p.is_on_floor():
		air_jump=true
		wind=minf(MAX_WIND,wind+dt*1.18*(1.25 if p.boons.has("wild") else 1.))
	var recovery:=dt*(1.25 if p.boons.has("wild") else 1.)
	wake=maxf(0.,wake-dt);surge=maxf(0.,surge-recovery);burst=maxf(0.,burst-dt)
	match p.travel_mode:
		HORSE:return 1.85
		HART:return 1.62
		DRAKE:
			current=-1 if p.is_on_floor() else find_current(p)
			if current>=0:wind=minf(MAX_WIND,wind+dt*4.5)
			if p.is_on_floor():return 1.21
			return 2.76 if sprint else 2.29
		RAY:
			if on_water(p) and absf(p.position.y-FortGround.WATER)<.65:wake=SKIM_TIME
			return 2.78 if burst>0. else (2.48 if wake>0. else 1.54)
	return 1.

func on_water(p:FortPlayer)->bool:
	return FortGround.wet(p.position.x,p.position.z) and p.position.y<=FortGround.WATER+.6

func launch(p:FortPlayer,dir:Vector3,impulse:float)->void:
	if dir.length_squared()>.05:
		p.velocity.x=dir.x*impulse;p.velocity.z=dir.z*impulse
	p.jump_buffer=0.;p.coyote_time=0.
	p.world.sound.play_at("swing",p.position,-9.,.74,16.)

func vertical(p:FortPlayer,dt:float,dir:Vector3,enabled:bool,jump:bool,sprint:bool)->void:
	var tapped:=enabled and p.jump_buffer>0.
	var ground:=p.coyote_time>0.
	p.velocity.y-=24.*dt
	match p.travel_mode:
		HART:
			if tapped and (ground or air_jump):
				if not ground:air_jump=false
				launch(p,dir,13. if ground else 16.)
				p.velocity.y=10.9 if ground else 10.1
		DRAKE:
			var height:=p.position.y-FortGround.height(p.position.x,p.position.z)
			if enabled and (jump or tapped) and wind>.0 and height<24.:
				if ground:launch(p,dir,9.);p.velocity.y=7.
				wind=maxf(0.,wind-dt*(.5 if p.boons.has("dragon") else 1.))
				p.velocity.y=move_toward(p.velocity.y,minf(12. if p.boons.has("dragon") else 9.6,(24.-height)*2.),dt*54.)
			elif not p.is_on_floor() and p.velocity.y<0.:
				# Lose height slowly while gliding. A dive trades altitude for speed.
				var fall:=-12. if sprint and enabled else (-2.15 if dir.length_squared()>.05 else -4.8)
				p.velocity.y=move_toward(p.velocity.y+24.*dt,fall,dt*27.)
		RAY:
			var water:=on_water(p)
			if tapped and (ground or water) and surge<=0.:
				launch(p,dir if dir.length_squared()>.05 else p.aim_direction(),20.)
				p.velocity.y=7.7;burst=.94;surge=2.5
			elif water and (burst<=0. or p.velocity.y<.1):
				p.velocity.y=clampf((FortGround.WATER+.18-p.position.y)*9.,-2.4,6.5)
			elif not water and p.velocity.y<0. and not p.is_on_floor():
				p.velocity.y=maxf(p.velocity.y,-4.8)
	if tapped:p.jump_buffer=0.

func attach(p:FortPlayer)->void:
	if DisplayServer.get_name()=="headless":return
	var tint:=Color(TINTS[p.travel_mode])
	for side in [-1.,1.]:
		var fx:=FortParticles.emitter("Stardust",20,.59,FortParticles.quad(Vector2.ONE*.099,true))
		fx.local_coords=false;fx.one_shot=false;fx.explosiveness=0.
		fx.color_ramp=FortParticles.ramp([Color(tint,.88),Color(tint,.61),Color(tint,0.)])
		fx.scale_amount_curve=FortParticles.curve([.59,1.,.15])
		fx.spread=32.;fx.direction=Vector3.BACK;fx.gravity=Vector3(0,-1.,0)
		fx.initial_velocity_min=.16;fx.initial_velocity_max=.72
		fx.position=Vector3(.23*side,.21,-.53)
		if p.travel_mode==DRAKE:fx.position=Vector3(.11*side,.95,-2.15)
		if p.travel_mode==RAY:fx.position=Vector3(1.26*side,.9,-.89)
		p.mount_visual.add_child(fx);trails.append(fx)

func pose(p:FortPlayer,dt:float,speed_now:float,air:bool)->void:
	var flying:=p.travel_mode==DRAKE
	if flying:
		var high:=not p.is_on_floor() if p.is_local_player() else p.position.y-FortGround.height(p.position.x,p.position.z)>2.5
		if air or absf(p.velocity.y)>1. or high:flight_hold=.34
		elif p.is_local_player() and p.is_on_floor():flight_hold=0.
		else:flight_hold=maxf(0.,flight_hold-dt)
		air=flight_hold>0.
	if p.travel_mode==RAY and speed_now>4. and DisplayServer.get_name()!="headless":
		splash_clock-=dt
		if splash_clock<=0. and on_water(p):
			FortParticles.wade(p.world,p.position,false,false)
			splash_clock=.18
	for fx in trails:fx.emitting=p.health>0. and (air or (p.travel_mode==RAY and speed_now>5.))
	var ride:=p.mount_visual
	var bank:=clampf(p.turn_weight*1.36,-.18,.18)
	if flying or p.travel_mode==RAY:
		ride.rotation.z=lerpf(ride.rotation.z,bank,1.-exp(-dt*6.))
		ride.rotation.x=lerpf(ride.rotation.x,clampf(-p.velocity.y*.023,-.23,.26),1.-exp(-dt*5.))
	if p.travel_mode==HART or (flying and not air):
		FortArt.animate_mount(ride,Time.get_ticks_msec()*.001,speed_now,false,air)
		return
	if not ride.has_meta("paces"):return
	var anim:AnimationPlayer=ride.get_meta("paces")
	var flap:=p.velocity.y>1. if flying else speed_now>5.
	var clip:="Leap" if flap else "Glide"
	if anim.current_animation!=clip:anim.play(clip,.24)
	anim.speed_scale=clampf(.92+.019*speed_now,.9,1.53)
