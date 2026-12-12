extends SceneTree
# A guest raises a whole workshop while the host changes the stockpile.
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
	root.add_child(main);main.port_edit.value=24774
	server="--server" in OS.get_cmdline_user_args()
	var anchor:=P.key(P.DECK,10,0,0)
	var command:={"anchor":anchor,"turn":0,"plan":5}
	if server:
		main._host();main._start_match();w=main.world;w.set_process(false);w.local_player().set_physics_process(false)
		w.autosave_enabled=false
		verify(await until(func():return main.ready_peers.size()==1),"guest joins before the frontier opens")
		w.set_hearth_level(2)
		for res in GameData.RESOURCES:w.shared[res]=900
		for r in w.resource_nodes.values():
			if FortGround.flat(r.node.position,P.place(anchor))<10:r.amount=0
		w.scenery_keepouts=w.scenery_keepouts.filter(func(a):return FortGround.flat(a.pos,P.place(anchor))>10)
		var guest:int=main.ready_peers.keys()[0]
		w.players[guest].position=P.place(anchor)+Vector3.BACK*7.
		var q:=w.pieces.plans.inspect(w.pieces.plans.recipe(5,anchor,0),guest)
		verify(q.why=="","cleared test plot fits the plan")
		phase(1001)
		verify(await until(func():return w.pieces.stations.size()==2),"host validates guest plan")
		var before:=w.pieces.pieces.size()
		verify(w.shared.wood==900-q.cost.wood and before==q.items.size(),"one material charge and whole assembly")
		phase(1002)
		verify(await until(func():return w.pieces.pieces.is_empty()),"guest undoes their own intact plan")
		verify(w.shared.wood==900 and w.shared.stone==900,"no duplication from repeat undo")
		w.set_hearth_level(4)
		var site:Dictionary=w.expedition.realms.shrines[0]
		w.players[guest].position=site.node.position+Vector3.BACK*3.5
		phase(1003)
		verify(await until(func():return w.expedition.realms.marks.has(site.rare)),"guest unlocks a shared relic")
		verify(w.shared[site.rare]==905,"first discovery pays once")
		phase(1004);await wait(1.7)
	else:
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("--join-ip="):main.address_edit.text=arg.trim_prefix("--join-ip=")
		main._join()
		if not await until(func():return is_instance_valid(main.world)):quit(1);return
		w=main.world;w.set_process(false);w.local_player().set_physics_process(false)
		verify(await until(func():return w.shared.crystal==1001),"funded plot arrives")
		w.request_action("piece_plan",command)
		w.request_action("piece_plan",command)
		verify(await until(func():return w.shared.crystal==1002),"host accepts first plan")
		verify(w.pieces.stations.size()==2 and w.pieces.unsupported().is_empty(),"covered market arrives intact")
		w.request_action("piece_undo")
		w.request_action("piece_undo")
		verify(await until(func():return w.shared.crystal==1003),"new biome replicated")
		verify(w.pieces.pieces.is_empty() and w.pieces.stations.is_empty(),"undo removed every component on guest")
		w.request_action("interact")
		w.request_action("interact")
		verify(await until(func():return w.shared.crystal==1004),"relic discovery reaches guest")
		verify(w.expedition.realms.marks.size()==1 and w.shared[w.expedition.rare(1)]==905,"relic and banked materials agree")
	print("NETWORK_RESULT ","SERVER" if server else "CLIENT"," ","PASS" if failures==0 else "FAIL")
	main.multiplayer.multiplayer_peer.close();main.multiplayer.multiplayer_peer=OfflineMultiplayerPeer.new();main.queue_free();await wait(.1);quit(failures)
