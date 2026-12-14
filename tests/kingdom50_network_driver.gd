extends SceneTree
## Real host and late guests. Everyone sees the same city while one rider visits the mine.
const B:=preload("res://scripts/fort_kingdom_book.gd")
var failures:=0
var w:FortWorld
var server:=false
var k
var expected:=2
func _initialize()->void:run.call_deferred()
func verify(ok:bool,message:String)->void:
	print(("PASS " if ok else "FAILED ")+message)
	if not ok:failures+=1
func wait(t:float)->void:await create_timer(t).timeout
func pump()->void:
	if server and is_instance_valid(w):
		w.clock+=.17;k.tick(.17)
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
		k=w.kingdom;w.set_hearth_level(2)
		var host:=w.local_player();host.set_physics_process(false)
		for resource in ["wood","stone","iron","copper","gold","crystal"]:w.shared[resource]=550
		k.send("plan",0,k.available(0).front())
		verify(k.s.plots.size()==1,"leader starts a public hall")
		if not await until(func():return main.ready_peers.size()==expected-1,71.):quit(1);return
		for id in w.players:w.broadcast("recv_teleport",[id,B.pole(k.s.plots[0])])
		phase(1001)
		# Wait for every guest to inspect the unfinished hall before allowing
		# the first helper to finish it. The host never votes for night.
		verify(await until(func():return w.ready_votes.size()==expected-1),"all late guests inspected the site")
		w.ready_votes.clear();phase(1010)
		verify(await until(func():return k.s.plots[0].labor>0),"guest contributed to the host site")
		for i in 3:k.work(k.s.plots[0],1,4)
		k.sync()
		for id in [9,10]:
			w.clock+=1.;k.send("plan",id,k.available(id).front())
			for i in 3:k.work(k.s.plots.back(),1,B.need(id))
			k.sync()
		var station:=B.pole(k.s.plots[1])
		var rider:=-1
		for id in w.players:
			if w.players[id].class_id==1:rider=id
		if rider<0:push_error("No rider");quit(1);return
		w.broadcast("recv_teleport",[rider,station]);phase(1002)
		verify(await until(func():return k.inside(rider)),"guest boarded train")
		verify(k.visits.size()==1 and not k.local() and host.position.y<10.,"host stays above")
		verify(await until(func():return k.inside(rider) and k.visits[rider].landed),"host completes ride")
		var underground:Vector3=w.players[rider].position
		w.accept_movement(rider,station,0.,Vector3.ZERO)
		verify(w.players[rider].position==underground and underground.y>400.,"movement fenced")
		w.broadcast("recv_teleport",[rider,k.mineral(0)]);phase(1003)
		verify(await until(func():return k.s.seams==1),"mined once on the authoritative world")
		w.clock+=1.;phase(1004)
		verify(await until(func():return k.visits.is_empty()),"guest returns")
		verify(w.players[rider].position==station,"station return")
		w.clock+=1.;phase(1005)
		verify(await until(func():return k.inside(rider)),"board again")
		phase(1006)
		verify(await until(func():return not w.players.has(rider)),"guest left during ride")
		verify(not k.inside(rider) and w.saved_characters[1].position==station,"disconnect preserves the station checkpoint")
		await wait(.4)
	else:
		main._join()
		if not await until(func():return is_instance_valid(main.world),55.):quit(1);return
		w=main.world;k=w.kingdom;w.set_process(false)
		var p:=w.local_player();p.set_physics_process(false)
		verify(await until(func():return w.shared.crystal==1001,70.),"all companions arrived")
		verify(k.s.plots.size()==1 and k.s.plots[0].step==0,"restored partial hall")
		w.request_action("ready")
		verify(await until(func():return w.shared.crystal==1010),"all clients at the partial hall")
		var passenger:=p.class_id==1
		if passenger:w.player_interact(p,true)
		verify(await until(func():return w.shared.crystal==1002),"work complete")
		verify(k.has(0) and k.has(9) and k.has(10) and k.s.people.has(0),"shared kingdom delivered")
		var home:=p.position
		if passenger:k.send("ride")
		verify(await until(func():return w.shared.crystal==1003),"guest reached ore")
		verify(k.local()==passenger and w.hud.visible!=passenger and (p.position.y>400.)==passenger,"only passengers change scenes")
		if passenger:w.player_interact(p)
		verify(await until(func():return w.shared.crystal==1004),"seam completed")
		verify(k.s.seams==1,"everyone sees mined ore")
		if passenger:k.send("return")
		verify(await until(func():return w.shared.crystal==1005),"back above ground")
		verify(not k.local() and w.hud.visible and p.position.distance_to(home)<1.,"camera and position restored")
		if passenger:k.send("ride")
		verify(await until(func():return w.shared.crystal==1006),"final boarding")
	print("NETWORK_RESULT ","SERVER" if server else "CLIENT"," ","PASS" if failures==0 else "FAIL")
	main.multiplayer.multiplayer_peer.close();main.multiplayer.multiplayer_peer=OfflineMultiplayerPeer.new();main.queue_free();await wait(.1);quit(failures)
