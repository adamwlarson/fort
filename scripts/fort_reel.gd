class_name FortReel
extends RefCounted
## Fort 57: how raiders take a blow. The host decides, every machine shows it. `react` is one of
## "stagger", "knock" and "launch"; bosses and brutes shrug off what they should.
##
## The host only ever moves a raider along the ground. Height, spin and lean are worked out from the
## time since the blow by every machine for itself, so nothing extra travels with the raid.
## Two more kinds are sent but never asked for: "flinch" (no harm done) and "pop" (struck in the air).
const HEAVY:=["Brute","Chieftain","Shieldguard","Stonebear","Thornshield"]
const BOSSES:=["Colossus","Vargan","Kilnmaw","Emberdrake","Frostwyrm"]
const G:=24.
const TIME:={"flinch":.24,"stagger":.27,"knock":.7}
## After the landing: one low bounce, a moment on the back, and up again.
const BOUNCE:=.22
const LIE:=.14
const RISE:=.34
const POPS:=3
## Being hit again and again wears off: each reaction adds to `tired`, which fades at this rate.
const RECOVER:=.5
const TIRED:=2.4
const FALL:=22.
const DRAG:=14.
static var thud_at:=0
static var thuds:=0

# ------------------------------------------------------------------ deciding (host)
## Host: a move struck `struck` (enemy ids still alive). Sets stuns and broadcasts what to show.
## `strength` is the move's power, 1 to 4, and a little more for a full charge.
static func react(w:FortWorld,struck:Array,kind:String,from:Vector3,strength:float)->void:
	if not w.multiplayer.is_server():return
	var groups:={}
	for id in struck:
		var e:Dictionary=w.enemies.get(id,{})
		if e.is_empty() or e.hp<=0.:continue
		var real:=_resolve(w,e,kind)
		if real=="":continue
		if groups.has(real):groups[real].append(id)
		else:groups[real]=[id]
	for real in groups:
		w.broadcast("recv_reel",[groups[real],real,from,strength])
		if real=="flinch":continue
		for id in groups[real]:
			if w.enemies.has(id):_hinder(w,int(id),w.enemies[id],real,from,_force(strength))

static func _force(strength:float)->float:
	return clampf(.6+.2*strength,.6,1.7)

static func heavy(e:Dictionary)->bool:
	# A marked champion carries banners and crests, and should not be juggled either.
	return e.kind in HEAVY or e.has("elite")

## What a blow really does to this raider, after its size and how often it was just hit.
static func _resolve(w:FortWorld,e:Dictionary,kind:String)->String:
	if e.kind in BOSSES:return "flinch"
	var r:Dictionary=e.get("reel",{})
	if not r.is_empty() and r.kind=="launch" and _grounded(r)<BOUNCE+LIE:
		if int(e.get("pops",0))>=POPS:return ""
		e.pops=int(e.get("pops",0))+1
		return "pop"
	if heavy(e):kind={"launch":"knock","knock":"stagger"}.get(kind,"flinch")
	elif e.has("fauna"):kind="knock" if kind!="stagger" and not FortWildlife.SPECIES[e.kind].big else "stagger"
	elif kind=="launch" and e.kind in FortStrike.FLYING:kind="knock"
	var tired:=maxf(0.,float(e.get("tired",0.))-(w.clock-float(e.get("tired_at",w.clock)))*RECOVER)
	if tired>=TIRED:kind={"launch":"knock","knock":"stagger"}.get(kind,"flinch")
	# A light poke does not call off a blow the ground is already warning of.
	if kind=="stagger" and winding(w,e):kind="flinch"
	if kind!="flinch":tired+=1.
	e.tired=tired;e.tired_at=w.clock
	return kind

## In the middle of a telegraphed attack?
static func winding(w:FortWorld,e:Dictionary)->bool:
	return e.has("vale_cast") or e.has("briar_cast") or float(e.get("windup",0.))>0. or float(e.get("slam_at",0.))>w.clock or w.committed(e)

