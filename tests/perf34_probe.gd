extends SceneTree
# Fort 34 stress probe: a walled fort at night under N raiders. Prints where each frame goes.
# Flags after `--`: --count=500 (raiders), --seconds=8, --clients=0 (pretend peers are ignored).
func _initialize()->void:run.call_deferred()

func flag(name:String,fallback:float)->float:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--"+name+"="):return float(arg.get_slice("=",1))
	return fallback

func run()->void:
	var count:=int(flag("count",100));var seconds:=flag("seconds",8.0)
	var main:Node=load("res://scenes/main.tscn").instantiate();root.add_child(main);main.port_edit.value=24797+int(flag("port",0));main._host();main._start_match()
	var w:FortWorld=main.world;w.expedition.configure(3434);w.set_hearth_level(3);w.wave=10;w.is_night=true;w.phase_time=900;w.fort_health=1000000;w.fort_max_health=1000000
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
		w.next_enemy_id+=0
		var before:=w.enemies.size()
		var id:=w.next_enemy_id;w.next_enemy_id+=1
		var kinds:=["Raider","Raider","Raider","Raider","Raider","EmberRunner","EmberRunner","Brute","Ashwing","Sapper","Cinderlobber","FireArcher","Prowler","Shieldguard","Raider","Raider","Bombwing","Raider","Brute","Hexer"]
		var kind:String=kinds[i%kinds.size()]
		var angle:=randf()*TAU;var radius:=randf_range(52,80)
		var pos:=FortGround.on(Vector3(sin(angle)*radius,0,cos(angle)*radius),5.8 if kind=="Bombwing" else (3.8 if kind=="Ashwing" else 0.0))
		w.broadcast("recv_enemy",[id,kind,pos,100000.0,-1,""])
		spawned+=w.enemies.size()-before
	print("PERF34 spawned=",spawned," defenses=",w.defenses.size())
	await create_timer(2.0).timeout
	var off:=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--off="):off=arg.get_slice("=",1)
	if off=="hud":w.hud.visible=false;w.hud.process_mode=Node.PROCESS_MODE_DISABLED
	if off=="sound":w.sound.process_mode=Node.PROCESS_MODE_DISABLED
	if off=="towers":w.defense_timer=100000
	if off=="snapshot":w.snapshot_timer=100000
	if off=="hunt":w.horde.field.hunt_at=1000000.0
	if flag("ticks",0)>0:Engine.physics_ticks_per_second=int(flag("ticks",60))
	if off=="step":w.set_meta("no_step",true)
	if off=="plan":w.horde.field.hunt_at=1000000.0;w.horde.field.plan_at=1000000.0
	var first:Node=load("res://tests/perf34_marker.gd").new();first.process_priority=-100000;first.process_physics_priority=-100000;root.add_child(first)
	var last:Node=load("res://tests/perf34_marker.gd").new();last.process_priority=100000;last.process_physics_priority=100000;root.add_child(last)
	for window in 3 if flag("noanim",0)>0 else 2:
		if window==2:
			for e in w.enemies.values():
				var anim:=FortPlayer.find_animation(e.visual)
				if anim:anim.active=false
			w.hud.visible=false;w.hud.process_mode=Node.PROCESS_MODE_DISABLED
		w.perf={};w.profiling=true
		var start:=Time.get_ticks_msec();var frames:=0;var worst:=0.0;var process_time:=0.0;var physics_time:=0.0;var times:PackedFloat32Array=[];var spikes:Array=[]
		while Time.get_ticks_msec()-start<seconds*1000:
			var before:=Time.get_ticks_usec();var was:Dictionary=w.perf.duplicate();var steps:int=first.physics_steps;await process_frame
			var ms:=(Time.get_ticks_usec()-before)/1000.0;worst=maxf(worst,ms);times.append(ms);frames+=1
			var frame:=PackedStringArray()
			for key in w.perf:
				var spent:=(int(w.perf[key])-int(was.get(key,0)))/1000.0
				if spent>=1.0 and key!="enemies":frame.append("%s=%.1f"%[key,spent])
			# before = start of the previous frame's node phase; the markers ran during that frame.
			frame.append("| nodes=%.1f after_nodes=%.1f physics_steps=%d physics=%.1f"%[(last.stamp-first.stamp)/1000.0,(Time.get_ticks_usec()-last.stamp)/1000.0,first.physics_steps-steps,(last.physics_stamp-first.physics_stamp)/1000.0])
			spikes.append([ms," ".join(frame)])
			process_time+=Performance.get_monitor(Performance.TIME_PROCESS);physics_time+=Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)
		w.profiling=false
		times.sort()
		var parts:=PackedStringArray()
		for key in w.perf:parts.append("%s=%.2f"%[key,float(w.perf[key])/frames/1000.0])
		print("PERF34 window=",window," enemies=",w.enemies.size()," fps=%.1f"%(frames/seconds)," median_ms=%.1f"%times[times.size()/2]," p90_ms=%.1f"%times[int(times.size()*.9)]," p99_ms=%.1f"%times[int(times.size()*.99)]," worst_ms=%.1f"%worst," process_ms=%.2f"%(process_time/frames*1000)," physics_ms=%.2f"%(physics_time/frames*1000))
		print("PERF34 sections_ms ",", ".join(parts))
		spikes.sort_custom(func(a,b):return a[0]>b[0])
		print("PERF34 typical %.1fms: %s"%[spikes[spikes.size()/2][0],spikes[spikes.size()/2][1]])
		for i in mini(5,spikes.size()):print("PERF34 spike %.1fms: %s"%[spikes[i][0],spikes[i][1]])
		print("PERF34 draw_calls=",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," objects=",Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)," prims=",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)," nodes=",Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://build/perf34_%d.png"%count))
	var field:FortField=w.horde.field
	print("PERF34 field size=",field.size," ready=",field.ready," plan_ms=%.1f"%field.plan_ms," breakable=",field.owner.size()," thinks=",w.horde.thinks)
	field.image().save_png(ProjectSettings.globalize_path("res://build/perf34_field.png"))
	var acts:={}
	for e in w.enemies.values():
		var key:=str(e.get("act",-1))+("p" if e.get("physical",false) else "c");acts[key]=int(acts.get(key,0))+1
	print("PERF34 acts ",acts)
	var inside:=0
	for e in w.enemies.values():
		if Vector2(e.node.position.x,e.node.position.z).length()<ring-1.5:inside+=1
	print("PERF34 inside_walls=",inside)
	main.multiplayer.multiplayer_peer.close();main.multiplayer.multiplayer_peer=OfflineMultiplayerPeer.new();main.queue_free();await process_frame;quit(0)
