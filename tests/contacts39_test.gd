extends SceneTree
## Drive the local dwarf through an isolated course with the actual physics tick.
const P:=preload("res://scripts/fort_pieces.gd")
const DT:=1./60.
var anchor:=P.place(P.key(P.EZ,0,0,4))
var w:FortWorld
var p:FortPlayer
var failures:=0
var slowest:=INF
var biggest_lift:=0.

func _initialize()->void:run.call_deferred()

func check(ok:bool,description:String)->void:
	print(("PASS " if ok else "FAIL ")+description)
	if not ok:failures+=1

func box(at:Vector3,size:Vector3)->void:
	var shape:=BoxShape3D.new()
	shape.size=size
	Visuals.add_static_collision(w,shape,at+anchor)

func ticks(frames:int)->void:
	for i in frames:
		await physics_frame
		w.pieces.tick(DT)
		var eye:=p.camera_pivot.global_position.y
		p._physics_process(DT)
		biggest_lift=maxf(biggest_lift,p.camera_pivot.global_position.y-eye)
		if absf(p.position.z-anchor.z)<2.:slowest=minf(slowest,absf(p.velocity.z))

func start(at:Vector3,mode:=0,yaw:=0.)->void:
	p.position=anchor+at+Vector3.UP*.05
	p.velocity=Vector3.ZERO
	p.look_yaw=yaw
	p.visual_root.rotation.y=PI+yaw
	p.set_travel_mode(mode)
	p.action_time=0.
	await ticks(7)
	slowest=INF
	biggest_lift=0.

func stride(count:int,slow:=false)->void:
	if slow:p.action_time=3.
	else:Input.action_press("sprint")
	Input.action_press("move_forward")
	await ticks(count)
	Input.action_release("move_forward")
	Input.action_release("sprint")