static func _hinder(w:FortWorld,id:int,e:Dictionary,kind:String,from:Vector3,s:float)->void:
	var r:Dictionary=e.get("reel",{})
	if r.is_empty():return
	e.stun=maxf(e.stun,float(e.reel_until)-w.clock)
	# Whatever it was about to do is off.
	e.erase("swing_target");e.erase("bite_id")
	if float(e.get("strike_at",0.))>0.:e.strike_at=0.
	if float(e.get("slam_at",0.))>0.:e.slam_at=0.
	if float(e.get("dive_at",0.))>0.:e.dive_at=0.
	if FortEncounters.is_wild(int(e.camp)):e.windup=0.
	if e.has("legion"):w.encounters.legion.interrupt(id,e);e.think_next=0.
	if e.has("vale_cast"):FortRaidcraft.Vale.interrupt(w,id,e)
	e.attack=minf(e.attack,.7);e.moving=false;e.climbing=false;e.think_at=0.;e.pinned_until=0.
	var push:Vector3=e.get("impulse",Vector3.ZERO);push.y=0.
	var away:=_away(e,from)
	var carried:=minf(push.length_squared()/(2.*DRAG),6.)
	if kind=="stagger":return
	if kind=="knock":
		var want:=(1.1+1.5*s)*(.6 if heavy(e) else 1.)
		var room:=_room_behind(w,e,away,clampf(maxf(want,carried),0.,5. if not heavy(e) else 3.),.65)
		e.impulse=away*sqrt(2.*DRAG*maxf(0.,room))
	else:
		# In the air nothing slows it down: spread the distance over the flight.
		var far:=(1.1+.7*s if kind=="launch" else .7)+carried*.35
		e.impulse=away*(_room_behind(w,e,away,far,1.05)/maxf(.2,r.air));e.air_until=w.clock+float(r.air)

## A wall behind it: stop short, or come back off it a little, so that nobody lies halfway through.
static func _room_behind(w:FortWorld,e:Dictionary,away:Vector3,far:float,clear:float)->float:
	var at:Vector3=e.node.position
	if e.node.collision_mask==0 or _plain(w,at) and _plain(w,at+away*far*.5) and _plain(w,at+away*(far+clear)):return far
	var hit:=FortGround.sight(w.get_world_3d().direct_space_state,at+Vector3.UP*.7,at+Vector3.UP*.7+away*(far+clear))
	if hit.is_empty() or hit.normal.y>.7:return far
	return clampf(at.distance_to(hit.position-Vector3.UP*.7)-clear,-.7,far)

static func _away(e:Dictionary,from:Vector3)->Vector3:
	var out:Vector3=e.node.position-from;out.y=0.
	if out.length_squared()<.0025:out=-e.node.basis.z
	return out.normalized()

