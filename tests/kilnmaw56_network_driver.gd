extends SceneTree
## Headless, two or more peers. The boss walks in, warns, staggers, dies and pays out the same way
## on every machine, and its clips are started by effects alone.
var failures:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->void:
	print(("PASS " if ok else "FAILED ")+label)
	if not ok:failures+=1
func until(test:Callable,seconds:=28.0)->bool:
	var deadline:=Time.get_ticks_msec()+int(seconds*1000)
	while not test.call() and Time.get_ticks_msec()<deadline:await create_timer(.03).timeout
	return test.call()
func run()->void:
	var main:Node=load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main.port_edit.value=24856
	main.internet_toggle.button_pressed=false
	var server:bool="--server" in OS.get_cmdline_user_args()
	var crew:=2
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--expected-players="):crew=int(arg.get_slice("=",1))
	if server:main._host();main._start_match();main.world.set_process(false)
	else:main._join()
	check(await until(func():return is_instance_valid(main.world)),"connected")
	if not is_instance_valid(main.world):quit(1);return
	var w:FortWorld=main.world
	w.set_process(false)
	w.local_player().set_physics_process(false)
	var maw:=w.expedition.maw
	var id:=910003
	if server:
		check(await until(func():return main.ready_peers.size()==crew-1),"all peers ready")
		w.wave=3
		maw.night_start()
	check(await until(func():return maw.alive()==id),"Kilnmaw arrives on this peer")
	check(is_equal_approx(w.enemies[id].max_hp,1200.*FortBalance.colossus_multiplier(crew)),"with health for the whole crew")
	var e:Dictionary=w.enemies[id]
	if server:
		await create_timer(.6).timeout
		maw._enter(e,"wind",1.);maw._tell(e,"maw_wind",e.node.position+Vector3(0,0,9))
	check(await until(func():return e.get("maw_clip","")=="Charge_Up"),"the windup clip starts")
	if server:
		await create_timer(.6).timeout
		maw._enter(e,"stagger",9.);maw._tell(e,"maw_stagger")
	check(await until(func():return e.get("maw_clip","")=="Stagger" and e.has("maw_open")),"the open furnace is announced")
	var before:int=w.shared.crystal
	if server:
		await create_timer(.6).timeout
		w._damage_enemy(id,100.)
	check(await until(func():return e.hp<e.max_hp-150.),"double damage reaches this peer")
	if server:
		await create_timer(.6).timeout
		w._damage_enemy(id,99999.)
	check(await until(func():return maw.alive()<0 and maw.fate==FortKilnmaw.BEATEN),"it falls, and every peer knows it is beaten")
	check(await until(func():return w.shared.crystal>=before+8),"the hoard is shared")
	await create_timer(1.4 if server else .25).timeout
	print("NETWORK_RESULT ","SERVER" if server else "CLIENT"," ","PASS" if failures==0 else "FAIL")
	main.multiplayer.multiplayer_peer.close()
	main.multiplayer.multiplayer_peer=OfflineMultiplayerPeer.new()
	main.queue_free()
	await create_timer(.15).timeout
	quit(failures)
