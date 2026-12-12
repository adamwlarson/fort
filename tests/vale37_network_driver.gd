extends SceneTree
## Headless, two or more peers. Verify that a fresh client gets the same warning
## from a full sync as from a normal attack and that interruptions clear it.
var failures:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->void:
	print(("PASS " if ok else "FAILED ")+label)
	if not ok:failures+=1
func until(test:Callable,seconds:=28.0)->bool:
	var deadline:=Time.get_ticks_msec()+int(seconds*1000)
	while not test.call() and Time.get_ticks_msec()<deadline:await create_timer(.04).timeout
	return test.call()
func run()->void:
	var main:Node=load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main.port_edit.value=24837
	main.internet_toggle.button_pressed=false
	var server:bool="--server" in OS.get_cmdline_user_args()
	var crew:=2
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--expected-players="):crew=int(arg.get_slice("=",1))
	if server:
		main._host()
		main._start_match()
		main.world.set_process(false)
	else:main._join()
	check(await until(func():return is_instance_valid(main.world)),"connected to the Vale")
	if not is_instance_valid(main.world):quit(1);return
	var w:FortWorld=main.world
	w.set_process(false)
	w.local_player().set_physics_process(false)
	if server:
		check(await until(func():return main.ready_peers.size()==crew-1),"all peers ready")
		for id in w.enemies.keys():w.broadcast("recv_enemy_dead",[int(id)])
		var yard:=Vector3(32,0,0)
		for id in w.resource_nodes:
			var r:Dictionary=w.resource_nodes[id]
			if r.node.position.distance_to(yard)<14:w.recv_resource(id,0,false)
		for id in w.players:
			w.players[id].set_physics_process(false)
			w.broadcast("recv_teleport",[int(id),FortGround.on(yard,.05)])
		for i in 4:await physics_frame
		# Only the full sync announces the pre-existing caster to joiners.
		w.recv_enemy(37051,"Briarhart",FortGround.on(yard-Vector3(0,0,7)),200.)
		w.enemies[37051].vale_cast="windup"
		w.enemies[37051].vale_at=w.clock+1.
		w.enemies[37051].vale_finish=yard
		w.enemies[37051].vale_heading=Vector3.BACK
		w.enemies[37051].attack=1.86
		var state:=w.full_state()
		FortRaidcraft.Vale.sync_warnings(w,state.vale_warnings)
		w.broadcast("recv_full",[state])
		w.broadcast("recv_enemy",[37052,"Gloamwing",FortGround.on(yard+Vector3(2,0,-7)),200.])
		w.broadcast("recv_enemy",[37053,"Raider",FortGround.on(yard+Vector3(3,0,-7)),200.])
		FortRaidcraft.Vale.simulate(w,37052,w.enemies[37052],.016)
		main.broadcast_snapshot(w.snapshot(false),w.enemy_packets())
	check(await until(func():return w.enemies.get(37051,{}).get("vale_alert","")=="vale_charge" and w.enemies.get(37052,{}).get("vale_alert","")=="vale_song"),"full sync and regular reliable warning both arrive")
	var ui:=w.hud.siege_indicators
	ui.refresh()
	var names:=ui.threats.map(func(t):return t.name)
	check("SIDESTEP" in names and "HIT TO STOP SONG" in names,"both prompts are actionable on this peer")
	if server:
		await create_timer(1.25).timeout
		w._damage_enemy(37052,1.)
		w.enemies[37051].stun=.5
		w._simulate_enemies(.016)
	check(await until(func():return not w.enemies[37051].has("vale_alert") and not w.enemies[37052].has("vale_alert")),"both interrupts clear on every peer")
	ui.refresh()
	names=ui.threats.map(func(t):return t.name)
	check("BRIARHART" in names and "GLOAMWING" in names,"living specials return to normal markers")
	await create_timer(1.4 if server else .25).timeout
	print("NETWORK_RESULT ","SERVER" if server else "CLIENT"," ","PASS" if failures==0 else "FAIL")
	main.multiplayer.multiplayer_peer.close()
	main.multiplayer.multiplayer_peer=OfflineMultiplayerPeer.new()
	main.queue_free()
	await create_timer(.15).timeout
	quit(failures)