## Host, every frame while something pushes a raider. Never through walls, off the map, up a cliff
## or into a pocket the raid could not walk out of.
static func drive(w:FortWorld,e:Dictionary,delta:float)->void:
	var push:Vector3=e.impulse
	var body:CharacterBody3D=e.node
	var pos:=body.position
	push.y=0.
	var speed:=push.length()
	if speed>.2:
		var to:=pos+push*delta
		var edge:=w.frontier_radius()-1.
		var reach:=Vector2(to.x,to.z).length()
		if reach>edge and reach>Vector2(pos.x,pos.z).length():push=Vector3.ZERO;to=pos
		elif body.collision_mask==0:body.position=Vector3(to.x,pos.y,to.z)
		elif not _open(w,pos,to):push=Vector3.ZERO;to=pos
		elif _plain(w,pos) and _plain(w,to):body.position=Vector3(to.x,pos.y,to.z)
		else:
			var hit:=body.move_and_collide(push*delta)
			if hit:
				var side:=hit.get_normal()
				if side.y<.5:
					side.y=0.;side=side.normalized()
					# Along the wall, and most of the speed is gone.
					push=(push-side*minf(0.,push.dot(side)))*.6
					body.move_and_collide(hit.get_remainder().slide(side)*.6)
				else:body.move_and_collide(hit.get_remainder().slide(hit.get_normal()))
		if w.clock>=float(e.get("air_until",0.)):push=push.move_toward(Vector3.ZERO,DRAG*delta)
	elif speed>0.:push=Vector3.ZERO
	if body.collision_mask==0:
		if push==Vector3.ZERO:e.erase("impulse")
		else:e.impulse=push
		return
	# Feet: up a slope at once, down one at falling speed, onto whatever floor is there.
	pos=body.position
	var ground:=FortGround.height(pos.x,pos.z)
	var settled:=true
	if pos.y<=ground+.35 and _plain(w,pos) or pos.y<=ground:body.position.y=ground;e.sink=0.
	else:
		var sink:=float(e.get("sink",0.))+FALL*delta
		var floor_hit:=body.move_and_collide(Vector3.DOWN*sink*delta)
		if floor_hit and floor_hit.get_normal().y>.5:sink=0.
		elif body.position.y<=ground:body.position.y=ground;sink=0.
		else:settled=false
		e.sink=sink
	if push==Vector3.ZERO and settled:
		e.erase("impulse");body.velocity=Vector3.ZERO
	else:e.impulse=push

## Open ground with nothing built beside it needs no physics.
static func _plain(w:FortWorld,at:Vector3)->bool:
	var field:=w.horde.field
	if not field.ready:return false
	var c:=field.index(at)
	return c>=0 and field.open[c]==1

static func _open(w:FortWorld,from:Vector3,to:Vector3)->bool:
	var near:=FortGround.height(from.x,from.z)
	if from.y>near+.6:return true
	var run:=Vector2(to.x-from.x,to.z-from.z).length()
	# The land is not solid to raiders, so a cliff has to be refused here.
	if absf(FortGround.height(to.x,to.z)-near)>run*1.3+.02:return false
	var field:=w.horde.field
	if not field.ready:return true
	var a:=field.index(from);var b:=field.index(to)
	if a<0 or b<0 or a==b or field.kind[b]!=FortField.FREE:return true
	return field.cost(b,false)<FortField.FAR or field.cost(a,false)>=FortField.FAR

# ------------------------------------------------------------------ everyone
## Everyone: message "recv_reel".
static func show(w:FortWorld,struck:Array,kind:String,from:Vector3,strength:float)->void:
	var s:=_force(strength)
	for id in struck:
		if w.enemies.has(id):_begin(w,int(id),w.enemies[id],kind,from,s)

