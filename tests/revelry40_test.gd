extends SceneTree
## The same home commands as the public UI and network path. Keep time in
## our hands so turn expiry, animation and attack interruption are repeatable.
const Social:=preload("res://scripts/fort_revelry.gd")
const Games:=preload("res://scripts/fort_revelry_games.gd")
const Band:=preload("res://scripts/fort_revelry_band.gd")
var failures:=0
var w:FortWorld
var social:Social
var p:FortPlayer

func _initialize()->void:run.call_deferred()

func check(ok:bool,message:String)->void:
	print("PASS " if ok else "FAIL ",message)
	if not ok:failures+=1

func act(cmd:String,arg:=0,fid:=0,peer:=1,page:="social")->void:
	w.clock+=.22
	w.server_action(peer,"home",{"cmd":cmd,"arg":arg,"fid":fid,"page":page})
	social.tick(.22)
	social.animate(.22)

func run()->void:
	var main:Node=load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main._solo()
	w=main.world
	w.autosave_enabled=false
	w.set_process(false)
	p=w.local_player()
	p.set_physics_process(false)
	social=w.home.social
	for kind in ["Chair","Bed","Games","Lute","Table"]:
		var item:={"kind":kind,"pos":p.position+Vector3.RIGHT,"yaw":.2,"style":1,"slot":p.class_id,"name":"Fenn","stash":{}}
		w.home.install(w.home.next_id,item)
		w.home.next_id+=1
	# Load all skeleton modifiers and allow Godot to evaluate each rig.
	for mood in ["dance","step","wave","cheer","bow","toast","sit"]:
		act(mood)
		w.clock+=.34
		social.animate(.34)
		await process_frame
		check(social.rigs.has(1) and social.rigs[1].mood==mood and not p.equipment.hand.visible,"gesture   "+mood)
	act("sit",0,1)
	check(social.rigs[1].chair and p.dwarf_visual.position.y>0.,"chair aligns hips to the raised cushion")
	act("rest",0,2,1,"house")
	check(social.rigs[1].mood=="rest" and p.dwarf_visual.basis.y.dot(Vector3.UP)<.02,"bed rotates the sleeper onto the duvet")
	p.position+=Vector3.RIGHT
	social.tick(.1)
	social.animate(.1)
	check(social.poses.is_empty() and p.equipment.hand.visible and p.dwarf_visual.transform==Transform3D.IDENTITY,"walking restores the weapon and upright pose")
	act("toast",0,5)
	w.clock+=3.1
	social.tick(.1)
	check(social.poses.is_empty(),"raising a glass finishes automatically")
	for voice in 3:
		act("instrument",voice,4)
		act("song")
		w.clock=ceilf(w.clock)+.01
		social.animate(.1)
		check(social.poses[1].song and social.rigs[1].held!=null,"band part   "+Band.NAMES[voice])
		act("note",7,4)
		check(not social.poses[1].song and social.strikes[1].note==7 and Band.synth(voice).get_length()>.3,"manual play takes over the part")
		act("note",95,4)
		check(social.strikes[1].note==7,"reject invalid key")
		await process_frame
	var ui:=w.hud.house
	ui.station(4)
	var key:=InputEventKey.new()
	key.physical_keycode=KEY_3
	key.pressed=true
	w.clock+=.2
	ui.handle(key)
	check(social.strikes[1].note==2 and ui.music_keys(),"pressing 3 plays F sharp at the instrument stand")
	ui.close_panel()
	p.action_time=.5
	social.tick(.1)
	social.animate(.1)
	check(social.poses.is_empty() and social.rigs.is_empty(),"actions interrupt music")
	p.action_time=0.
	act("cards",0,1)
	check(social.games.tables.is_empty(),"a chair cannot deal cards")
	social.games.rng.seed=2341
	ui.station(3)
	w.clock+=.2
	ui.press(0)
	var tab:Dictionary=social.games.tables[3]
	check(tab.stage=="play" and ui.felt.visible and ui.felt.table.token==tab.token,"solo Cinder Dice opens the live felt against the house")
	for turn in 6:
		if tab.stage!="play":break
		var token:int=tab.seats[1].token
		act("draw",token,3)
		act("draw",token,3)
		check(tab.seats[1].hand.size()==turn+1,"stale rolls rejected")
	check(tab.stage=="result" and social.markers.has(3),"dice settle and the result appears on the felt")
	ui.refresh()
	await process_frame
	check(ui.felt.table.stage=="result" and ui.felt.table.seats[1].done,"round result stays visible until a rematch")
	ui.close_panel()
	check(not ui.felt.visible and not w.menu_open,"the felt closes with the tavern menu")
	check(Games._total([0,13,1,3])==18 and Games._total([0,13,12])==12,"aces switch between eleven and one")
	w.recv_player(42,{"name":"Guest","class":(p.class_id+1)%8})
	var guest:FortPlayer=w.players[42]
	guest.set_physics_process(false)
	guest.position=p.position
	act("sit",0,1)
	act("sit",0,1,42)
	check(social.poses.has(1) and not social.poses.has(42),"a chair admits only one dwarf")
	act("stop")
	act("cards",0,3)
	tab=social.games.tables[3]
	act("join",tab.token,3,42)
	act("start",tab.token,3,42)
	check(tab.stage=="wait" and tab.seats.size()==2,"only the host of this round can deal")
	social.games.rng.seed=4545
	act("start",tab.token,3)
	var snapshot:=social.state()
	check(tab.stage=="play" and tab.seats[42].hand.size()==2 and social.games.decks[3].size()==47,"two public hands and one dealer upcard")
	check(not snapshot.has("decks") and not snapshot.tables[3].has("deck") and not w.home.state(true).has("social"),"private draw order and temporary games stay out of checkpoints")
	var view:=Social.new(w)
	view.receive(snapshot)
	check(view.games.decks.is_empty() and view.menu(42,3).body==social.menu(42,3).body,"joining observers see the face-up game")
	var before:int=tab.seats[42].hand.size()
	act("draw",tab.seats[42].token,3)
	check(tab.seats[42].hand.size()==before,"another dwarf cannot choose for a guest")
	act("bank",tab.seats[42].token,3,42)
	w.clock+=41.
	social.tick(41.)
	check(tab.stage=="result" and social.games.decks.is_empty(),"timeout settles idle hands and discards the deck")
	act("dice",0,3)
	tab=social.games.tables[3]
	act("join",tab.token,3,42)
	w.recv_remove_player(42)
	w.clock+=1.
	social.tick(1.)
	check(tab.seats.size()==1,"dropouts vacate seats")
	act("start",tab.token,3)
	social.removed(3)
	check(social.games.tables.is_empty() and social.markers.is_empty(),"packing a table clears the round")
	main.queue_free()
	for i in 5:await process_frame
	print("REVELRY40_RESULT ","PASS" if failures==0 else "FAIL"," failures=",failures)
	quit(1 if failures else 0)
