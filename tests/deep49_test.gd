extends SceneTree
## End-to-end gate, party, arena, reward and checkpoint coverage.
var p:FortPlayer
var w:FortWorld
var failures:=0
func _initialize()->void:run.call_deferred()

func check(ok:bool,msg:String)->void:
	if not ok:failures+=1
	print("PASS " if ok else "FAILED ",msg)

func step(n:int)->void:
	for i in n:await physics_frame

func key(k:int)->void:
	var ev:=InputEventKey.new();ev.physical_keycode=k;ev.keycode=k;ev.pressed=true
	Input.parse_input_event(ev)
	await step(2)
	ev=ev.duplicate();ev.pressed=false;Input.parse_input_event(ev)
	await step(2)

func click(b:Button)->void:
	var ev:=InputEventMouseButton.new();ev.position=b.get_global_rect().get_center()
	ev.button_index=MOUSE_BUTTON_LEFT;ev.pressed=true;root.push_input(ev,true)
	ev=ev.duplicate();ev.pressed=false;root.push_input(ev,true)
	await step(2)

const B:=preload("res://scripts/fort_vault_book.gd")
var v:FortVaults

func command(cmd:String,arg:=0,depth:=1)->void:
	w.clock+=1.
	v.send(cmd,arg,depth)

const D:=preload("res://scripts/fort_deep_book.gd")
func maps()->bool:
	for i in 512:
		var a:=D.layout(i)
		var tiles:=D.ground(a,true)
		if a!=D.layout(i) or a.spots.size()<6:return false
		if D.snap(a.end,D.ground(a,false)).distance_to(a.end)<10.:return false
		var reached:=[tiles[0]]
		for j in tiles.size():
			for tile:Rect2 in tiles:
				if tile in reached:continue
				for current:Rect2 in reached:
					if current.grow(.04).intersects(tile):reached.append(tile);break
		if reached.size()!=tiles.size():return false
		for target:Vector2 in a.spots+[a.lever,a.end,D.SPAWN]:
			if D.snap(target,tiles)!=target:return false
	return true

