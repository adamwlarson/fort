extends SceneTree
## An in-progress tale, late join, guest contribution, duplicate finish.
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
	if server:
		main._host();main._start_match()
		w=main.world;w.set_process(false);w.local_player().set_physics_process(false);w.autosave_enabled=false
		var tales:=w.expedition.tales
		w.local_player().position=tales.marker(0,0)
		w.clock+=1.;w._interact(1)
		verify(tales.value(0)==1,"host started the sky tale")
		if not await until(func():return main.ready_peers.size()==1):quit(1);return
		var guest:int=main.ready_peers.keys()[0]
		var dwarf:FortPlayer=w.players[guest]
		dwarf.set_physics_process(false)
		var balance:=int(w.shared.get("gold",0))
		dwarf.position=tales.marker(0,1);phase(1001)
		verify(await until(func():return tales.value(0)==2),"guest advanced the host's discovery")
		w.clock+=1.;dwarf.position=tales.marker(0,2)
		phase(1002)
		verify(await until(func():return tales.done(0)),"guest finished the sky tale")
		w.clock+=1.;w.local_player().position=dwarf.position;w._interact(1)
		verify(w.shared.gold==balance+tales.gold(0),"crew cannot collect the reward twice")
		phase(1003)
		await wait(2.)
	else:
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("--join-ip="):main.address_edit.text=arg.trim_prefix("--join-ip=")
		main._join()
		if not await until(func():return is_instance_valid(main.world)):quit(1);return
		w=main.world;w.set_process(false);w.local_player().set_physics_process(false)
		var tales:=w.expedition.tales
		verify(await until(func():return w.shared.crystal==1001),"live join ready")
		verify(tales.value(0)==1,"late join restores a partial tale")
		var balance:=int(w.shared.get("gold",0))
		w.request_action("interact")
		verify(await until(func():return w.shared.crystal==1002),"host accepted guest interaction")
		verify(tales.value(0)==2,"crew in sync")
		w.request_action("interact");w.request_action("interact")
		verify(await until(func():return w.shared.crystal==1003),"crew reaches the last compass")
		verify(tales.done(0) and w.shared.gold==balance+tales.gold(0),"completed chart and shared gold agree")
	print("NETWORK_RESULT ","SERVER" if server else "CLIENT"," ","PASS" if failures==0 else "FAIL")
	main.multiplayer.multiplayer_peer.close();main.multiplayer.multiplayer_peer=OfflineMultiplayerPeer.new();main.queue_free();await wait(.1);quit(failures)