static func _begin(w:FortWorld,id:int,e:Dictionary,kind:String,from:Vector3,s:float)->void:
	var old:Dictionary=e.get("reel",{})
	# A nudge never interrupts a tumble.
	if kind=="flinch" and not old.is_empty() and old.kind!="flinch":return
	w.crowd.release(e,w.clock)
	var away:=_away(e,from)
	var r:={"kind":"launch" if kind=="pop" else kind,"t":0.,"s":s,"away":away,"id":id,"clip":"","at":0.,"air":0.,"up":0.,"h":0.,"turn":0.,"turn_to":0.,"side":1. if id%2 else -1.,"size":1.,"beat":0}
	var shape:=e.node.get_child(0) as CollisionShape3D
	r.mid=shape.position.y*.9 if shape else .75
	r.size=.45 if e.kind in BOSSES else (.62 if heavy(e) else 1.)
	r.flying=e.kind in FortStrike.FLYING
	if kind=="knock" or r.kind=="launch":
		# Fall straight back or straight forward, whichever is nearer to how it stood.
		var back:bool=old.get("back",true) if kind=="pop" and not old.is_empty() else e.node.basis.z.dot(away)<.25 or not (e.anim and e.anim.has_animation("Death_B"))
		var way:=away*(-1. if back else 1.)
		r.back=back;r.yaw=atan2(way.x,way.z)
		if e.anim and e.anim.has_animation("Death") and not r.flying:r.clip="Death" if back else "Death_B"
	if r.kind=="launch":
		var peak:=clampf(1.35+.5*s,1.6,2.2)
		r.up=sqrt(2.*G*peak)
		r.turn_to=TAU
		if kind=="pop":
			r.up=5.6
			if not old.is_empty():
				var mid_air:bool=old.t<old.air
				r.h=_height(old);r.at=old.at
				# Each pop has less room above it, so a long juggle does not climb into the sky.
				r.up=minf(5.6,sqrt(2.*G*maxf(.3,2.5-r.h))) if mid_air else 3.4
				# Carry on turning from where it was. If nearly round, stop there.
				r.turn=_turn(old);r.turn_to=old.turn_to
				if mid_air and r.turn_to-r.turn<1.2:r.turn_to+=TAU
			r.popped=true
		r.air=(r.up+sqrt(r.up*r.up+2.*G*r.h))/G
		if kind!="pop":e.pops=0
	r.ground=e.node.position.y
	r.long=r.air+BOUNCE+LIE+RISE if r.kind=="launch" else float(TIME[r.kind])
	e.reel=r
	if kind!="flinch":
		e.reel_until=maxf(float(e.get("reel_until",0.)),w.clock+r.long)
		if kind=="pop":e.reel_until=w.clock+r.long
		e.attack=minf(e.attack,.7);e.moving=false
	if r.clip!="" and kind!="pop":e.anim.play(r.clip,.05)
	if (kind=="knock" or kind=="launch") and not r.flying:_dust(w,e.node.position,.9*s,.42)

## Is this raider in the air or on the ground and unable to act?
static func helpless(e:Dictionary,clock:float)->bool:
	return clock<float(e.get("reel_until",0.))

## True while the tumble moves the skeleton itself, so walking and "Hit" must not.
static func gripped(e:Dictionary)->bool:
	return e.has("reel") and e.reel.clip!=""

## Seconds since it came down.
static func _grounded(r:Dictionary)->float:
	return r.t-r.air if r.kind=="launch" else INF

static func _height(r:Dictionary)->float:
	if r.kind!="launch":return 0.
	var t:float=r.t
	if t<r.air:return maxf(0.,r.h+r.up*t-.5*G*t*t)
	t-=r.air
	return .5*G*t*(BOUNCE-t) if t<BOUNCE else 0.

## How far above its ground position a raider is drawn right now.
static func lift(e:Dictionary)->float:
	return _height(e.reel) if e.has("reel") else 0.

## How far round it has gone. Slow to start and to finish, or it looks like a coin.
static func _turn(r:Dictionary)->float:
	var u:=clampf(r.t/maxf(.01,r.air),0.,1.)
	u=u-sin(TAU*u)*.07
	return lerpf(r.turn,r.turn_to,u)

