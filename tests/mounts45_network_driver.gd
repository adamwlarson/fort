extends SceneTree
## Exercise actual RPCs for locked mounts, simultaneous riders and flight after a late join.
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
	root.add_child(main);main.port_edit.value=24785
	server="--server" in OS.get_cmdline_user_args()
	if server:
		main._host();main._start_match()
		w=main.world;w.set_process(false);w.local_player().set_physics_process(false);w.autosave_enabled=false
		w.expedition.tales.progress={"march":99}
		w.clock+=1.
		w.local_player().position=FortGround.on(Vector3(0,0,32),.09)
		w.server_action(1,"travel",{"mode":3})
		verify(w.local_player().travel_mode==3,"host rides Moonhart before guest joins")
		if not await until(func():return main.ready_peers.size()==1):quit(1);return
		var guest:int=main.ready_peers.keys()[0]
		var dwarf:FortPlayer=w.players[guest];dwarf.set_physics_process(false)
		dwarf.position=FortGround.on(Vector3(0,0,37),.09)
		phase(1001)
		verify(await until(func():return dwarf.travel_mode!=0),"guest called a mount")
		verify(dwarf.travel_mode==3,"host refused the unearned dragon and accepted the stag")
		w.set_hearth_level(3)
		w.expedition.tales.progress={"march":99,"elder":99,"storm":99}
		w.expedition.event_revision+=1
		w.clock+=1.
		w.server_action(1,"travel",{"mode":5})
		phase(1002)
		verify(await until(func():return dwarf.travel_mode==4),"shared discoveries let guest call Cinderwing")
		var start:=dwarf.position
		phase(1003)
		verify(await until(func():return dwarf.position.y>start.y+5.),"remote rider climbed above the Hearth")
		verify(w.local_player().travel_mode==5 and dwarf.saddle_bone>=0,"simultaneous ray and dragon riders")
		w.clock+=1.;phase(1004)
		verify(await until(func():return dwarf.travel_mode==0),"guest dismount reached host")
		phase(1005);await wait(1.)
	else:
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("--join-ip="):main.address_edit.text=arg.trim_prefix("--join-ip=")
		main._join()
		if not await until(func():return is_instance_valid(main.world)):quit(1);return
		w=main.world;w.set_process(false);w.local_player().set_physics_process(false)
		verify(await until(func():return w.shared.crystal==1001),"live join ready")
		verify(w.players[1].travel_mode==3 and FortMounts.available(w,3),"late join sees host and shared unlock")
		w.request_action("travel",{"mode":4})
		w.request_action("travel",{"mode":3})
		verify(await until(func():return w.shared.crystal==1002),"guest sees new discoveries")
		verify(w.players[1].travel_mode==5 and w.local_player().travel_mode==3,"different mount per player")
		w.request_action("travel",{"mode":4})
		verify(await until(func():return w.shared.crystal==1003),"host confirmed dragon")
		verify(w.local_player().travel_mode==4 and w.local_player().saddle_bone>=0,"guest equipped dragon rig")
		var p:=w.local_player()
		p.position=FortGround.on(Vector3(0,0,37),.09)
		p.velocity=Vector3.ZERO;p.set_physics_process(true);Input.action_press("jump")
		verify(await until(func():return w.shared.crystal==1004),"client flight reaches server")
		Input.action_release("jump")
		w.request_action("travel",{"mode":0})
		verify(await until(func():return w.shared.crystal==1005),"dismount sync")
		verify(w.local_player().travel_mode==0 and w.players[1].travel_mode==5,"other rider unaffected")
	print("NETWORK_RESULT ","SERVER" if server else "CLIENT"," ","PASS" if failures==0 else "FAIL")
	main.multiplayer.multiplayer_peer.close();main.multiplayer.multiplayer_peer=OfflineMultiplayerPeer.new();main.queue_free();await wait(.1);quit(failures)