func run()->void:
	if not "--fort-test" in OS.get_cmdline_user_args():quit(1);return
	FortSave.test_directory="res://build/perf49/save-"+str(Time.get_ticks_usec())
	FortGround.home_override=FortGround.HOME;seed(3434)
	var main:Node=load("res://scenes/main.tscn").instantiate()
	root.add_child(main);main._solo()
	w=main.world;p=w.local_player();w.autosave_enabled=false;v=w.vaults
	await step(14)
	w.set_process(false);p.set_physics_process(false)
	check(maps(),"512 seeds have connected routes, reachable seals and a gated island")
	var d:=v.deep
	var legacy:=FortSave.capture(w);legacy.build="48"
	legacy.world.vaults.erase("shaft");legacy.world.vaults.erase("deep")
	check(FortSave.validate(legacy)=="","Fort 48 saves load without bank data")
	v.restore(legacy.world.vaults)
	check(d.shaft.is_finite() and d.bank.banks==0 and d.shaft.length()<60.,"old expeditions gain a nearby lift")
	await key(KEY_L);await click(v.ui.swap)
	check(v.ui.selected==3 and v.ui.action.text=="Track the lift","L opens the lift guide")
	await click(v.ui.action)
	check(v.ui.tracking==3 and not w.menu_open,"guide points to the mine")
	command("delve")
	check(not d.active(),"remote rally refused")
	w.recv_teleport(1,d.shaft+Vector3.BACK*3.)
	var back:=p.position
	w.is_night=true;command("delve")
	check(not d.active(),"no night escape")
	w.is_night=false;command("delve",0,2)
	check(not d.active(),"rank locked until a full clear")
	p.health=63.
	await key(KEY_E);await click(v.ui.rows[2])
	check(v.ui.selected==3 and v.ui.deep.charm==2,"E focuses lift and previews the dragon")
	w.clock+=1.;await click(v.ui.action)
	check(same("rally"),"crew invitation")
	w.clock+=1.;await click(v.ui.action)
	check(same("rail") and not w.hud.visible,"crew enters on the train")
	if not v.local():quit(1);return
	var gold:int=w.shared.get("gold",0)
	command("grab",v.s.rail_marks[0],v.s.stage)
	check(v.s.cargo==0,"no early scoring")
	v.tick(3.1);w.clock+=1.
	await key(KEY_A if v.s.rail_marks[0]==0 else KEY_D)
	command("grab",v.s.rail_marks[0],v.s.stage)
	check(v.s.cargo==4 and v.s.grab.size()==1,"one payout per timing window")
	v.tick(12.)
	check(same("trial") and v.s.room=="bells","first chamber")
	var save:=FortSave.capture(w)
	check(FortSave.validate(save)=="" and save.characters[p.class_id].position==back and save.characters[p.class_id].health==63. and not save.world.vaults.has("s") and save.world.vaults.deep.banks==0,"mid-run checkpoint keeps original position and health only")
	check(FortSave.write_slot(FortSave.SLOTS[0],w)=="" and FortSave.read_slot(FortSave.SLOTS[0]).error=="","save and reload during an expedition")
	var pit:=Vector2(10.51,10.51)
	check(not v.valid_move(p,B.at(pit)),"remote movement cannot cross a gap")
	p.position=B.at(pit);v.constrain(p)
	check(v.valid_move(p,p.position) and B.flat(p.position)!=pit,"local edge protection")
	var bad:int=(v.s.sequence[0]+1)%4
	p.position=B.at(v.s.doors[bad]);p.invulnerable=0.;w.clock+=1.;w.player_interact(p)
	check(v.s.step==0 and p.health<p.max_health,"out-of-order seal cannot advance")
	for j in v.s.sequence.size():
		p.position=B.at(v.s.doors[v.s.sequence[j]]);w.clock+=1.
		if not j:await key(KEY_E)
		else:w.player_interact(p)
	check(same("route") and v.s.cargo>4 and int(w.shared.get("gold",0))==gold,"clear yields only unbanked treasure")
	var old:int=v.s.stage
	command("route",2,old-1)
	check(same("route"),"old vote ignored")
	p.position=B.at(v.s.map.lever);w.clock+=1.;w.player_interact(p)
	check(v.s.open and v.valid_move(p,B.at(v.s.map.end)),"loose stone raises the hidden bridge")
	p.position=B.at(v.s.map.end);v.tick(.1)
	check(same("trial") and v.s.hidden and v.s.foes[0].kind=="keeper","optional miniboss")
	v.hit(1,0,99999.,v.s.foes[0].pos)
	check(same("route") and v.s.keys==1 and d.bank.gear.is_empty(),"rare charm remains at risk")
	w.clock+=1.;await key(KEY_3)
	var profit:int=w.shared.gold-gold
	check(same("win") and profit==v.s.cargo and d.worn(p)==0 and d.bank.clears==0,"bank early by keyboard and auto-equip first charm")
	command("route",2,v.s.stage)
	check(d.bank.banks==1 and w.shared.gold-gold==profit,"cannot replay payout")
	v.tick(10.)
	check(not d.active() and p.position==back and p.health==63. and w.hud.visible,"return to original expedition")
	var history:=FortSave.capture(w)
	check(FortSave.validate(history)=="" and history.world.vaults.deep.gear[p.class_id]==1,"banked gear persists")
	d.bank=D.blank();v.restore(history.world.vaults)
	check(d.worn(p)==0 and d.bank.banks==1,"underground journal round trip")
	history.world.vaults.deep.worn[p.class_id]=2
	check(FortSave.validate(history)!="","reject forged charm")
	command("charm",2)
	check(d.worn(p)==0,"cannot use unearned charm")
	command("delve");command("start");v.tick(15.1)
	d.enter("treasure",true)
	for j in v.s.doors.size():
		p.position=B.at(v.s.doors[0]);w.clock+=1.;w.player_interact(p)
	check(v.s.cargo>25 and same("route"),"coffers only open in reach")
	command("route",1,v.s.stage)
	check(v.s.index==1 and v.s.hard,"new path generated")
	p.invulnerable=0.;w._set_health(1,0.);v.tick(.1)
	check(same("lost") and d.bank.banks==1 and w.shared.gold==gold+profit,"wipe forfeits only unbanked gold")
	v.tick(6.);command("delve");command("start");v.tick(2401.)
	check(same("lost"),"time limit")
	v.tick(6.)
	w.add_network_player(9,{"class":1,"name":"Bruni","ready":true})
	var guest:FortPlayer=w.players[9]
	var home:=guest.position
	command("delve");v.action(9,{"cmd":"join","arg":0,"run":v.s.run});command("start")
	v.s.index=9;d.enter("raid",false)
	v.hit(1,0,900.,v.s.center)
	check(v.s.life==v.s.max,"cinematic arrival")
	v.tick(3.7);v.sequence=1;v.telegraph([1,9])
	# The starting positions overlap some random collapse patterns. Separate
	# the initial impact from walking into an already open crack.
	p.position=B.at(Vector2.ZERO)
	guest.position=B.at(D.split(v.s.fall[0]));guest.invulnerable=0.
	var before_break:=guest.health
	v.tick(2.8)
	check(v.s.broken.size()==2,"boss destroys arena")
	var after_break:=guest.health
	check(after_break<before_break,"the initial collapse hurts a dwarf standing over the crack")
	p.invulnerable=0.;p.position=B.at(D.split(v.s.broken[0]));var hp:=p.health;v.tick(.1)
	check(p.health<hp and not D.crag(B.flat(p.position),v.s.broken),"collapse catches a dwarf on the inner ring")
	check(guest.health==after_break and not D.crag(B.flat(guest.position),v.s.broken),"the rescue cannot deal a second hit during recovery")
	v.hit(1,0,v.s.max,v.s.center)
	var amount:int=v.s.cargo
	v.hit(1,0,999.,v.s.foes[0].pos);v.hit(9,0,999.,v.s.foes[0].pos)
	check(v.s.duet and v.s.cargo==amount+18,"two dwarves breaking wards earn the harmony bonus")
	d.complete()
	command("route",2,v.s.stage)
	check(same("route"),"one dwarf cannot immediately cash out the crew")
	w.recv_remove_player(9)
	v.tick(.02)
	check(same("win") and w.saved_characters[1].position==home and d.bank.banks==2,"disconnect resolves remaining votes and saves returning guest")
	v.tick(10.)
	command("delve");command("start")
	v.s.index=19;d.enter("raid",false);v.tick(3.7)
	for i in 2:
		v.hit(1,0,v.s.max,v.s.center)
		while not v.s.foes.is_empty():v.hit(1,0,500.,v.s.foes[0].pos)
	p.position=B.at(v.s.haven);v.tick(4.7);v.hit(1,0,v.s.max,v.s.center)
	check(same("win") and d.bank.clears==1 and d.bank.level==1 and v.s.united,"Orrox banks automatically and unlocks a depth")
	v.tick(10.);command("charm",2)
	check(d.worn(p)==2 and FortSave.validate(FortSave.capture(w))=="","switch to earned final charm")
	command("delve",0,2);command("start")
	check(v.s.depth==2 and v.local(),"next depth opens")
	command("leave")
	check(not v.running() and p.position==back and w.hud.visible,"manual retreat releases the world")
	print("DEEP49_RESULT ","PASS" if failures==0 else "FAIL"," failures=",failures)
	main.queue_free();await step(3);quit(failures)

func same(phase:String)->bool:return v.deep.active() and v.s.phase==phase
