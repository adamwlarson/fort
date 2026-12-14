extends SceneTree
## Stage reproducible frames with the normal player camera, live rigs and host actions.
const B:=preload("res://scripts/fort_vault_book.gd")
var w:FortWorld
var p:FortPlayer
var v:FortVaults
var out:="res://build/perf48/views/"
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
	for i in 3:
		var dir:=Vector3.FORWARD.rotated(Vector3.UP,v.theatre.entrances[i].rotation.y)
		p.look_yaw=v.theatre.entrances[i].rotation.y;p.look_pitch=-.06
		w.recv_teleport(1,FortGround.on(v.portals[i]-dir*4.1,.1))
		w.clock+=2.;v.tick(.1)
		await create_timer(.41).timeout
		await shot("gate%d"%i)
		v.ui.open(i)
		await create_timer(.38).timeout
		await shot("book%d"%i)
		w.clock+=1.;v.ui.activate()
		if i==0:await shot("ready")
		w.clock+=1.;v.ui.activate()
		if not v.local():push_error("Gate failed");quit(1);return
		v.s.path=[i,(i+1)%3];v.trial();v.tick(2.42)
		await create_timer(.61).timeout
		await shot("trial%d"%i)
		v.finish_trial();v.trial();v.finish_trial()
		if i==1:await shot("blessing")
		v.s.gifts[1]=i;v.summon()
		p.look_pitch=-.145
		v.tick(1.92)
		await create_timer(.41).timeout
		await shot("boss%d"%i)
		v.telegraph([1]);v.tick(.99)
		await shot("cast%d"%i)
		v.impact([1]);v.tick(.18)
		if i==0:await shot("impact")
		v.telegraph([1]);v.tick(1.22)
		await shot("ring%d"%i)
		v.hit(1,0,v.s.life*.37,v.s.center);v.tick(.31)
		await create_timer(.6).timeout
		if i==2:await shot("shield")
		while not v.s.foes.is_empty():v.hit(1,0,999.,v.s.foes[0].pos)
		v.hit(1,0,v.s.max*.5,v.s.center)
		while not v.s.foes.is_empty():v.hit(1,0,999.,v.s.foes[0].pos)
		v.tick(1.3)
		await create_timer(.67).timeout
		await shot("finale%d"%i)
		p.position=B.at(v.s.haven)
		v.tick(3.6)
		v.finish(true);v.tick(3.)
		if i==1:await shot("victory")
		v.tick(8.)
	print("VAULT48 REVIEW PASS")
	main.queue_free();await process_frame;quit()
