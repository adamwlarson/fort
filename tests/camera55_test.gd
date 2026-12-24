extends SceneTree
## The lens stays out of the grass when the arm meets the ground (looking up, walking downhill),
## the dwarf stays in frame, the aim never turns, and rooms far above or below the land are left alone.
var failures:=0
var w:FortWorld
var p:FortPlayer
func _initialize()->void:run.call_deferred()
func check(ok:bool,message:String)->void:
	print(("PASS " if ok else "FAIL ")+message)
	if not ok:failures+=1
func lens()->Vector3:return p.camera.get_camera_transform().origin
func over()->float:
	var at:=lens()
	return at.y-FortGround.height(at.x,at.z)
func settle(ticks:=45)->void:
	for i in ticks:await physics_frame
	await process_frame

func run()->void:
	if not "--fort-test" in OS.get_cmdline_user_args():quit(1);return
	FortSave.test_directory="res://build/camera55_%d"%OS.get_process_id();FortGround.home_override=FortGround.HOME;seed(3434)
	var main:Node=load("res://scenes/main.tscn").instantiate();root.add_child(main);main._solo()
	while main.world==null or main.world.local_player()==null:await process_frame
	w=main.world;w.autosave_enabled=false;w.expedition.configure(3434);w.set_hearth_level(3)
	p=w.local_player();p.invulnerable=1e6;p.trauma=0.
	var arm:=p.camera.get_parent() as SpringArm3D

	w.recv_teleport(1,FortGround.on(Vector3(20,0,24),.4));p.look_yaw=PI*.2;p.look_pitch=-.235;await settle()
	check(p.camera_lift<.001 and over()>2.,"the usual view is untouched (%.2f m up)"%over())
	for pitch in [.1,.35,.7,.75]:
		p.look_pitch=pitch;await settle()
		var head:=p.global_position+Vector3.UP*1.35
		var frame:=(p.camera.get_camera_transform().affine_inverse()*head)
		check(over()>=minf(FortPlayer.CAMERA_CLEARANCE,arm.get_hit_length()*.23)-.03 and over()>.4,"looking up by %.2f keeps the lens %.2f m up"%[pitch,over()])
		check(absf(rad_to_deg(atan2(frame.y,-frame.z)))<p.camera.fov*.5,"and the dwarf's head in frame")
		check(is_equal_approx(p.camera.global_rotation.x,pitch) and absf(angle_difference(p.camera.global_rotation.y,p.look_yaw))<.001,"without turning the view")
	p.look_pitch=-.235;await settle()
	check(p.camera_lift<.01,"it settles back down")

	# The walk that first showed it: down the slope above the keep.
	w.recv_teleport(1,FortGround.on(Vector3(66,0,44),.3));p.look_yaw=atan2(66.,44.);p.look_pitch=-.12;await settle()
	var lowest:=9.;var arm_lowest:=9.;var jump:=0.;var last:=p.camera_lift
	Input.action_press("move_forward")
	for i in 120:
		await physics_frame
		var at:=p.camera.global_position
		arm_lowest=minf(arm_lowest,at.y-FortGround.height(at.x,at.z));lowest=minf(lowest,over())
		jump=maxf(jump,absf(p.camera_lift-last));last=p.camera_lift
	Input.action_release("move_forward")
	check(arm_lowest<.2,"the arm alone still sinks to %.2f m on this slope"%arm_lowest)
	check(lowest>.8,"downhill the lens never drops below %.2f m"%lowest)
	check(jump<.12,"it rises smoothly (%.3f m a tick at most)"%jump)

	# The crosshair ray used for building must start at the lens it is drawn through.
	w.recv_teleport(1,FortGround.on(Vector3(20,0,24),.4));p.look_pitch=.2;await settle()
	var aim:Array=w.pieces.aim()
	check(p.camera_lift>.3 and aim.size()==4,"the lens is raised while aiming")
	var off:=(Vector3(aim[0])-lens()).cross(-p.camera.global_basis.z).length()
	check(aim[3]==null or off<.02,"the building crosshair starts at the raised lens")
	p.look_pitch=-.12;w.recv_teleport(1,FortGround.on(Vector3(57.6,0,38.3),.2));p.look_yaw=atan2(66.,44.);await settle()
	aim=w.pieces.aim();off=(Vector3(aim[0])-lens()).cross(-p.camera.global_basis.z).length()
	check(p.camera_lift>.3 and aim[1]==-1 and off<.02,"and still points through the middle of the screen (%.3f m off)"%off)

	# A beam, wall or roof between the arm's end and the raised lens keeps the lens on this side of it.
	w.recv_teleport(1,FortGround.on(Vector3(20,0,24),.4));p.look_yaw=PI*.2;p.look_pitch=.35;await settle()
	var free_lift:=p.camera_lift;var low:=p.camera.global_position
	check(free_lift>.5,"in the open it rises %.2f m"%free_lift)
	var beam:=StaticBody3D.new();var shape:=CollisionShape3D.new();shape.shape=BoxShape3D.new();(shape.shape as BoxShape3D).size=Vector3(3.,.1,.5)
	beam.add_child(shape);w.add_child(beam);beam.global_transform=Transform3D(p.camera.global_basis,low+p.camera.global_basis.y*.55+p.camera.global_basis.z*.1)
	await settle()
	check(p.camera.global_position.distance_to(low)<.05,"the beam is clear of the arm itself")
	check(p.camera_lift>.1 and p.camera_lift<.3,"under a beam it stops %.2f m up"%p.camera_lift)
	beam.queue_free();await settle();check(absf(p.camera_lift-free_lift)<.02,"and rises again once the beam is gone")

	# Sinking towards a cellar, the lift fades out instead of switching off.
	var steepest:=0.;var before:=-1.
	p.set_physics_process(false);arm.set_physics_process_internal(false)
	for i in 60:
		var ground:=FortGround.height(p.camera.global_position.x,p.camera.global_position.z)
		p.camera.global_position.y=ground+.2-i*.03
		var had:=p.camera_lift
		for n in 40:p.camera_lift=lerpf(p.camera_lift,p.wanted_lift(arm),.3)
		if before>=0.:steepest=maxf(steepest,absf(p.camera_lift-had))
		before=had
	check(p.camera_lift<.01 and steepest<.12,"going below the land it fades out (%.3f m a step at most)"%steepest)
	arm.set_physics_process_internal(true);p.set_physics_process(true);await settle()

	# Somewhere far below or above the land, the land's height means nothing.
	var kept:=p.position
	p.set_physics_process(false);p.camera_lift=0.
	for height in [-40.,300.]:
		p.global_position=FortGround.on(Vector3(20,0,24),height);await settle(3)
		p.set_physics_process(true);await physics_frame;p.set_physics_process(false)
		check(p.camera_lift<.01,"no lift %d m from the land"%height)
	p.position=kept
	print("CAMERA55_RESULT ","PASS" if failures==0 else "FAIL"," failures=",failures)
	main.queue_free();await process_frame;await process_frame
	quit(1 if failures else 0)