## Everyone, every frame, for one raider's visual, after it has been placed.
static func pose(w:FortWorld,e:Dictionary,delta:float)->void:
	if not e.has("reel"):return
	var r:Dictionary=e.reel
	if w.clock>=float(e.get("hold",0.)):r.t+=delta
	if r.t>=r.long:_finish(e);return
	var body:Node3D=e.node
	if r.has("yaw"):
		var ease_in:=1.-exp(-20.*delta)
		body.rotation.y=lerp_angle(body.rotation.y,r.yaw,ease_in);e.yaw=body.rotation.y
	if DisplayServer.get_name()=="headless":return
	var visual:Node3D=e.visual
	var back:Vector3=(r.away as Vector3).rotated(Vector3.UP,-body.rotation.y)
	var axis:=Vector3(back.z,0.,-back.x)
	var t:float=r.t;var s:float=r.s;var size:float=r.size
	match r.kind:
		"launch":
			var h:=_height(r);var angle:=_turn(r)
			# The ground may fall away or rise under it; the arc does not care until it lands.
			if t<r.air:h=maxf(0.,h+(float(r.ground)-body.position.y)*(1.-t/r.air))
			else:
				if r.beat==0:r.beat=1;_land(w,e,1.)
				if t-r.air>=BOUNCE and r.beat==1:r.beat=2;_dust(w,body.position,.7,.3)
			var turn:=Quaternion(axis,angle)
			var down:=clampf((t-r.air)/.08,0.,1.)*clampf((r.long-t)/RISE,0.,1.)
			if t<r.air:turn=Quaternion(Vector3.UP,r.side*.35*sin(PI*t/r.air))*turn
			elif t-r.air<BOUNCE:turn=Quaternion(axis,-.2*sin(PI*(t-r.air)/BOUNCE))*turn
			# In a lake it floats on its back rather than lying on the bed.
			if down>0. and body.position.y<FortGround.WATER-.5:h+=(FortGround.WATER-.4-body.position.y)*down
			if down>0.:turn=Quaternion.IDENTITY.slerp(_slope(r,body),down)*turn
			_place(visual,turn,h,r.mid)
			_clip(e,r,_launch_clip(r))
		"knock":
			if r.flying:
				# Thrown up, then a dip before the wings catch it, never into the ground.
				var u:float=t/r.long
				var room:=clampf(body.position.y-FortGround.height(body.position.x,body.position.z)-.3,0.,.9)
				if e.kind=="Gloamwing":room=.25
				var lift:=.75*s*sin(PI*u*2.) if u<.5 else room*sin(PI*u*2.)
				var fade:=(1.-u)*(1.-u)
				_place(visual,Quaternion(axis,1.15*size*sin(PI*sqrt(u))*(1.-u*.4))*Quaternion(Vector3.BACK,r.side*sin(u*13.)*.55*fade),lift,r.mid)
			else:
				# Off its feet, down on its heels, skid, and a late step forward to catch itself.
				var lean:=(1.-exp(-t/.035))*exp(-pow(t/.36,2.))-.24*exp(-pow((t-.52)/.09,2.))
				var hop:=0.
				if t<.24:hop=sin(PI*t/.24)*.26*s*size
				elif t<.42:hop=sin(PI*(t-.24)/.18)*.07*size
				if t>.24 and r.beat==0:r.beat=1;_land(w,e,.55)
				var turn:=Quaternion(axis,lean*(.42+.12*s)*size)*Quaternion(Vector3.UP,r.side*.3*lean)
				_place(visual,turn,hop,0.)
				_clip(e,r,_knock_clip(t)*(.75+.25*size))
		_:
			var u:float=t/r.long
			var jab:=(1.-exp(-t/.022))*pow(1.-u,1.6)
			var amount:=(.30 if r.kind=="stagger" else .11)*(.7+.3*s)*size
			var turn:=Quaternion(axis,amount*jab)*Quaternion(Vector3.UP,r.side*amount*.8*jab)
			_place(visual,turn,0.,0.)
			visual.position+=back*amount*.45*jab

## Turn about a point `mid` up the body, then lift.
static func _place(visual:Node3D,turn:Quaternion,h:float,mid:float)->void:
	visual.quaternion=turn
	visual.position=Vector3(0.,h+mid,0.)-turn*Vector3(0.,mid,0.)

## Flung open on the way up, held there, then flat out as it hits, a jolt, and back up in reverse.
static func _launch_clip(r:Dictionary)->float:
	var t:float=r.t;var land:float=r.air
	if t<land:
		var open:=lerpf(r.at,.44,clampf(t/.16,0.,1.)) if t<land-.18 else 0.
		return open if t<land-.18 else lerpf(.44,.86,(t-land+.18)/.18)
	t-=land
	if t<BOUNCE:return lerpf(.86,1.,t/BOUNCE)-.16*sin(PI*t/BOUNCE)
	t-=BOUNCE+LIE
	if t<=0.:return 1.
	var u:=clampf(t/RISE,0.,1.)
	return 1.-u*u*(3.-2.*u)

