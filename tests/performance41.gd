extends SceneTree
# Run as an external script with the Fort 41 executable. Use an isolated
# APPDATA folder. Normal terrain, wildlife, physics, starter pieces, AI and HUD.
const SEED:=3434
const PORT:=24983
var w:FortWorld
var main:Node
var eye:Camera3D
var out:=""
var mode:="solo"
var crew:=1
var raw:FileAccess
var errors:=0
var quick:=false
var network:=false
var label:=""

func _initialize()->void:run.call_deferred()

func check(ok:bool,msg:String)->void:
	if not ok:
		printerr("CHECK FAILED ",msg)
		errors+=1

func cam(at:Vector3,aim:Vector3)->void:
	eye.position=at
	eye.look_at(aim)
	eye.current=true

func sample(view:String,seconds:float,warm:=95,motion:="")->void:
	label=view
	var previous:=Time.get_ticks_usec()
	var arrival:=0.
	for j in warm:
		await process_frame
		var stamp:=Time.get_ticks_usec()
		arrival=maxf(arrival,(stamp-previous)*.001);previous=stamp
	var rows:Array=[]
	var rid:=root.get_viewport_rid()
	var top:=0
	var times:=PackedFloat64Array()
	var peak:=0
	var low:=100000
	var over:=0
	var worst:=0.
	var hp0:=w.fort_health
	var towers0:=float(w.director.metrics.get("tower_damage",0))
	var start:=Time.get_ticks_usec()
	previous=start
	w.profiling=true
	w.perf.clear()
	while previous-start<seconds*1e6:
		var t:=(previous-start)*.000001
		if motion=="orbit":
			var a:=t*.125+.32
			cam(Vector3(51*sin(a),29,51*cos(a)),Vector3.ZERO)
		if motion=="path":
			var q:=FortGround.on(Vector3(2.5*sin(t*.9),0,-145.-t*12.),.26)
			var p:=w.local_player()
			p.position=q;p.velocity=Vector3.ZERO
			cam(q+Vector3(2,3.2,5.5),q+Vector3(0,1.2,-8.))
		await process_frame
		var now:=Time.get_ticks_usec()
		var ms:=(now-previous)*.001
		previous=now
		var count:=w.director.count() if w.is_night else 0
		peak=maxi(peak,count);low=mini(low,count)
		if ms>16.666667:over+=1
		if ms>worst:worst=ms;top=rows.size()
		times.append(ms)
		rows.append([view,rows.size(),ms,t,count,w.players.size(),w.enemies.size(),w.defenses.size(),w.perf.get("scene",0)*.001,(w.perf.get("animate",0)+w.perf.get("crowd",0))*.001,w.perf.get("host",0)*.001,w.perf.get("enemies",0)*.001,w.perf.get("upkeep",0)*.001,w.perf.get("snapshot",0)*.001,RenderingServer.viewport_get_measured_render_time_cpu(rid),RenderingServer.viewport_get_measured_render_time_gpu(rid),int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))])
		w.perf.clear()
	w.profiling=false
	var n:=rows.size()
	times.sort()
	print("BENCH ",view," frames=",n," fps=",snappedf(n*1e6/(previous-start),.1)," p95=",times[ceili(.95*n)-1]," p99=",times[ceili(.99*n)-1]," worst=",worst," slow=",over," arrival_max=",arrival," raid=",low,"..",peak," total=",w.enemies.size()," hp_lost=",hp0-w.fort_health," tower_damage=",float(w.director.metrics.get("tower_damage",0))-towers0)
	print("SLOWEST ",rows[top])
	for row in rows:raw.store_csv_line(PackedStringArray(row))
	raw.flush()
	check(not w.ended and eye.current and w.players.size()==crew,"simulation or camera "+view)
	if network:check(main.ready_peers.size()==crew-1,"connected peers "+view)
	if "--captures" in OS.get_cmdline_user_args() and ("--live" not in OS.get_cmdline_user_args() or view=="Courtyard_45_60"):
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out+view+".png")

