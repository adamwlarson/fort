class_name FortRecovery
extends RefCounted

# The cob’s body turns with the animation, independently of the camera.
# The horizontal chest stays high enough for the steeper ramps.
const RIDER_RADIUS:=.46
const RIDER_HEIGHT:=2.4
const SADDLE_Y:=RIDER_HEIGHT*.5+.02
const COB_RADIUS:=.385
const COB_LENGTH:=2.22

static func horse_pose(yaw:float)->Transform3D:
	var heading:=Basis(Vector3.UP,yaw)
	return Transform3D(heading*Basis(Vector3.RIGHT,PI*.5),heading*Vector3(0,1.29,.055))

static func horse_blocked(p:FortPlayer,at:Vector3,yaw:float,turn_only:=false,inset:=0.,mask:=1)->bool:
	var space:=p.get_world_3d().direct_space_state
	var query:=PhysicsShapeQueryParameters3D.new()
	query.exclude=[p.get_rid()]
	query.collision_mask=mask
	query.shape=p.horse_shape.shape if inset==0. else capsule(COB_RADIUS-inset,COB_LENGTH-2.*inset)
	var pose:=horse_pose(yaw)
	pose.origin+=at
	query.transform=pose
	if not space.intersect_shape(query,1).is_empty():return true
	if turn_only:return false
	# The wider base touches a slope slightly higher than the walking capsule.
	# Keep the rider's head test fixed while allowing that rise at the feet.
	var rise:=.07 if not FortMounts.riding(p.travel_mode) else 0.
	query.shape=capsule(RIDER_RADIUS-inset,RIDER_HEIGHT-2.*inset-rise)
	query.transform=Transform3D(Basis.IDENTITY,at+Vector3.UP*(SADDLE_Y+rise*.5))
	return not space.intersect_shape(query,1).is_empty()

static func capsule(radius:float,height:float)->CapsuleShape3D:
	var shape:=CapsuleShape3D.new();shape.radius=radius;shape.height=height;return shape

static func occupied(w:FortWorld,p:FortPlayer,pos:Vector3,tight:=false)->bool:
	if FortMounts.riding(p.travel_mode):
		return horse_blocked(p,pos,p.visual_root.rotation.y,false,.055 if tight else 0.,1 if tight else 7)
	var query:=PhysicsShapeQueryParameters3D.new()
	query.shape=capsule(.27 if tight else .36,1.35 if tight else 1.5)
	query.transform=Transform3D(Basis.IDENTITY,pos+Vector3.UP*.77)
	query.collision_mask=1 if tight else 7;query.exclude=[p.get_rid()];query.margin=0
	return not w.get_world_3d().direct_space_state.intersect_shape(query,1).is_empty()

static func landing(w:FortWorld,p:FortPlayer,anchor:Vector3)->Vector3:
	if Vector2(anchor.x,anchor.z).length()>w.frontier_radius()-.8:return Vector3.INF
	var space:=w.get_world_3d().direct_space_state
	var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(anchor+Vector3.UP*.8,anchor-Vector3.UP*3,1))
	if hit.is_empty() or hit.normal.dot(Vector3.UP)<cos(p.floor_max_angle):return Vector3.INF
	var result:Vector3=hit.position+Vector3.UP*.06
	if occupied(w,p,result):return Vector3.INF
	# Reject tiny posts, cliff edges and narrow ledges that cannot support a dwarf.
	var offsets:=[Vector3(.27,0,0),Vector3(-.27,0,0),Vector3(0,0,.27),Vector3(0,0,-.27)]
	if FortMounts.riding(p.travel_mode):
		for end in [-.7,.7]:
			offsets.append(p.visual_root.basis.z*float(end))
	for offset in offsets:
		var probe:=space.intersect_ray(PhysicsRayQueryParameters3D.create(result+offset+Vector3.UP*.2,result+offset-Vector3.UP*.45,1))
		if probe.is_empty() or probe.normal.dot(Vector3.UP)<cos(p.floor_max_angle):return Vector3.INF
	return result

static func destination(w:FortWorld,p:FortPlayer)->Vector3:
	# Prefer nearby ground on this storey; never assume the old fixed spawn is free.
	for radius in [1.5,2.5,4.0,6.0,8.0]:
		for i in 16:
			var point:Vector3=p.position+Vector3(sin(i*TAU/16),0,cos(i*TAU/16))*radius
			var safe:=landing(w,p,point)
			if safe.is_finite():return safe
	for radius in [4.5,7.0,10.0,14.0,18.0]:
		for i in 24:
			var point:=Vector3(sin(i*TAU/24)*radius,FortCastle.BASE+.1,cos(i*TAU/24)*radius)
			var safe:=landing(w,p,point)
			if safe.is_finite():return safe
	return Vector3.INF

static func request(w:FortWorld,id:int,automatic:=false,fallen:=false)->void:
	if not w.multiplayer.is_server() or w.ended or not w.players.has(id):return
	var p:FortPlayer=w.players[id]
	if fallen and p.position.y>=FortGround.height(p.position.x,p.position.z)-5:return
	if automatic and not occupied(w,p,p.position,true):return
	var action:="fall_recovery" if fallen else "unstuck"
	if not w._allow(id,action,2 if fallen else 15):
		if not automatic:w.personal(id,"Recovery is cooling down. Try again in a few seconds.")
		return
	var safe:=destination(w,p)
	if not safe.is_finite():
		w.cooldowns.erase("%d/%s"%[id,action])
		w.personal(id,"No clear landing found. Ask a teammate to clear space near the hearth, then try again.")
		return
	if p.mounted_ballista>=0:w._mount(id,-1)
	w.broadcast("recv_teleport",[id,safe,false])
	w.personal(id,"Moved to clear ground. Your health, equipment and pack are unchanged.")

static func step_up(p:CharacterBody3D,motion:Vector3)->void:
	# A capsule moving only a few centimetres this tick still needs to see
	# beyond the rounded toe to identify a real, walkable tread.
	if not FortGround.standing(p) or p.velocity.y>0 or motion.length_squared()<.00001:return
	var raised:=p.global_transform
	var probe:=motion
	var lift:=.3
	if p is FortPlayer:
		if not p.test_move(raised,motion,p.step_contact):return
		# Native floor motion already handles ramps and sloping ground.
		if p.step_contact.get_normal().y>=cos(p.floor_max_angle):return
		var reach:=.49 if FortMounts.riding(p.travel_mode) else .35
		probe=motion.normalized()*maxf(reach,motion.length())
		lift=.32
	elif not p.test_move(raised,motion):return
	if p.test_move(raised,Vector3.UP*lift):return
	raised.origin.y+=lift
	if p.test_move(raised,probe):return
	raised.origin+=probe
	var collision:=KinematicCollision3D.new()
	if not p.test_move(raised,Vector3.DOWN*(lift+.04),collision):return
	if collision.get_normal().y<cos(p.floor_max_angle):return
	var height:=lift+collision.get_travel().y
	if height>.02 and height<=.301:p.position.y+=height+.005
