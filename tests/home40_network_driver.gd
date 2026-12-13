extends SceneTree
## Real two-peer late join. Only the host seeds the room. Progress thereafter
## is driven by the same reliable household events and inputs as a live game.
var failures:=0
var server:=false
var w:FortWorld
var local_id:=1
func _initialize()->void:run.call_deferred()

func verify(ok:bool,words:String)->void:
	print("PASS " if ok else "FAILED ",words)
	if not ok:failures+=1

func until(test:Callable,seconds:=18.)->bool:
	var deadline:=Time.get_ticks_msec()+int(seconds*1000)
	while not test.call() and Time.get_ticks_msec()<deadline:
		if is_instance_valid(w):
			w.clock+=.05
			if server:w.home.social.tick(.05)
		await create_timer(.05).timeout
	return test.call()

func act(page:String,fid:int,cmd:String,arg:=0)->void:
	w.clock+=.41
	w.request_action("home",{"page":page,"fid":fid,"cmd":cmd,"arg":arg})

func build(kind:String,at:Vector3)->void:
	w.clock+=1.
	w.request_action("home",{"page":"build","kind":kind,"pos":at,"style":1,"turn":0})

func prepare()->void:
	for k in w.resource_nodes:
		if w.resource_nodes[k].node.position.length()<36.:w.recv_resource(k,0,false)
	w.shared.wood=999;w.shared.stone=999
	var p:=w.local_player()
	for x in range(-6,7):
		for z in range(-6,7):
			var at:=Vector3(x*4,FortCastle.BASE,z*4)
			if at.length()<16. or at.length()>29.:continue
			p.position=at+Vector3.BACK*5.
			if w.home.sites.inspect(1,"Games",at,0).why!="":continue
			if w.home.sites.inspect(1,"Planter",at+Vector3.RIGHT*4.,0).why!="":continue
			build("Games",at)
			build("Planter",at+Vector3.RIGHT*4.)
			p.position=at+Vector3(0,.1,1.5)
			verify(w.home.items.size()==2,"host furnishes the world before a guest arrives")
			return

func run()->void:
	var main:Node=load("res://scenes/main.tscn").instantiate()
	root.add_child(main);main.port_edit.value=24840
	server="--server" in OS.get_cmdline_user_args()
	if server:
		main._host();main._start_match()
		w=main.world;w.set_process(false);w.local_player().set_physics_process(false);w.autosave_enabled=false
		prepare()
		if not w.home.items.has(2):quit(1);return
		if not await until(func():return main.ready_peers.size()==1):quit(1);return
		var guest:int=main.ready_peers.keys()[0]
		var d:FortPlayer=w.players[guest]
		d.set_physics_process(false)
		var point:Vector3=w.home.items[1].pos+Vector3(2,.1,1)
		w.broadcast("recv_teleport",[guest,point])
		act("social",1,"cards")
		verify(await until(func():return w.home.life.crops.has(2)),"guest sows at host planter")
		var tables:Dictionary=w.home.social.games.tables
		verify(await until(func():return tables[1].seats.has(guest)),"guest enters a shared round")
		act("social",1,"start",tables[1].token)
		act("social",1,"bank",tables[1].seats[1].token)
		verify(await until(func():return tables[1].stage=="result"),"host and guest complete a hand")
		verify(await until(func():return w.home.social.instrument(guest)==1),"remote player starts playing drum")
		verify(await until(func():return w.home.social.strikes.has(guest)),"a note travels to the host")
		verify(w.home.items[1].style==1,"guest cannot recolour another dwarf’s table")
		act("item",1,"dye")
		verify(await until(func():return w.home.items.has(3)),"remote dwarf builds a chair")
		if w.home.items.has(3):verify(w.home.items[3].slot==d.class_id,"ownership follows the guest slot")
		verify(FortSave.validate(FortSave.capture(w))=="","co-op home checkpoint valid")
		await create_timer(1.5).timeout
	else:
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("--join-ip="):main.address_edit.text=arg.trim_prefix("--join-ip=")
		main._join()
		if not await until(func():return is_instance_valid(main.world)):quit(1);return
		w=main.world;w.set_process(false);w.local_player().set_physics_process(false);local_id=w.multiplayer.get_unique_id()
		verify(await until(func():return w.home.items.size()==2 and w.home.social.games.tables.has(1)),"late join receives the room and cards invitation")
		if failures:quit(1);return
		var t:=w.home.social.games
		act("life",2,"sow",1)
		act("social",1,"join",t.tables[1].token)
		verify(await until(func():return w.home.life.crops.has(2) and t.tables[1].stage!="wait"),"crop and dealt hands replicated")
		if failures:quit(1);return
		await create_timer(.32).timeout
		act("social",1,"bank",t.tables[1].seats[local_id].token)
		verify(await until(func():return t.tables[1].stage=="result"),"guest receives shared result")
		verify(t.decks.is_empty(),"undealt cards remain private")
		act("item",1,"dye")
		await create_timer(.32).timeout
		act("social",0,"instrument",1)
		verify(await until(func():return w.home.social.instrument(local_id)==1),"drum equipped on both peers")
		act("social",0,"note",5)
		verify(await until(func():return w.home.items[1].style==2),"host colour change delivered")
		build("Chair",w.home.items[1].pos+Vector3.FORWARD*1.5)
		verify(await until(func():return w.home.items.has(3)),"guest construction delivered without full resync")
	print("NETWORK_RESULT ","SERVER" if server else "CLIENT"," ","PASS" if failures==0 else "FAIL")
	main.multiplayer.multiplayer_peer.close();main.multiplayer.multiplayer_peer=OfflineMultiplayerPeer.new();main.queue_free()
	await create_timer(.1).timeout;quit(failures)