static func _knock_clip(t:float)->float:
	if t<.10:return .31*t/.10
	if t<.34:return .31+.05*(t-.1)/.24
	var u:=clampf((t-.34)/.34,0.,1.)
	return .36*(1.-u*u*(3.-2.*u))

static func _clip(e:Dictionary,r:Dictionary,part:float)->void:
	if r.clip=="":return
	r.at=part
	var anim:AnimationPlayer=e.anim
	if anim.current_animation!=r.clip:anim.play(r.clip)
	var want:=part*(anim.current_animation_length-.02)
	var step:=want-anim.current_animation_position
	# Forward steps go through `advance` so that the blend from the last clip runs out.
	if step>=0.:anim.advance(step)
	else:anim.seek(want,true)

## The lean of the hillside it lies on. Floors and walls are level.
static func _slope(r:Dictionary,body:Node3D)->Quaternion:
	if r.has("slope"):return r.slope
	var at:=body.position
	var tilt:=Quaternion.IDENTITY
	if absf(at.y-FortGround.height(at.x,at.z))<.12:
		tilt=Quaternion(Vector3.UP,FortGround.normal(at.x,at.z).rotated(Vector3.UP,-body.rotation.y))
	r.slope=tilt
	return tilt

static func _finish(e:Dictionary)->void:
	var visual:Node3D=e.visual
	visual.position=Vector3.ZERO;visual.quaternion=Quaternion.IDENTITY
	if e.reel.clip!="":
		# Have the usual loop choose walking or standing again on its very next look.
		e.pose=-1;e.pose_at=0.
		if e.rigged and int(e.stride)==0:e.stride=1
	e.erase("reel")

# ------------------------------------------------------------------ dust and noise
static func _dust(w:FortWorld,at:Vector3,radius:float,size:float)->void:
	if FortBurst.distant(w,at,45.) or not _room():return
	if at.y<FortGround.WATER and FortGround.wet(at.x,at.z):FortParticles.wade(w,at,true,false)
	else:FortBurst.dust(w,at+Vector3.UP*.12,radius,size,.6)

static func _land(w:FortWorld,e:Dictionary,weight:float)->void:
	var at:Vector3=e.node.position
	_dust(w,at,1.35*weight+.2,.52*weight+.1)
	w.sound.play_at("hammer" if weight>.9 else "step_stone",at,-13. if weight>.9 else -5.,.62,34.)

## A sweep can put a dozen raiders down at once: a few puffs say it as well as twelve.
static func _room()->bool:
	var now:=Time.get_ticks_msec()
	if now-thud_at>90:thud_at=now;thuds=0
	thuds+=1
	return thuds<=5

