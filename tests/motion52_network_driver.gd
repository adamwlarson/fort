extends SceneTree
## One guest sends a known trajectory. Both the host and every other guest
## measure actual displayed motion at render time, independent of game state.
var failures:=0
var main:Node
var w:FortWorld
var server:=false
var expected:=3
var role:=""
func _initialize()->void:run.call_deferred()
func check(ok:bool,msg:String)->void:
	print("PASS " if ok else "FAILED ",msg)
	if not ok:failures+=1
func until(test:Callable,seconds:=24.)->bool:
	var end:=Time.get_ticks_msec()+roundi(seconds*1000.)
	while Time.get_ticks_msec()<end:
		if test.call():return true
		await process_frame
	return false
func run()->void:
	if "--fort-test" not in OS.get_cmdline_user_args():quit(1);return
	main=load("res://scenes/main.tscn").instantiate();root.add_child(main)
	main.port_edit.value=24805
	server="--server" in OS.get_cmdline_user_args()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--role="):role=arg.trim_prefix("--role=")
		if arg.begins_with("--expected-players="):expected=arg.trim_prefix("--expected-players=").to_int()
		if arg.begins_with("--join-ip="):main.address_edit.text=arg.trim_prefix("--join-ip=")
	main.name_edit.text=role
	if server:
		main._host()
		check(await until(func():return main.player_info.size()==expected and main._crew_ready()),"crew ready")
	else:
		main._join()
		check(await until(func():return main.lobby_active),"lobby")
	main.lobby_action.pressed.emit()
	check(await until(func():return is_instance_valid(main.world)),"world loaded")
	if not main.world:quit(1);return
	w=main.world;w.local_player().set_physics_process(false)
	check(main.last_entry_steps.has("Assembling the crew") and w.can_process(),"finished staged entry")
	if not server:check(main.last_entry_steps.has("Syncing with the host"),"waited for host state")
	print("METRIC ",role," join_ms=",main.last_entry_ms)
	check(await until(func():return main.crew_ping()>0 and "ms" in w.hud.fps_counter.text,9.),"live ping and FPS")
	print("METRIC ",role," ",w.hud.fps_counter.text)
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		var folder:=ProjectSettings.globalize_path("res://build/net52/")
		DirAccess.make_dir_recursive_absolute(folder)
		root.get_texture().get_image().save_jpg(folder+role+".jpg",.95)
	var runner:FortPlayer
	for p in w.players.values():
		if p.display_name=="client1":runner=p
	if runner==null:quit(2);return
	var origin:=Vector3(-7.,.65,11.)
	if server:
		check(await until(func():return main.ready_peers.size()==expected-1),"every participant loaded")
		await create_timer(1.8).timeout
		w.broadcast("recv_teleport",[runner.peer_id,origin])
	check(await until(func():return runner.position.distance_to(origin)<.1),"received actual teleport")
	var start:=Time.get_ticks_msec()
	var moved:=0
	var samples:=0
	var shifted:=0
	var prev:=origin.x
	var peak:=0.
	var next:=0
	while Time.get_ticks_msec()-start<3300:
		var t:=Time.get_ticks_msec()-start
		if role=="client1" and t>=next:
			next+=33
			runner.position=origin+Vector3.RIGHT*clampf((t-250)*.004,0.,11.2)
			w.send_movement(runner.position,PI*.5,Vector3.RIGHT*4. if t>=250 and t<3050 else Vector3.ZERO)
		elif role!="client1":
			var drawn:=runner.presentation.global_position.x
			if t>650 and t<3000:
				samples+=1
				if drawn-prev>.001:moved+=1
				if runner.position.x-drawn>.08:shifted+=1
				peak=maxf(peak,absf(drawn-prev))
			prev=drawn
		await process_frame
	if role!="client1":
		print("METRIC ",role," visible_frames=",moved,"/",samples," buffered_frames=",shifted," peak_step=",peak)
		check(samples>30 and moved>samples*.82 and shifted>samples*.65 and peak<.85,"smooth remote playback between packets")
	else:check(runner.motion.frames.is_empty() and runner.presentation.position.is_zero_approx(),"local controls bypass buffer")
	var end:=Vector3(1.,.7,10.)
	if server:
		await create_timer(.45).timeout
		w.broadcast("recv_teleport",[runner.peer_id,end])
		w.accept_movement(runner.peer_id,end+Vector3.RIGHT,PI,Vector3.ZERO,Time.get_ticks_msec(),runner.warp-1)
	check(await until(func():return runner.position.distance_to(end)<.01),"teleport after motion")
	var generation:=runner.warp
	await create_timer(.36).timeout
	check(runner.presentation.global_position.distance_to(end)<.01,"stale movement cannot undo warp")
	if role=="client1":
		await create_timer(.2).timeout
		runner.position=end+Vector3.RIGHT*7.
		w.send_movement(runner.position,PI,Vector3.ZERO)
	check(await until(func():return runner.warp>generation and runner.position.distance_to(end)<.01,3.),"over-limit movement resynchronizes after a stall")
	if role=="client1":
		await create_timer(.25).timeout
		runner.position=end+Vector3.RIGHT
		# Keep the connection open and send normal standing updates. Closing
		# immediately after a lone unreliable RPC can discard that RPC.
		for i in 18:
			w.send_movement(runner.position,PI,Vector3.ZERO)
			await create_timer(.033).timeout
	check(await until(func():return is_instance_valid(runner) and runner.position.distance_to(end+Vector3.RIGHT)<.01,3.),"valid movement resumes after correction")
	print("NETWORK_RESULT ","SERVER" if server else "CLIENT"," ","PASS" if failures==0 else "FAIL")
	if server:await create_timer(1.45).timeout
	main.multiplayer.multiplayer_peer.close();main.multiplayer.multiplayer_peer=OfflineMultiplayerPeer.new()
	main.queue_free();await process_frame;quit(failures)