func run()->void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):out=arg.trim_prefix("--out=").trim_suffix("/")+"/"
		if arg.begins_with("--mode="):mode=arg.trim_prefix("--mode=")
		if arg.begins_with("--crew="):crew=int(arg.trim_prefix("--crew="))
		if arg=="--quick":quick=true
	if out.is_empty():
		out=ProjectSettings.globalize_path("res://build/perf41/local/")
	DirAccess.make_dir_recursive_absolute(out)
	seed(SEED)
	main=load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main.internet.stop()
	if mode=="peer":
		await client()
		return
	network=mode=="host"
	if network:
		var peer:=ENetMultiplayerPeer.new()
		peer.set_bind_ip("127.0.0.1")
		if peer.create_server(PORT,7)!=OK:quit(1);return
		main.multiplayer.multiplayer_peer=peer
		main.multiplayer.server_relay=false
	else:main.multiplayer.multiplayer_peer=OfflineMultiplayerPeer.new()
	main.player_info={1:{"class":0,"name":"Scout","ready":true}}
	main._start_world(SEED)
	w=main.world
	w.autosave_enabled=false
	w.add_network_player(1,main.player_info[1])
	w.configure_opening_day()
	w.pieces.starter()
	w.roads.trails.next_at=10000.
	if network:
		print("LISTENING")
		FileAccess.open(out+"listening.txt",FileAccess.WRITE).store_line("ready")
		var deadline:=Time.get_ticks_msec()+64000
		while main.ready_peers.size()!=crew-1 and Time.get_ticks_msec()<deadline:await process_frame
		if main.ready_peers.size()!=crew-1:printerr("Peer count ",main.ready_peers.size());quit(1);return
	else:
		for i in range(1,crew):w.add_network_player(i+1,{"class":i,"name":"Scout"+str(i),"ready":true})
	for id in w.players:w.players[id].invulnerable=10000.
	eye=Camera3D.new();eye.far=2400.;eye.fov=65.;w.add_child(eye)
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	raw=FileAccess.open(out+"Samples.csv",FileAccess.WRITE)
	raw.store_line("view,frame,frame_ms,seconds,raiders,players,entities,defenses,scene_ms,animate_ms,host_ms,enemies_ms,upkeep_ms,snapshot_ms,render_cpu_ms,render_gpu_ms,draw_calls")
	print("DISPLAY ",root.size," ",RenderingServer.get_video_adapter_name()," mode=",mode," seed=",w.expedition.seed_value," terrain=",FortGround.home," wildlife=",w.wildlife.enabled," players=",w.players.size()," peers=",main.ready_peers.size())
	w.fort_health=1000000.;w.fort_max_health=1000000.
	if mode=="tiers":await tiers()
	elif mode=="solo":await solo()
	else:await stress()
	raw.close()
	if network:
		FileAccess.open(out+"done.txt",FileAccess.WRITE).store_line("done")
		await create_timer(.8).timeout
		main.multiplayer.multiplayer_peer.close()
		main.multiplayer.multiplayer_peer=OfflineMultiplayerPeer.new()
	main.queue_free()
	await create_timer(.65).timeout
	print("ENCOUNTER_RESULT ","PASS" if errors==0 else "FAIL")
	quit(errors)

func solo()->void:
	cam(Vector3(4,4.1,15),Vector3(0,2.7,0))
	await sample("Keep_day",7. if not quick else 1.)
	w._spawn_defense("Watchtower",FortGround.on(Vector3(6,0,-15)),0.,false)
	w._spawn_defense("Watchtower",FortGround.on(Vector3(-6,0,-15)),0.,false)
	for d in w.defenses.values():d.erase("work")
	w.local_player().position=FortGround.on(Vector3(0,0,-10.),.2)
	cam(Vector3(10,9,-4),Vector3(0,1.6,-23))
	for i in 90:await process_frame
	w.director.forecast()
	w._advance_phase()
	print("NIGHT ",w.director.heading()," seconds=",w.phase_time)
	await sample("First_night",84. if not quick else 7.,0)
	print("FIRST_NIGHT ",JSON.stringify(w.director.metrics))
	check(w.director.metrics.spawned>0,"live spawns")
	if w.is_night:w._advance_phase()
	for i in 90:await process_frame
	for tier in range(2,9):
		var t:=Time.get_ticks_usec()
		w.set_hearth_level(tier)
		var cost:=(Time.get_ticks_usec()-t)*.001
		await process_frame
		print("EXPANSION ",tier," ms=",cost," to_next_frame_ms=",(Time.get_ticks_usec()-t)*.001)
		for i in 40:await process_frame
	w.local_player().position=FortGround.on(Vector3(0,0,-145),.2)
	cam(w.local_player().position+Vector3(2,3.2,5.5),w.local_player().position+Vector3(0,1.2,-8.))
	await sample("Frontier_travel",12. if not quick else 1.,120,"path")

func tiers()->void:
	cam(Vector3(20,18,36),Vector3.ZERO)
	for j in 120:await process_frame
	var phases:=FileAccess.open(out+"Expansion_costs.csv",FileAccess.WRITE)
	phases.store_line("tier,preparation_frames,p95_ms,peak_ms,upgrade_ms,until_next_frame_ms,resources")
	for tier in range(2,9):
		var prep:=PackedFloat64Array()
		var last:=Time.get_ticks_usec()
		while w.frontier.prepared_level!=tier and prep.size()<900:
			await process_frame
			var now:=Time.get_ticks_usec()
			prep.append((now-last)*.001)
			last=now
		check(w.frontier.prepared_level==tier and w.hearth_level==tier-1,"preparation "+str(tier))
		prep.sort()
		var t:=Time.get_ticks_usec()
		w.set_hearth_level(tier)
		var ms:=(Time.get_ticks_usec()-t)*.001
		await process_frame
		var row:=[tier,prep.size(),prep[ceili(prep.size()*.95)-1] if prep else 0.,prep[-1] if prep else 0.,ms,(Time.get_ticks_usec()-t)*.001,w.resource_nodes.size()]
		print("TIER ",row)
		phases.store_csv_line(PackedStringArray(row))
		check(w.frontier.built_level==tier and w.hearth_level==tier,"activation")
		for j in 2:await process_frame
	phases.close()

