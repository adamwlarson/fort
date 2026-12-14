extends SceneTree
## Stage reproducible frames with the normal player camera, live rigs and host actions.
const B:=preload("res://scripts/fort_vault_book.gd")
var w:FortWorld
var p:FortPlayer
var v:FortVaults
var out:="res://build/perf49/views/"
func _initialize()->void:run.call_deferred()

func shot(title:String)->void:
	for j in 11:await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(out+title+".jpg",.96)
	print("CAPTURE ",title," calls=",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)," tris=",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))

func run()->void:
	if not "--fort-test" in OS.get_cmdline_user_args():quit(1);return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):out=arg.trim_prefix("--out=")+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	FortSave.test_directory=out+"save"
	FortGround.home_override=FortGround.HOME
	seed(3434)
	var main:Node=load("res://scenes/main.tscn").instantiate()
	root.add_child(main);main._solo()
	w=main.world;w.autosave_enabled=false;w.expedition.configure(3434)
	p=w.local_player();v=w.vaults
	w.phase_time=w.day_length()*.64;w.set_hearth_level(3)
	for j in 22:await process_frame
	w.set_process(false)
	var d:=v.deep
	var yaw:float=v.theatre.deep.lift.rotation.y
	p.look_yaw=yaw;p.look_pitch=-.14
	w.recv_teleport(1,FortGround.on(d.shaft-Vector3.FORWARD.rotated(Vector3.UP,yaw)*4.1,.1))
	w.clock+=2.;v.tick(.1)
	await create_timer(.41).timeout
	await shot("lift")
	v.ui.open(3)
	await create_timer(.39).timeout
	await shot("guide")
	v.ui.pick(2)
	await shot("charms")
	w.clock+=1.;v.ui.activate()
	w.clock+=1.;v.ui.activate()
	if not v.local():push_error("Lift failed");quit(1);return
	v.rng.seed=1049
	for z in 4:
		v.s.index=z*5
		if z>0:d.ride()
		v.tick(2.77);v.theatre.deep.transition=0.
		await create_timer(.43).timeout
		await shot("rail%d"%z)
		v.tick(13.);v.theatre.deep.transition=0.
		await create_timer(.36).timeout
		await shot("hall%d"%z)
		if z==0:
			d.complete();v.tick(.3);await shot("choice")
			p.position=B.at(v.s.map.lever)
			d.interact(1);p.position=B.at(v.s.map.end);v.tick(.12)
			p.position+=Vector3.BACK*5.
			v.tick(.4)
			await shot("hidden")
		if z%2==0:continue
		v.s.index+=4;d.enter("raid",false)
		v.tick(3.8)
		await create_timer(.42).timeout
		await shot("boss%d"%z)
		v.tick(1.);v.tick(1.02);await shot("cast%d"%z)
		v.tick(1.);v.tick(2.);v.tick(2.91)
		await create_timer(.36).timeout
		await shot("collapse%d"%z)
		v.hit(1,0,v.s.life*.37,v.s.center);v.tick(.31)
		while not v.s.foes.is_empty():v.hit(1,0,999.,v.s.foes[0].pos)
		v.hit(1,0,v.s.max*.5,v.s.center)
		while not v.s.foes.is_empty():v.hit(1,0,999.,v.s.foes[0].pos)
		v.tick(1.01);await shot("last%d"%z)
		v.tick(4.);v.hit(1,0,99999.,v.s.center);v.tick(1.)
		await shot("end%d"%z)
	v.tick(12.)
	main.queue_free();await process_frame
	quit()