func run()->void:
	var main:Node=load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main._solo()
	w=main.world
	w.autosave_enabled=false
	p=w.local_player()
	w.set_process(false)
	p.set_physics_process(false)
	# Flat floor above the level. Each lane has a separate obstacle.
	box(Vector3.DOWN*.5,Vector3(42,1,48))
	for i in 5:
		var height:float=[.17,.22,.26,.3,.4][i]
		var x:float=-18.+i*3.
		box(Vector3(x,height*.5,0),Vector3(2.5,height,3))
		await start(Vector3(x,0,2.3))
		await stride(55,true)
		if height<=.3:
			check(p.position.z<anchor.z and absf(p.position.y-anchor.y-height)<.04 and p.is_on_floor(),"a slow walk clears the %.2fm tread"%height)
			check(biggest_lift<.08,"the camera eases up the riser")
		else:check(p.position.z>anchor.z+1.5,"a tall block is not a step")
	box(Vector3(5,2,0),Vector3(3,4,.25))
	box(Vector3(10,2.5,0),Vector3(3,1,.25))
	box(Vector3(15,.125,0),Vector3(3,.25,3))
	box(Vector3(15,2,0),Vector3(3,.75,4))
	await start(Vector3(15,0,2.6))
	await stride(45,true)
	check(p.position.z>anchor.z+1.5,"a low ceiling prevents a step into occupied headroom")
	await start(Vector3(5,0,6),1)
	await stride(55)
	var stop:=p.position.z-anchor.z-.125
	check(stop>1.1 and stop<1.28 and not FortRecovery.occupied(w,p,p.position,true),"a galloping horse stops at its nose, not its rider")
	await start(Vector3(10,0,6),1)
	await stride(55)
	check(p.position.z>anchor.z+.5,"a mounted dwarf cannot pass through a low beam")
	p.set_travel_mode(0)
	await stride(40)
	check(p.position.z<anchor.z-1.,"dismounting restores the smaller walking capsule")
	w.workshop_level=2
	await start(Vector3(10,0,0))
	w.server_action(1,"travel",{"mode":1})
	check(p.travel_mode==0,"host refuses to saddle inside a ceiling")
	w.clock+=1.
	await start(Vector3(5,0,.65))
	w.server_action(1,"travel",{"mode":1})
	check(p.travel_mode==0,"host refuses to saddle through a nearby wall")
	w.clock+=1.
	await start(Vector3(0,0,10))
	w.server_action(1,"travel",{"mode":1})
	check(p.travel_mode==1,"saddling on open ground still works")
	var key:=P.key(P.EZ,0,0,4)
	w.pieces.recv_piece(key,"WoodDoor",0,320.)
	var door:Dictionary=w.pieces.pieces[key]
	await stride(62)
	check(p.position.z<anchor.z-1. and slowest>10.,"a rider can gallop through an opening door without braking")
	check(door.swing>0,"the door swings away from the south approach")
	await start(Vector3(0,0,-10),1,PI)
	await ticks(24)
	check(door.shut,"the door closes again")
	slowest=INF
	await stride(62)
	check(p.position.z>anchor.z+1. and slowest>10. and door.swing<0,"galloping from the other side reverses the swing")
	# A real five-metre flight uses a sloped collider. Walking onto it
	# must neither trigger repeated threshold lifts nor prevent mounting.
	var stairs:=w.pieces.make("WoodStairs",P.key(P.FILL,-3,0,4),0,true)
	stairs.position=anchor+Vector3(-12,0,13)
	w.add_child(stairs)
	box(Vector3(-12,4.8,5),Vector3(4,.4,4))
	for mode in 2:
		await start(Vector3(-12,0,17),mode)
		Input.action_press("move_forward")
		Input.action_press("sprint")
		var open_saddle:=false
		for i in 150:
			await ticks(1)
			if mode==0 and absf(p.position.z-anchor.z-11.)<.25:
				open_saddle=not FortRecovery.horse_blocked(p,p.position,p.visual_root.rotation.y)
			if p.position.z<anchor.z+6.:break
		Input.action_release("sprint")
		Input.action_release("move_forward")
		check(p.position.z<anchor.z+6. and absf(p.position.y-anchor.y-5.)<.05 and p.is_on_floor(),("mounted dwarf" if mode==1 else "walker")+" can climb a full timber staircase")
		if mode==0:check(open_saddle,"the inclined walking surface does not block a saddle")
	var outcrop:=Node3D.new()
	outcrop.position=anchor+Vector3(10,0,13)
	w.add_child(outcrop)
	FortSolids.outcrop(outcrop,"frost")
	await physics_frame
	await physics_frame
	var space:=w.get_world_3d().direct_space_state
	var high:=outcrop.position+Vector3.UP*5.
	var corner:=outcrop.position+Vector3(1.86,0,1.86)
	check(not space.intersect_ray(PhysicsRayQueryParameters3D.create(high+Vector3.RIGHT*4,high,1)).is_empty(),"the ice pillar stays solid above the original box")
	check(space.intersect_ray(PhysicsRayQueryParameters3D.create(corner+Vector3.UP*4,corner+Vector3.UP*.1,1)).is_empty(),"empty corners around the ice no longer block a path")
	var sizes:={}
	for key_id in w.resource_nodes:
		var r:Dictionary=w.resource_nodes[key_id]
		if r.kind!="wood":continue
		var model:Node3D=r.node.get_child(0)
		var stem:CylinderShape3D=r.node.get_node("TreeTrunk").get_child(0).shape
		sizes[roundi(100.*stem.radius/model.scale.x)]=true
		if stem.height<2.7:sizes["short"]=true
	check(sizes.size()==3 and not sizes.has("short"),"three tree species have distinct trunk profiles that stop jumps")
	var tent:Node3D
	for asset in w.get_tree().get_nodes_in_group("starter_dressing"):
		if asset.get_meta("solid_asset","")=="kiln_tent":tent=asset
	check(tent!=null and tent.find_children("*","StaticBody3D",true,false).size()==1,"starter tent has only its fitted pitched hull")
	main.queue_free()
	for i in 6:await process_frame
	print("CONTACTS39_RESULT ","PASS" if failures==0 else "FAIL"," failures=",failures)
	quit(1 if failures else 0)
