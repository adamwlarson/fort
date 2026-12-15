extends SceneTree
## Multiple real clients join an active patrol, race to free Mira, and claim once.
var w:FortWorld
var failures:=0
var expected:=2
var server:=false
const FIRST:=2003232
func _initialize()->void:run.call_deferred()
func verify(ok:bool,what:String)->void:
	print("PASS " if ok else "FAILED ",what)
	if not ok:failures+=1
func until(condition:Callable,seconds:=23.)->bool:
	var end:=Time.get_ticks_msec()+int(seconds*1000.)
	while not condition.call() and Time.get_ticks_msec()<end:
		if server and is_instance_valid(w):
			w.clock+=.08
			w.get_parent().broadcast_snapshot(w.snapshot())
		await create_timer(.06).timeout
	return condition.call()
func phase(n:int)->void:
	w.ready_votes.clear();w.shared.crystal=n
	w.broadcast("recv_full",[w.full_state()])
func run()->void:
	if not "--fort-test" in OS.get_cmdline_user_args():quit(1);return
	var main:Node=load("res://scenes/main.tscn").instantiate()
	root.add_child(main);main.port_edit.value=24791
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--expected-players="):expected=arg.trim_prefix("--expected-players=").to_int()
		if arg.begins_with("--join-ip="):main.address_edit.text=arg.trim_prefix("--join-ip=")
	server="--server" in OS.get_cmdline_user_args()
	if server:
		main._host();main._start_match()
		w=main.world;w.set_process(false);w.autosave_enabled=false
		w.local_player().set_physics_process(false);w.set_hearth_level(2)
		var legion=w.encounters.legion
		var site:Dictionary=legion.keep()
		w.encounters.activate(202);legion.dawn()
		if not await until(func():return main.ready_peers.size()==expected-1,65.):quit(1);return
		verify(site.crew==1 and w.encounters.members(202).size()==2,"late join keeps the encounter size fixed")
		for id in w.players:w.broadcast("recv_teleport",[id,site.node.position+Vector3(-2.51,0,1.35)])
		phase(1001)
		verify(await until(func():return legion.freed and w.ready_votes.size()==expected-1),"guest rescue delivered to host")
		w._damage_enemy(FIRST,1000.);w._damage_enemy(FIRST+1,1000.)
		w.encounters.next_check=0;w.encounters.tick()
		verify(legion.stormed and w.enemies[FIRST].kind=="Vargan","commander arrives")
		legion.start_cast(FIRST,w.enemies[FIRST],"crown",w.enemies[FIRST].node.position)
		phase(1002)
		verify(await until(func():return w.ready_votes.size()==expected-1),"guests saw the same commander warning")
		w._damage_enemy(FIRST,9999.)
		w.encounters.next_check=0;w.encounters.tick();w.clock+=1.
		for id in w.players:w.broadcast("recv_teleport",[id,site.chest.global_position])
		var before:int=w.shared.iron
		phase(1003)
		verify(await until(func():return legion.held and w.ready_votes.size()==expected-1),"guests claimed the keep")
		verify(w.shared.iron==before+5 and w.encounters.members(202).is_empty(),"overlapping requests cannot double pay")
		phase(1004)
		verify(await until(func():return w.ready_votes.size()==expected-1),"guest verified the crew inventory")
		await create_timer(.4).timeout
	else:
		main._join()
		if not await until(func():return is_instance_valid(main.world),59.):quit(1);return
		w=main.world;w.set_process(false)
		var p:=w.local_player();p.set_physics_process(false)
		var legion=w.encounters.legion
		verify(await until(func():return w.shared.crystal==1001,60.),"late join received patrol")
		verify(legion.rank==1 and w.encounters.members(202).size()==2,"same camp and strength")
		w.player_interact(p)
		verify(await until(func():return legion.freed and not legion.keep().cage.visible),"Mira rescued on every client")
		w.request_action("ready")
		verify(await until(func():return w.shared.crystal==1002),"commander phase")
		verify(legion.art.warnings.has(FIRST) and w.enemies[FIRST].kind=="Vargan","synchronized ring and actor replacement")
		w.request_action("ready")
		# Another guest can claim the chest, changing crystal stock before this frame.
		verify(await until(func():return w.shared.crystal>=1003),"chest phase")
		verify(not legion.art.warnings.has(FIRST) and w.encounters.members(202).is_empty(),"commander death removed the warning")
		w.player_interact(p)
		verify(await until(func():return legion.held),"Briarwatch belongs to crew")
		w.request_action("ready")
		verify(await until(func():return w.shared.crystal==1004),"claim acknowledged")
		verify("Greatmaul" in p.owned_weapons and legion.keep().phase=="claimed","shared unlock and capture")
		w.request_action("ready");await create_timer(.19).timeout
	print("NETWORK_RESULT ","SERVER" if server else "CLIENT"," ","PASS" if failures==0 else "FAIL")
	main.multiplayer.multiplayer_peer.close();main.multiplayer.multiplayer_peer=OfflineMultiplayerPeer.new()
	main.queue_free();await process_frame;quit(failures)
