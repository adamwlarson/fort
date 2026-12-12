extends SceneTree
# Fort 36 frame times in a walled fort with four heroes and a fixed elevated camera.
# Flags after `--`: --count=500 (raiders), --seconds=5.
func _initialize()->void:run.call_deferred()

func flag(name:String,fallback:float)->float:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--"+name+"="):return float(arg.get_slice("=",1))
	return fallback

func run()->void:
	var count:=int(flag("count",500));var seconds:=flag("seconds",5.0)
	var main:Node=load("res://scenes/main.tscn").instantiate();root.add_child(main);main.port_edit.value=24797+int(flag("port",0));main.internet_toggle.button_pressed=false;main._host();main._start_match()
	var w:FortWorld=main.world;w.autosave_enabled=false;w.expedition.configure(3434);w.encounters.unlock(1);w.set_hearth_level(3);w.wave=10;w.is_night=true;w.phase_time=900;w.director.start();w.director.next_spawn=10000;w.director.pulses=0;w.fort_health=1000000;w.fort_max_health=1000000
	for i in 3:w.recv_player(50+i,{"name":"Stress Dwarf","class":i+1})
	var spots:=[Vector3(0,0,14),Vector3(12,0,-6),Vector3(-13,0,-4),Vector3(3,0,-15)]
	var index:=0
	for p in w.players.values():
		p.invulnerable=100000;p.position=FortGround.on(spots[index%4],.2);index+=1
	# A ring of iron wall with four gaps, and towers behind it.
	var ring:=24.0;var segments:=44
	for i in segments:
		if i%11==0:continue
		var angle:=i*TAU/segments
		w._spawn_defense("MetalWall",FortGround.on(Vector3(sin(angle)*ring,0,cos(angle)*ring)),angle,false)
	for i in 8:
		var angle:=i*TAU/8+.3
		w._spawn_defense("Watchtower" if i%2==0 else "StormSpire",FortGround.on(Vector3(sin(angle)*18,0,cos(angle)*18)),angle,false)
	for d in w.defenses.values():d.hp=1000000.0;d.max_hp=1000000.0;d.erase("work")
	seed(3434)
	var camera:=Camera3D.new();w.add_child(camera);camera.position=Vector3(0,46,74);camera.look_at(Vector3.ZERO);camera.current=true
	await create_timer(1.0).timeout
	var spawned:=0
	for i in count:
		var before:=w.enemies.size()
		var id:=w.next_enemy_id;w.next_enemy_id+=1
		var kinds:=["Raider","Raider","Raider","Raider","Raider","EmberRunner","EmberRunner","Brute","Ashwing","Sapper","Cinderlobber","FireArcher","Prowler","Shieldguard","Raider","Raider","Bombwing","Raider","Brute","Hexer"]
		var kind:String=kinds[i%kinds.size()]
		var angle:=randf()*TAU;var radius:=randf_range(52,80)
		var pos:=FortGround.on(Vector3(sin(angle)*radius,0,cos(angle)*radius),5.8 if kind=="Bombwing" else (3.8 if kind=="Ashwing" else 0.0))
		w.broadcast("recv_enemy",[id,kind,pos,100000.0,-1,""])
		spawned+=w.enemies.size()-before
	print("PERF36 spawned=",spawned," defenses=",w.defenses.size())
	await create_timer(2.0).timeout
	var frames:PackedFloat32Array=[]
	var start:=Time.get_ticks_msec()
	while Time.get_ticks_msec()-start<seconds*1000:
		var before:=Time.get_ticks_usec()
		await process_frame
		frames.append((Time.get_ticks_usec()-before)*.001)
	frames.sort()
	print("RESULT ",count," frames ",frames.size()," median ",frames[frames.size()/2]," p95 ",frames[int(frames.size()*.95)]," calls ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," objects ",Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))
	main.multiplayer.multiplayer_peer.close()
	main.multiplayer.multiplayer_peer=OfflineMultiplayerPeer.new()
	main.queue_free()
	await create_timer(.55).timeout
	quit()