# ------------------------------------------------------------------ the last blow
## Everyone: the body flies on from the height and pose it had, or off its feet if the blow was
## strong, and lies where it lands. Anything weaker falls as it always did.
static func thrown(w:FortWorld,e:Dictionary,push:Vector3)->void:
	var r:Dictionary=e.get("reel",{})
	var kick:=push.y
	push.y=0.
	var speed:=push.length()
	var large:bool=e.big or heavy(e) or e.kind in BOSSES
	var tumbling:bool=not r.is_empty() and r.kind=="launch" and not r.flying
	var flying:bool=e.kind in FortStrike.FLYING
	if DisplayServer.get_name()=="headless" or flying or large or not (tumbling or speed>7. or kick>.5):
		FortStrike.fall(w,e,push)
		if not r.is_empty():_ease_home(e)
		return
	FortStrike.fall(w,e,Vector3.ZERO)
	var body:Node3D=e.node;var visual:Node3D=e.visual;var anim:AnimationPlayer=e.anim
	var away:=push.normalized() if speed>.5 else (r.away as Vector3 if tumbling else -body.basis.z)
	var h:float=visual.position.y if tumbling and r.t<r.air else 0.
	var up:=clampf((speed-5.)*.5+kick*.9,0.,8.)
	var turn:=0.;var turn_to:=0.;var mid:float=r.get("mid",.72)
	if tumbling:
		h=maxf(0.,_height(r))
		up=maxf(up,maxf(2.4,float(r.up)-G*r.t+1.2)) if r.t<r.air else maxf(up,2.2)
		turn=_turn(r);turn_to=r.turn_to
		away=push.normalized() if speed>1.5 else r.away
	var air:=(up+sqrt(up*up+2.*G*h))/G
	if not tumbling and air>.5:turn_to=TAU
	# Where it comes down. A wall, a ledge or the edge of a floor keeps it here.
	var far:=away*clampf(speed*.2,.5 if tumbling else 0.,4.2)*clampf(air/.6,.6,1.3)
	var drop:=0.
	for part in [1.,.5,0.]:
		var rest:Vector3=body.position+far*part
		if part==0.:far=Vector3.ZERO;break
		var level:float=w.castle.floor_at(Vector3(rest.x,body.position.y,rest.z)) if w.castle else FortGround.height(rest.x,rest.z)
		if absf(level-body.position.y)<=.35+.7*far.length()*part and FortSiege.clear(w,body.position,rest):far*=part;drop=level-body.position.y;break
	var turned:=body.rotation.y
	var local:=far.rotated(Vector3.UP,-turned);var lean:=away.rotated(Vector3.UP,-turned)
	var axis:=Vector3(lean.z,0.,-lean.x)
	if anim and r.get("clip","")!="":
		# Go on with the fall it was already in, and be flat when it lands.
		var length:=anim.get_animation(r.clip).length
		var at:float=r.at*length
		anim.play(r.clip,0.,clampf((length-at)/maxf(air,.12),.0,2.2));anim.seek(at,true)
	elif anim and anim.assigned_animation!="" and air>.3:anim.speed_scale=clampf(anim.get_animation(anim.assigned_animation).length/(air+.12),.8,1.8)
	var tilt:=FortGround.normal(body.position.x+far.x,body.position.z+far.z).rotated(Vector3.UP,-turned) if absf(body.position.y+drop-FortGround.height(body.position.x+far.x,body.position.z+far.z))<.12 else Vector3.UP
	var lie:=Quaternion(Vector3.UP,tilt)
	var from_turn:=visual.quaternion;var from_pos:=visual.position
	var landed:=[false]
	var fly:=func(t:float)->void:
		var u:=clampf(t/air,0.,1.)
		var spin:=lerpf(turn,turn_to,u-sin(TAU*u)*.05)
		var high:=h+up*t-.5*G*t*t if t<air else 0.
		var after:=t-air
		if after>0.:
			if not landed[0]:
				landed[0]=true
				_dust(w,body.position+far+Vector3.UP*drop,1.3,.55)
				w.sound.play_at("hammer",body.position+far,-13.,.56,34.)
			if after<BOUNCE:high=.42*G*after*(BOUNCE-after)
		var q:=Quaternion(axis,spin)
		if after>0.:q=Quaternion.IDENTITY.slerp(lie,clampf(after/.1,0.,1.))*q
		var spot:=local*u+Vector3(0.,high+drop*u+mid,0.)-q*Vector3(0.,mid,0.)
		# The first instant still has the lean it died with.
		var fresh:=clampf(t/.07,0.,1.)
		visual.quaternion=from_turn.slerp(q,fresh);visual.position=from_pos.lerp(spot,fresh)
	var tween:=body.create_tween()
	tween.tween_method(fly,0.,air+BOUNCE+.02,air+BOUNCE+.02)

## A body that falls in the usual way first loses the lean it had.
static func _ease_home(e:Dictionary)->void:
	var visual:Node3D=e.visual
	if DisplayServer.get_name()=="headless":return
	var tween:=visual.create_tween().set_parallel()
	tween.tween_property(visual,"position",Vector3.ZERO,.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(visual,"quaternion",Quaternion.IDENTITY,.2)
