extends SceneTree
var failures:=0
var main:Node
func _initialize()->void:run.call_deferred()
func check(ok:bool,msg:String)->void:
	if not ok:failures+=1
	print("PASS " if ok else "FAILED ",msg)
func frame(key:Key)->void:
	var e:=InputEventKey.new()
	e.physical_keycode=key;e.keycode=key;e.pressed=true
	root.push_input(e,true);e=e.duplicate();e.pressed=false;root.push_input(e,true)
	await process_frame
func shot(id:String)->void:
	if DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	var dir:=ProjectSettings.globalize_path("res://build/net52/")
	DirAccess.make_dir_recursive_absolute(dir)
	root.get_texture().get_image().save_jpg(dir+id+".jpg",.94)
func run()->void:
	if "--fort-test" not in OS.get_cmdline_user_args():quit(1);return
	main=load("res://scenes/main.tscn").instantiate();root.add_child(main)
	main.port_edit.value=24806
	main._host();main.lobby_action.pressed.emit()
	await process_frame
	check(is_instance_valid(main.entry) and not is_instance_valid(main.world) and not main.staging.can_process(),"partial world cannot accept input")
	await frame(KEY_ESCAPE)
	await process_frame;await process_frame
	check(not main.staging and not main.entry and not main.world and main.menu.visible,"cancel clears the incomplete world")
	main._host();main.lobby_action.pressed.emit()
	# Model a late registration while the host is still building terrain.
	# No client_world_ready has arrived for this reserved slot.
	main.player_info[903]={"name":"Still loading","class":1,"ready":false}
	var previous:=Time.get_ticks_msec()
	while is_instance_valid(main.entry):
		await process_frame
		if not main.entry:break
		var now:=Time.get_ticks_msec()
		print("METRIC stage ",main.entry.status.text,"   dt ",now-previous)
		previous=now
		if main.entry.status.text=="Waking the villages":await shot("loading")
	check(main.last_entry_steps.has("Assembling the crew") and main.last_entry_steps[-1]=="Entering the fort","loading and entry milestones")
	check(main.world.can_process() and main.world.local_player().camera.current,"spawned with the player camera")
	check(main.player_info.has(903) and not main.world.players.has(903),"loading guest reserves a slot without spawning a vulnerable dwarf")
	check(main.world.phase_time<=FortWorld.DAY_LENGTH,"co-op opening time includes reserved slots")
	main._on_peer_disconnected(903)
	check(not main.world.saved_characters.has(1),"cancelling a join leaves no new dwarf in the save")
	await create_timer(.85).timeout
	await shot("stats")
	check(main.world.hud.fps_counter.visible and "Crew max" in main.world.hud.fps_counter.text,"co-op stats shown")
	await frame(KEY_F3)
	check(not main.world.hud.fps_counter.visible,"F3 hides stats")
	await frame(KEY_F3)
	await create_timer(.35).timeout
	check(main.world.hud.fps_counter.visible,"F3 restores stats")
	main._leave_game()
	await process_frame;await process_frame
	main._solo()
	await create_timer(.35).timeout
	check(main.world.hud.fps_counter.visible and not "ms" in main.world.hud.fps_counter.text,"solo shows local FPS only")
	print("ENTRY52_RESULT ","PASS" if failures==0 else "FAIL")
	main.queue_free()
	for i in 6:await process_frame
	quit(failures)
