extends SceneTree
## Render live host frames. Offline sockets, maximum party roster, uncapped FPS.
var w:FortWorld
var p:FortPlayer
func _initialize()->void:run.call_deferred()
func sample(label:String)->void:
	await create_timer(1.25).timeout
	var times:=PackedFloat64Array()
	var start:=Time.get_ticks_usec()
	var last:=start
	var peak:=0
	while last-start<4500000:
		await process_frame
		var t:=Time.get_ticks_usec()
		times.append((t-last)/1000.);last=t
		peak=maxi(peak,w.enemies.size())
	times.sort()
	print("BENCH ",label," foes=",peak," frames=",times.size()," mean_fps=%.1f p50_ms=%.2f p95_ms=%.2f p99_ms=%.2f"%[times.size()*1000000./(last-start),times[times.size()/2],times[int(times.size()*.95)],times[int(times.size()*.99)]])
func run()->void:
	if not "--fort-test" in OS.get_cmdline_user_args():quit(1);return
	FortSave.test_directory=OS.get_user_data_dir()+"/fort51-bench-"+str(OS.get_process_id())
	FortGround.home_override=FortGround.HOME;seed(3434)
	var main:Node=load("res://scenes/main.tscn").instantiate()
	root.add_child(main);main._solo()
	w=main.world;p=w.local_player();w.autosave_enabled=false
	w.expedition.configure(3434);w.set_hearth_level(2)
	for j in range(1,8):w.add_network_player(j+1,{"class":j,"name":"Guest "+str(j),"ready":true})
	await create_timer(1.5).timeout
	Engine.max_fps=0;DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	print("DEVICE ",RenderingServer.get_video_adapter_name(),"  DISPLAY ",root.size)
	p.look_pitch=-.24
	var l=w.encounters.legion
	var base:Vector3=l.keep().node.position
	for id in w.players:
		w.recv_teleport(id,base+Vector3((id%3-1)*1.08,0,10+id*.3))
		w.players[id].invulnerable=60.
	await sample("patrol")
	for id in w.encounters.members(202):w.recv_enemy_dead(id)
	l.rank=2;w.encounters.next_check=0;w.encounters.tick()
	var boss:Dictionary=w.enemies[l.MARSHAL]
	boss.hp=boss.max_hp*.49
	for id in w.players:w.recv_teleport(id,base+Vector3((id%3-1)*1.1,0,2+id*.28),false)
	await sample("marshal")
	for id in w.encounters.members(202):w.recv_enemy_dead(id)
	for id in w.players:w.recv_teleport(id,Vector3((id%3-1)*2.,.5,4+id*.63),false)
	w.wave=11;w.director.lane_base=2
	w._advance_phase()
	w.director.elapsed=w.director.pulse_start(1)
	w.director.pulse=0
	await sample("siege")
	print("LEGION ranks ",w.enemies.values().filter(func(e):return e.has("legion")).size())
	main.queue_free();await process_frame;quit()
