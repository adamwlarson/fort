extends SceneTree
## Exercise actual RPCs for crafts, late joins, stale revisions and separate kits.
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
	root.add_child(main);main.port_edit.value=24786
	server="--server" in OS.get_cmdline_user_args()
	var expected:=2
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--expected-players="):expected=arg.trim_prefix("--expected-players=").to_int()
	var left:=54-(expected-1)*5
	if server:
		main._host();main._start_match()
		w=main.world;w.set_process(false);w.local_player().set_physics_process(false);w.autosave_enabled=false
		var host:=w.local_player()
		host.position=FortHearthGrowth.workshop(w)+Vector3.RIGHT
		w.shared.wood=60;w.shared.stone=20
		w.server_action(1,"smith",{"cmd":"craft","id":0,"arg":0,"fid":0,"rev":0})
		verify(host.boons.get("health")==10,"host equips oak helm before guest joins")
		if not await until(func():return main.ready_peers.size()==expected-1):quit(1);return
		var guests:Array=[]
		for guest in main.ready_peers:
			var player:FortPlayer=w.players[guest]
			player.set_physics_process(false);player.position=host.position+Vector3.FORWARD
			guests.append(player)
		var dwarf:FortPlayer=guests[0]
		phase(1001)
		verify(await until(func():return guests.all(func(g):return w.smith.book(g).rev==1)),"guest craft reaches host")
		verify(w.shared.wood==left and w.shared.stone==18-(expected-1)*2 and dwarf.boons.get("speed")==4,"one debit for a repeated request")
		verify(w.smith.book(host).wear=={0:0} and w.smith.book(dwarf).wear=={2:2},"ownership follows separate dwarves")
		w.clock+=1.
		phase(1002)
		verify(await until(func():return guests.all(func(g):return w.smith.book(g).rev==2)),"guest changes outfit")
		verify(dwarf.boons.is_empty() and w.shared.wood==left,"unequip never refunds or bills")
		phase(1003);await wait(1.)
	else:
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("--join-ip="):main.address_edit.text=arg.trim_prefix("--join-ip=")
		main._join()
		if not await until(func():return is_instance_valid(main.world)):quit(1);return
		w=main.world;w.set_process(false);w.local_player().set_physics_process(false)
		verify(await until(func():return w.shared.crystal==1001),"live join ready")
		verify(w.smith.book(w.players[1]).wear=={0:0} and w.players[1].boons.get("health")==10,"late join resolves host equipment")
		for i in 2:w.request_action("smith",{"cmd":"craft","id":2,"arg":0,"fid":0,"rev":0})
		verify(await until(func():return w.shared.crystal==1002),"guest sees new stock")
		verify(w.shared.wood==left and w.local_player().boons.get("speed")==4,"stock and personal stats agree")
		w.request_action("smith",{"cmd":"remove","id":2,"arg":0,"fid":-1,"rev":1})
		verify(await until(func():return w.shared.crystal==1003),"guest sees changed kit")
		verify(w.smith.book(w.local_player()).wear.is_empty() and w.players[1].boons.get("health")==10,"other player unaffected")
	print("NETWORK_RESULT ","SERVER" if server else "CLIENT"," ","PASS" if failures==0 else "FAIL")
	main.multiplayer.multiplayer_peer.close();main.multiplayer.multiplayer_peer=OfflineMultiplayerPeer.new();main.queue_free();await wait(.1);quit(failures)
