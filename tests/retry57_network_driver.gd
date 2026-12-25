extends SceneTree
## Host and guests lose a night twice and try it again twice. One guest drops out in between.
var failures:=0
var main:Node
func _initialize()->void:run.call_deferred()
func wait(t:float)->void:await create_timer(t).timeout
func verify(ok:bool,message:String)->void:
	print(("PASS " if ok else "FAILED ")+message)
	if not ok:failures+=1
func until(test:Callable,seconds:=20.0)->bool:
	var deadline:=Time.get_ticks_msec()+int(seconds*1000)
	while not test.call() and Time.get_ticks_msec()<deadline:await wait(.05)
	return test.call()
func argument(name:String,otherwise:String)->String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--"+name+"="):return a.get_slice("=",1)
	return otherwise
func raiders()->int:
	return main.world.enemies.values().filter(FortRaidDirector.is_raider).size()
func crew()->int:return int(argument("expected-players","3"))
## Compared by number: a freed world must not be captured by a waiting test.
func moved_on(old:int)->bool:
	return is_instance_valid(main.world) and main.world.get_instance_id()!=old and not main.world.ended and main.world.players.size()==crew()
func gathered()->bool:
	return is_instance_valid(main.world) and not main.world.ended and main.world.players.size()==crew() and main.ready_peers.size()==crew()-1 and not false in main.ready_peers.values()
func things(turn:int)->void:
	var w:FortWorld=main.world
	verify(w.wave==0 and not w.is_night and w.retry.tries==turn,"try %d starts on the day before"%turn)
	verify(w.defenses.size()==1 and w.shared.wood==321 and raiders()==0,"with the tower, the stockpile and no raiders")
	for id in w.players:
		var p:FortPlayer=w.players[id]
		if id==1:continue
		verify(p.display_name=="Guest %d"%p.class_id and int(p.carrying.get("iron",0))==p.class_id and p.weapon=="Crossbow" and p.owned_weapons.size()==2 and p.level==1+p.class_id,"%s has its name, class, level and items"%p.display_name)
		verify(Vector2(p.position.x-p.class_id*2.,p.position.z-7.).length()<1.6,"and stands where it stood at dusk")
func server()->void:
	main._host();main._start_match();var w:FortWorld=main.world
	verify(await until(gathered),"the crew is in")
	w.phase_time=500.;w.shared={"wood":321,"stone":40};w._spawn_defense("Watchtower",Vector3(16,0,2),0.,false)
	for id in w.players:
		if id==1:continue
		var p:FortPlayer=w.players[id];p.carrying={"iron":p.class_id}
		FortStats.apply(p,{"xp":0,"level":1+p.class_id,"points":0,"stats":{},"stats_revision":5})
		w.broadcast("recv_loadout",[id,PackedStringArray(["Axe","Crossbow"]),"Crossbow",p.loadout_revision+1])
		w.broadcast("recv_teleport",[id,Vector3(p.class_id*2.,FortCastle.BASE+.1,7)])
	await wait(1.)
	for turn in [1,2]:
		w._advance_phase()
		for i in 8:w._spawn_enemy("Raider",i*.7)
		await wait(.8)
		verify(raiders()>0,"the raid is here")
		# The night costs them everything they carried.
		for p in w.players.values():p.carrying={}
		w.shared.wood=0;w.broadcast("recv_remove_defense",[w.defenses.keys()[0]])
		w.fort_health=0.;w.broadcast("recv_end",[false])
		await wait(1.6)
		verify(w.retry.buttons.size()==3 and not w.retry.buttons[0].disabled,"the host has the choice")
		var old:=w.get_instance_id()
		w.retry.buttons[0].pressed.emit()
		verify(await until(func():return moved_on(old) and gathered(),35.),"everybody is back")
		if not gathered():return
		w=main.world;w.phase_time=maxf(w.phase_time,60.)
		things(turn)
		await wait(1.5)
	# The next night comes from the crew's own votes, and it works.
	w.request_action("ready")
	verify(await until(func():return w.is_night,14.),"all votes from the new day bring the night")
	verify(is_equal_approx(w.director.share,.84) and w.director.crew==crew() and w.wave==1,"a raid for the whole crew, 16% smaller")
	verify(await until(func():return raiders()>0,14.),"raiders come")
	await wait(4.)
	verify(w.is_night and w.director.active and not w.ended,"the night goes on")
func client()->void:
	var number:=int(argument("role","client1").trim_prefix("client"))
	main._on_class_selected(number);main.name_edit.text="Guest %d"%number
	await wait(1.);main._join()
	verify(await until(func():return is_instance_valid(main.world)),"guest joins")
	if not is_instance_valid(main.world):return
	for turn in [1,2]:
		var w:FortWorld=main.world
		verify(await until(func():return w.ended,30.),"the hearth falls for the guest as well")
		verify(w.has_node("EndScreen") and w.retry.buttons.size()==1 and w.retry.buttons[0].text=="Return to title","only the host can choose")
		var text:=""
		for label in w.get_node("EndScreen").find_children("*","Label",true,false):text+=label.text
		verify("The host is choosing" in text and "%d%% smaller"%(turn*8) in text,"the guest reads who decides and what it means")
		var old:=w.get_instance_id()
		if turn==2 and number==1:
			main._leave_game("dropped out");await wait(.9)
			main._on_class_selected(number);main.name_edit.text="Guest 1";main._join()
		verify(await until(func():return moved_on(old),40.),"the guest comes along")
		if not is_instance_valid(main.world):return
		w=main.world
		var p:=w.local_player()
		verify(w.wave==0 and not w.is_night and w.retry.tries==turn and raiders()==0 and w.defenses.size()==1 and w.shared.wood==321,"to the day before, with its tower")
		verify(p.class_id==number and p.carrying.get("iron",0)==number and p.weapon=="Crossbow" and p.level==1+number,"with its own things")
		verify(not w.has_node("EndScreen") and "%d%% smaller"%(turn*8) in w.toast_text,"told about the smaller raid")
		verify(p.camera.current and w.can_process() and w.ready_votes.is_empty(),"and in control")
	var w:FortWorld=main.world
	await wait(1.);w.request_action("ready")
	verify(await until(func():return w.is_night and w.wave==1,25.),"night one starts again")
	verify(await until(func():return raiders()>0,14.),"its raiders reach the guest")
	await wait(2.)
	verify(w.is_night and w.director.active and not w.ended,"and the night goes on")
func run()->void:
	FortHUD.test_settings_file="res://build/retry_network_%d.cfg"%OS.get_process_id()
	FortSave.test_directory="res://build/retry_network_%d"%Time.get_ticks_usec()
	main=load("res://scenes/main.tscn").instantiate();root.add_child(main);main.port_edit.value=24957
	var host:="--server" in OS.get_cmdline_user_args()
	if host:await server()
	else:await client()
	print("NETWORK_RESULT ","SERVER" if host else "CLIENT"," ","PASS" if failures==0 else "FAIL")
	main.multiplayer.multiplayer_peer.close();main.multiplayer.multiplayer_peer=OfflineMultiplayerPeer.new();main.queue_free();await wait(.1);quit(failures)
