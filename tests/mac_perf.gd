extends SceneTree
## Frame rates by graphics preset, for judging a real computer. Run in a window:
##   godot --path . --resolution 1920x1080 --script res://tests/mac_perf.gd -- --fort-test [--presets=default,Low,High] [--shots=<name>]
## "default" is what a new player on this computer gets. It also runs on builds from before the
## graphics settings, where only "default" means anything.
var w:FortWorld
var kit:Variant=load("res://scripts/fort_graphics.gd") if ResourceLoader.exists("res://scripts/fort_graphics.gd") else null
func _initialize()->void:run.call_deferred()
func option(key:String,fallback:String)->String:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--%s="%key):return arg.get_slice("=",1)
	return fallback

func sample(label:String,seconds:=3.)->void:
	var times:=PackedFloat64Array()
	var start:=Time.get_ticks_usec();var last:=start
	while Time.get_ticks_usec()-start<seconds*1e6:
		await process_frame
		var now:=Time.get_ticks_usec();times.append((now-last)*.001);last=now
	var triangles:=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	var calls:=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	times.sort()
	print("BENCH %-18s fps=%6.1f median=%6.2f p95=%6.2f triangles=%5.2fM calls=%5d scale=%.3f"%[label,times.size()*1e6/(last-start),times[times.size()/2],times[int(times.size()*.95)],triangles/1e6,calls,root.scaling_3d_scale])

func run()->void:
	if not "--fort-test" in OS.get_cmdline_user_args() or DisplayServer.get_name()=="headless":quit(1);return
	FortSave.test_directory="res://build/mac_perf/save";FortGround.home_override=FortGround.HOME;seed(3434)
	var main:Node=load("res://scenes/main.tscn").instantiate();root.add_child(main);main._solo()
	while main.world==null or main.world.local_player()==null:await process_frame
	w=main.world;w.autosave_enabled=false;w.expedition.configure(3434);w.set_hearth_level(3);w.phase_time=200 # The same world and hour every run.
	var p:=w.local_player();p.invulnerable=1e6;p.look_pitch=-.17
	await create_timer(1.).timeout
	Engine.max_fps=0;DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	print("DEVICE ",RenderingServer.get_video_adapter_name(),"  window ",root.size,"  screen ",DisplayServer.screen_get_size(),"  starts on ",kit.preset if kit and "preset" in kit else "?")
	for title in option("presets","default").split(","):
		if title!="default":kit.call("choose",title);kit.call("apply",root,w)
		for spot in [["keep",Vector3(0,.8,6),0.],["meadow",FortGround.on(Vector3(34,0,30),.5),PI*.25]]:
			w.recv_teleport(1,spot[1]);p.look_yaw=spot[2]
			await create_timer(1.5).timeout
			await sample("%s/%s"%[title,spot[0]])
			var shots:=option("shots","")
			if shots!="":
				await RenderingServer.frame_post_draw
				DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/mac_perf"))
				root.get_texture().get_image().save_png("res://build/mac_perf/%s_%s_%s.png"%[shots,title,spot[0]])
	main.queue_free();await process_frame;await process_frame
	quit()
