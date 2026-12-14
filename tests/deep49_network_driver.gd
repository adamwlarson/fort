extends SceneTree
## Real ENet clients and shared route votes. A late guest must see the rally. At four players and
## above, one guest stays at home. The others dodge, attack and receive loot.
var failures:=0
var w:FortWorld
var server:=false
var v:FortVaults
var expected:=2
func _initialize()->void:run.call_deferred()
func verify(ok:bool,message:String)->void:
	print(("PASS " if ok else "FAILED ")+message)
	if not ok:failures+=1
func wait(t:float)->void:await create_timer(t).timeout
func pump()->void:
	if server and is_instance_valid(w):
		w.clock+=.05;v.tick(.05)
		for hit in w.delayed_hits.duplicate():
			if w.clock>=hit.when:
				w.delayed_hits.erase(hit);w._resolve_hit(hit.id,hit.direction,hit.weapon)
		w.get_parent().broadcast_snapshot(w.snapshot())
func until(test:Callable,seconds:=28.0)->bool:
	var deadline:=Time.get_ticks_msec()+int(seconds*1000)
	while not test.call() and Time.get_ticks_msec()<deadline:pump();await wait(.05)
	return test.call()
func phase(value:int)->void:
	w.shared.crystal=value;w.broadcast("recv_full",[w.full_state()])
func run()->void:
	if not "--fort-test" in OS.get_cmdline_user_args():quit(1);return
	var main:Node=load("res://scenes/main.tscn").instantiate()
	root.add_child(main);main.port_edit.value=24788
	server="--server" in OS.get_cmdline_user_args()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--expected-players="):expected=arg.trim_prefix("--expected-players=").to_int()
		if arg.begins_with("--join-ip="):main.address_edit.text=arg.trim_prefix("--join-ip=")
	if server:
		main._host();main._start_match()
		w=main.world;w.set_process(false);w.autosave_enabled=false
		v=w.vaults
		var host:=w.local_player();host.set_physics_process(false)
		w.recv_teleport(1,v.deep.shaft+Vector3.BACK*2)
		v.send("delve",0,1)
		verify(v.s.phase=="rally","leader starts invitation")
		if not await until(func():return main.ready_peers.size()==expected-1,71.):quit(1);return
		var size:=expected-int(expected>=4)
		phase(1001)
		verify(await until(func():return v.s.crew.size()==size),"guests volunteered over ENet")
		if v.s.crew.size()!=size:quit(1);return
		w.clock+=1.
		v.send("start")
		verify(v.local() and v.s.crew.size()==size,"only volunteers enter")
		w.clock+=1.;v.tick(15.1)
		phase(1002)
		verify(await until(func():return v.s.evade.size()==size-1),"volunteers can dodge")
		for id in w.players:
			verify((w.players[id].position.y>800)==v.inside(id),"home and dungeon separated")
		w.clock+=1.
		v.deep.complete()
		verify(await until(func():return v.s.votes.size()==size-1),"guest votes reached host")
		v.send("route",1,v.s.stage)
		verify(v.s.phase=="trial" and v.s.index==1 and v.s.hard,"crew took dangerous path")
		v.s.index=9;v.deep.enter("raid",false);v.tick(3.86)
		for id in v.s.crew:w.broadcast("recv_teleport",[id,FortVaults.B.at(Vector2(0,1.))])
		phase(1003)
		verify(await until(func():return v.s.crew.all(func(id):return id==1 or v.s.points.get(id,0)>0)),"guest attacks reach the raid boss")
		v.sequence=1;v.telegraph(v.live());v.tick(2.8)
		verify(v.s.broken.size()==2,"two sections collapse")
		for n in 2:
			v.hit(1,0,v.s.max,v.s.center)
			while not v.s.foes.is_empty():v.hit(1,0,500.,v.s.foes[0].pos)
		verify(v.s.finale,"raid finale armed")
		for id in v.s.crew:w.broadcast("recv_teleport",[id,FortVaults.B.at(v.s.haven)])
		await wait(.82)
		v.tick(4.7)
		verify(v.s.united and not v.s.shield,"entire party reached the refuge")
		v.hit(1,0,v.s.max,v.s.center)
		phase(1004)
		verify(await until(func():return v.s.votes.size()==size-1),"extraction votes")
		w.clock+=1.;v.send("route",2,v.s.stage)
		verify(v.s.phase=="win" and v.deep.bank.banks==1 and v.deep.bank.gear.size()==size,"single payout to active party")
		phase(1005)
		await wait(1.2)
		v.tick(10.);phase(1006)
		verify(v.s.phase=="idle" and host.position.y<100. and v.deep.bank.banks==1,"home with one banked haul")
		await wait(1.3)
	else:
		main._join()
		if not await until(func():return is_instance_valid(main.world),55.):quit(1);return
		w=main.world;v=w.vaults;w.set_process(false)
		var p:=w.local_player();p.set_physics_process(false)
		verify(await until(func():return w.shared.crystal==1001,70.),"all companions arrived")
		var spectator:=expected>=4 and p.class_id==expected-1
		var original:=p.position
		verify(v.s.phase=="rally","late join resolves invitation")
		if not spectator:
			v.ui.open();v.ui.activate()
		verify(await until(func():return w.shared.crystal==1002),"descent completed")
		verify(v.local()!=spectator and (p.position.y>800)!=spectator and w.hud.visible==spectator,"only volunteers enter")
		verify(v.s.room=="bells" and v.s.tiles.size()>=13,"shared puzzle layout")
		if not spectator:
			v.send("dodge")
			verify(await until(func():return v.s.phase=="route"),"first vote visible")
			await wait(.21)
			v.send("route",1,v.s.stage)
		verify(await until(func():return w.shared.crystal==1003),"raid reached")
		if not spectator:w.player_attack(p,Vector3.FORWARD)
		verify(await until(func():return v.s.get("finale",false)),"shelter location and warning replicated")
		verify(v.s.broken.size()==2,"shattered floor replicated")
		verify(await until(func():return w.shared.crystal==1004),"shared bonus and extraction")
		verify(v.s.united and v.s.keys==2,"unbanked charm for crew")
		if not spectator:v.send("route",2,v.s.stage)
		verify(await until(func():return w.shared.crystal==1005),"reward replicated")
		verify(v.deep.bank.banks==1 and (v.deep.worn(p)==1)!=spectator,"personal charms only for participants")
		verify(await until(func():return w.shared.crystal==1006),"world restored")
		verify(v.s.phase=="idle" and p.position.distance_to(original)<1. and w.hud.visible,"guest returns home")
	print("NETWORK_RESULT ","SERVER" if server else "CLIENT"," ","PASS" if failures==0 else "FAIL")
	main.multiplayer.multiplayer_peer.close();main.multiplayer.multiplayer_peer=OfflineMultiplayerPeer.new();main.queue_free();await wait(.1);quit(failures)