func stress()->void:
	w.set_hearth_level(3)
	w.fort_health=1000000.;w.fort_max_health=1000000.
	for i in 44:
		if i%11==0:continue
		var a:=i*TAU/44.
		w._spawn_defense("MetalWall",FortGround.on(Vector3(sin(a)*24,0,cos(a)*24)),a,false)
	for i in 8:
		var a:=i*TAU/8.+.3
		w._spawn_defense("Watchtower" if i%2==0 else "StormSpire",FortGround.on(Vector3(sin(a)*18,0,cos(a)*18)),a,false)
	for d in w.defenses.values():
		d.hp=1e6;d.max_hp=1e6;d.erase("work")
	w.wave=9;w.director.forecast();w._advance_phase()
	if "--live" in OS.get_cmdline_user_args():
		# All spawns, health, pathfinding, damage and snapshot cadence come
		# from the game. Only the fort and players receive extra protection.
		cam(Vector3(25,24,46),Vector3.ZERO)
		await sample("Dusk_0_10",10.,0)
		await sample("Advance_10_25",15.,0,"orbit")
		await sample("Assault_25_45",20.,0,"orbit")
		cam(Vector3(0,6.5,15),Vector3(0,1.9,28))
		await sample("Courtyard_45_60",15.,0)
		print("DIRECTOR ",JSON.stringify(w.director.metrics))
		check(w.director.metrics.spawned>200 and w.director.metrics.tower_damage>0,"director raid")
		return
	# Keep the live simulation and network cadence, replace scheduled spawns
	# with controlled cohorts. The spawned night-ten Colossus starts at the gate.
	w.director.pulse=w.director.pulses-1;w.director.next_spawn=10000.
	var big:=900010
	if not w.enemies.has(big):printerr("No Colossus");quit(1);return
	w.enemies[big].node.position=FortGround.on(Vector3(3,0,30.))
	w.enemies[big].hp=100000.;w.enemies[big].max_hp=100000.
	cam(Vector3(14,10,35),Vector3(2,2.6,21))
	seed(SEED)
	var pool:=FortBalance.pool(10)
	var specialists:Dictionary={}
	var measures:=[80,200,350,500]
	if mode=="surge":measures=[500,700]
	for amount in measures:
		var added:=0
		var started:=Time.get_ticks_usec()
		for j in range(int(w.director.population().all),amount):
			var kind:String=pool[randi()%pool.size()]
			var category:=FortBalance.category(kind)
			if specialists.get(category,0)>=FortBalance.special_cap(kind,10,crew):kind="Raider"
			else:specialists[category]=specialists.get(category,0)+1
			var a:=randf()*TAU
			var r:=randf_range(29.,46.)
			var pos:=FortGround.on(Vector3(sin(a)*r,0,cos(a)*r),5.8 if kind=="Bombwing" else (3.8 if kind=="Ashwing" else 0.))
			var uid:=w.next_enemy_id;w.next_enemy_id+=1
			w.broadcast("recv_enemy",[uid,kind,pos,100000.,-1,""])
			added+=1
			if added%15==0:await process_frame
		print("STAGED ",amount," added=",added," ms=",(Time.get_ticks_usec()-started)*.001," cap=",w.raid_cap()," peers=",main._connected_ready().size())
		if amount!=80:cam(Vector3(16,29,48),Vector3.ZERO)
		await sample("Gate_boss" if amount==80 else "Siege_"+str(amount),1. if quick else 9.,60 if not quick else 20,"" if amount==80 else "orbit")
		check(w.director.count()>=int(amount*.8),"cohort under target")
		if network:check(main._connected_ready().size()==crew-1,"transport active")
		if amount==500 and not quick:
			cam(Vector3(1,5.3,17.5),Vector3(0,2,29))
			await sample("Gate_close",6.,60)
	print("END ",JSON.stringify(w.director.metrics))

func client()->void:
	main.address_edit.text="127.0.0.1";main.port_edit.value=PORT;main._join()
	var deadline:=Time.get_ticks_msec()+180000
	var active:=false
	var peak:=0
	while Time.get_ticks_msec()<deadline:
		await process_frame
		if FileAccess.file_exists(out+"done.txt"):break
		if is_instance_valid(main.world):
			active=true
			peak=maxi(peak,main.world.enemies.size())
		elif active:break
	print("PEER_FINAL peak=",peak)
	check(active and peak>=(200 if "--live" in OS.get_cmdline_user_args() else 450) and FileAccess.file_exists(out+"done.txt"),"missing battle state")
	main.multiplayer.multiplayer_peer.close()
	main.multiplayer.multiplayer_peer=OfflineMultiplayerPeer.new()
	main.queue_free()
	await create_timer(.4).timeout
	quit(errors)
