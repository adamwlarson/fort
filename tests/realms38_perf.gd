extends SceneTree
## Fixed seed upgrade latency and steady frame times. Run a visible Compatibility
## renderer without V-sync, frame cap or --fixed-fps. Supply -- --fort-test.
var w:FortWorld
var camera:Camera3D
func _initialize()->void:run.call_deferred()

func sample(label:String,pos:Vector3,subject:Vector3)->void:
	camera.position=pos
	camera.look_at(subject)
	var p:=w.local_player()
	p.position=FortGround.on(Vector3(pos.x,0,pos.z),.35)
	p.velocity=Vector3.ZERO
	# Allow the mounted terrain and camera to settle before measuring.
	for i in 96:await process_frame
	var frames:=PackedFloat32Array()
	var start:=Time.get_ticks_usec()
	while Time.get_ticks_usec()-start<3000000:
		var before:=Time.get_ticks_usec()
		await process_frame
		frames.append((Time.get_ticks_usec()-before)*.001)
	frames.sort()
	print("VIEW,",label,",",frames.size(),",",snappedf(frames[frames.size()/2],.001),",",snappedf(frames[int(frames.size()*.95)],.001),",",int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),",",int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),",",snappedf(Performance.get_monitor(Performance.MEMORY_STATIC)/1048576.,.1),",",snappedf(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.,.1),",",int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),",",w.find_children("GrassPatch","MultiMeshInstance3D",true,false).size())
	if "--captures" in OS.get_cmdline_user_args():
		var path:=ProjectSettings.globalize_path("res://build/perf38/")
		DirAccess.make_dir_recursive_absolute(path)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(path+label+".png")

func run()->void:
	seed(3434)
	var main:Node=load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main._solo()
	w=main.world
	w.autosave_enabled=false
	w.expedition.configure(3434)
	w.encounters.unlock(1)
	w.local_player().set_physics_process(false)
	camera=Camera3D.new()
	w.add_child(camera)
	camera.far=2400
	camera.position=Vector3(0,46,74)
	camera.look_at(Vector3.ZERO)
	camera.current=true
	w.phase_time=850.
	w.local_player().invulnerable=10000.
	for i in 30:await process_frame
	for t in range(2,9):
		var before:=Time.get_ticks_usec()
		w.set_hearth_level(t)
		var duration:=Time.get_ticks_usec()-before
		for j in 4:await process_frame
		print("UPGRADE,",t,",",snappedf(duration*.001,.01),",",int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),",",snappedf(Performance.get_monitor(Performance.MEMORY_STATIC)/1048576.,.1),",",w.find_children("GrassPatch","MultiMeshInstance3D",true,false).size())
		if t==3:await sample("tier3",Vector3(0,46,74),Vector3.ZERO)
	await sample("tier8",Vector3(0,46,74),Vector3.ZERO)
	await sample("ridge",FortGround.on(Vector3(-17,0,-178),5.),FortGround.on(Vector3(-35,0,-207),10.))
	await sample("outer",FortGround.on(Vector3(0,0,-570),4.),FortGround.on(Vector3(0,0,-610),7.))
	main.queue_free()
	await create_timer(.63).timeout
	quit()
