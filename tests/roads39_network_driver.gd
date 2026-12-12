extends SceneTree
# Late join, guest board and escort actions, duplicate reward protection.
const P:=preload("res://scripts/fort_pieces.gd")
var failures:=0
var w:FortWorld
var server:=false
func _initialize()->void:run.call_deferred()
func verify(ok:bool,message:String)->void:
	print(("PASS " if ok else "FAILED ")+message)
	if not ok:failures+=1
func wait(t:float)->void:await create_timer(t).timeout
func pump()->void:
	if server and is_instance_valid(w):
		w.clock+=.05;w.pieces.tick(.05);w.broadcast("recv_snapshot",[w.snapshot()])
func until(test:Callable,seconds:=24.0)->bool:
	var deadline:=Time.get_ticks_msec()+int(seconds*1000)
	while not test.call() and Time.get_ticks_msec()<deadline:pump();await wait(.05)
	return test.call()
func phase(value:int)->void:
	w.shared.crystal=value;w.broadcast("recv_full",[w.full_state()])
func run()->void:
	var main:Node=load("res://scenes/main.tscn").instantiate()
	root.add_child(main);main.port_edit.value=24779
	server="--server" in OS.get_cmdline_user_args()
	var site:=6
	if server:
		main._host();main._start_match()
		w=main.world;w.set_process(false);w.local_player().set_physics_process(false);w.autosave_enabled=false
		# A late joiner should receive the allied village and the live courier.
		w.progression.sites[site].opened=true
		w.roads.rescue(site)
		w.roads.trails.sequence=1;w.roads.trails.start()
		verify(await until(func():return main.ready_peers.size()==1),"guest receives a world already in progress")
		var guest:int=main.ready_peers.keys()[0]
		var dwarf:FortPlayer=w.players[guest]
		dwarf.set_physics_process(false)
		FortStats.award(w,guest,620)
		dwarf.position=w.roads.board(site)+Vector3.RIGHT*1.5
		phase(1001)
		verify(await until(func():return w.roads.jobs.has(site)),"guest accepts the board request")
		var balance:=int(w.shared.get("gold",0))
		w.roads.credit("wood",8)
		w.clock+=1.
		phase(1002)
		verify(await until(func():return w.roads.level(site)==2),"guest turns in the crew job")
		verify(w.shared.gold==balance+14 and w.roads.jobs.is_empty(),"repeat packets cannot pay twice")
		w.clock+=1.
		dwarf.position=w.roads.trails.current.points[0]+Vector3.LEFT
		phase(1003)
		verify(await until(func():return w.roads.trails.leader()==dwarf.class_id),"the guest takes the moth")
		phase(1004)
		verify(await until(func():return dwarf.legacy_claims==1 and dwarf.rune=="stride"),"guest selects a rune and claims their earned cache once")
		dwarf.position=Vector3.ZERO
		w.roads.trails.tick()
		verify(w.roads.trails.finished==1 and not w.roads.trails.live(),"escort completed at the hearth")
		verify(w.shared.gold==balance+14+12+45,"quest, cache and escort rewards are exact")
		phase(1005)
		await wait(2.)
	else:
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("--join-ip="):main.address_edit.text=arg.trim_prefix("--join-ip=")
		main._join()
		if not await until(func():return is_instance_valid(main.world)):quit(1);return
		w=main.world;w.set_process(false);w.local_player().set_physics_process(false)
		verify(await until(func():return w.shared.crystal==1001),"guest and host are ready")
		verify(w.roads.level(site)==1 and w.roads.trails.live() and w.build_tabs()[-1]=="TOWN","late join restores village, courier and town tab")
		w.request_action("interact")
		verify(await until(func():return w.shared.crystal==1002),"shared objective updated")
		verify(w.roads.complete(site),"the guest sees all contributions")
		w.request_action("interact");w.request_action("interact")
		verify(await until(func():return w.shared.crystal==1003),"guest sees reward")
		verify(w.roads.level(site)==2 and not w.roads.jobs.has(site),"rank and finished job agree")
		w.request_action("interact")
		verify(await until(func():return w.shared.crystal==1004),"escort attached")
		verify(w.roads.trails.leader()==w.local_player().class_id,"correct guide on remote client")
		w.request_action("stat_point",{"stat":"rune/stride"})
		for attempt in 2:w.request_action("stat_point",{"stat":"cache/1/2"})
		verify(await until(func():return w.shared.crystal==1005),"crew reaches the hearth")
		verify(w.local_player().legacy_claims==1 and w.local_player().rune=="stride","legacy choices agree")
		verify(w.roads.trails.finished==1 and not w.roads.trails.live(),"event disappears on both machines")
	print("NETWORK_RESULT ","SERVER" if server else "CLIENT"," ","PASS" if failures==0 else "FAIL")
	main.multiplayer.multiplayer_peer.close();main.multiplayer.multiplayer_peer=OfflineMultiplayerPeer.new();main.queue_free();await wait(.1);quit(failures)
