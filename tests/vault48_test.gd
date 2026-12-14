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

func travel(i:int)->void:
	w.recv_teleport(1,v.portals[i]+Vector3.BACK*3.4)
	w.clock+=2.
	v.tick(.01)

func resolve_room()->void:
	for j in 100:
		if v.s.phase!="trial":return
		var f:Dictionary=v.s.foes[0]
		p.position=B.at(f.pos+Vector2(0,1.63))
		w._resolve_hit(1,Vector3.FORWARD,p.weapon)
		v.tick(.12)
	check(false,"trial exceeded action budget")

func run()->void:
	if not "--fort-test" in OS.get_cmdline_user_args():quit(1);return
	FortSave.test_directory="res://build/perf48/save-"+str(Time.get_ticks_usec())
	FortGround.home_override=FortGround.HOME;seed(3434)
	var main:Node=load("res://scenes/main.tscn").instantiate()
	root.add_child(main);main._solo()
	w=main.world;p=w.local_player();w.autosave_enabled=false;v=w.vaults
	await step(14)
	w.set_process(false);p.set_physics_process(false)
	var legacy:=FortSave.capture(w);legacy.world.erase("vaults");legacy.build="46"
	check(FortSave.validate(legacy)=="","Fort 46 save loads without dungeon metadata")
	check(v.portals.size()==1,"first dungeon open on day one")
	await key(KEY_L)
	check(v.ui.panel.visible and w.menu_open and v.ui.selected==0,"L opens guide")
	await click(v.ui.action)
	check(not w.menu_open and v.ui.tracking==0,"track a rumor from the Hearth")
	command("call",0)
	check(v.s.phase=="idle","must visit to rally")
	travel(0);w.is_night=true;command("call",0)
	check(v.s.phase=="idle","night protection")
	w.is_night=false;command("call",0,2)
	check(v.s.phase=="idle","depth is earned")
	command("call");v.tick(39.)
	check(v.s.phase=="idle","unused invitations expire")
	w.set_hearth_level(3)
	check(v.portals.size()==3,"gates opened by Hearth expansion")
	for i in 3:
		travel(i)
		check(v.found(i) and v.near(p)==i,"discovered "+B.ROOMS[i])
		var back:=p.position
		p.health=61.
		var power:=p.weapon_power("Axe")
		var before:=int(w.shared.get("gold",0))
		await key(KEY_E)
		check(v.ui.panel.visible and v.ui.selected==i,"E focuses the correct gate")
		w.clock+=1.;await click(v.ui.action)
		check(v.s.phase=="rally","party invitation from gate button")
		w.clock+=1.;await click(v.ui.action)
		check(v.local() and not w.menu_open and not w.hud.visible and p.position.y>800,"real button enters with custom HUD")
		if not v.local():quit(1);return
		check(v.s.path.size()==2 and v.s.path[0]!=v.s.path[1],"two distinct trials")
		if i==0:
			var timer:=w.phase_time
			w._process(.05)
			check(w.phase_time==timer and not w.is_night,"battle holds daylight")
			p.set_physics_process(true)
			await step(20)
			check(p.is_on_floor() and absf(p.position.y-B.ORIGIN.y)<.1,"dwarf lands on the arena in live physics")
			var from:=p.position
			w.clock+=1.;await key(KEY_Q);await step(13)
			check(v.s.evade.has(1) and p.position.distance_to(from)>2.5,"input triggers dodge movement")
			p.set_physics_process(false)
			var expire:float=v.s.evade[1];command("dodge")
			check(v.s.evade[1]==expire,"cooldown enforced")
			var save:=FortSave.capture(w)
			var entry:Dictionary=save.characters[p.class_id]
			check(FortSave.validate(save)=="" and entry.position==back and entry.health==61. and not save.world.vaults.has("s"),"checkpoint restores original location and health")
			check(FortSave.write_slot(FortSave.SLOTS[0],w)=="" and FortSave.read_slot(FortSave.SLOTS[0]).error=="","save and reload in arena")
			save.world.vaults.ledger.active[0]=1
			check(FortSave.validate(save)!="","reject unearned equipped artifact")
		v.s.path=[i,(i+1)%3];v.trial();resolve_room()
		check(v.s.phase=="passage","first room complete")
		v.tick(3.2);resolve_room()
		check(v.s.phase=="feast","earned a blessing")
		w.clock+=1.;await key(KEY_1+i)
		check(v.s.gifts.get(1,-1)==i,"select blessing via keyboard")
		v.tick(9.1);v.tick(3.3)
		check(v.s.phase=="boss" and v.s.cast!="" and not v.s.hazards.is_empty(),"boss attacks after entrance")
		var old:=p.health
		var pos:Vector2=v.s.hazards[0][0]
		p.position=B.at(pos);p.invulnerable=0.;command("dodge")
		v.impact([1]);check(p.health==old,"well timed dodge absorbs impact")
		p.invulnerable=0.;v.tick(.75)
		v.telegraph([1])
		var shape:Array=v.s.hazards[0]
		p.position=B.at(shape[0]+Vector2.UP*maxf(0.,shape[3]+.3))
		v.impact([1])
		check(p.health<old,"standing in the marked area hurts")
		p.position=B.at(Vector2(45,22));v.constrain(p)
		check(B.flat(p.position).length()<B.LIMIT+.01 and not v.valid_move(p,back),"arena edge and movement validation")
		p.position=B.at(v.s.center+Vector2(0,8))
		var full:float=v.s.life
		w._resolve_hit(1,Vector3.BACK,"Crossbow")
		check(v.s.life==full,"shots behind you miss")
		w._resolve_hit(1,Vector3.FORWARD,"Crossbow")
		check(v.s.life<full,"aimed shot reaches boss")
		var blocks:=0
		for j in 240:
			if v.s.phase!="boss":break
			if v.s.foes.is_empty():
				p.position=B.at(v.s.center+Vector2(0,3.))
				w._resolve_hit(1,Vector3.FORWARD,p.weapon)
				if v.s.get("shield",false):
					blocks+=1
					var protected:float=v.s.life
					w._resolve_hit(1,Vector3.FORWARD,p.weapon)
					check(protected==v.s.life,"boss protected until ward break")
			else:
				p.position=B.at(v.s.foes[0].pos+Vector2(0,1.8))
				w._resolve_hit(1,Vector3.FORWARD,p.weapon)
				if v.s.finale:
					var last:float=v.s.life
					v.hit(1,0,last,Vector2.ZERO)
					check(v.s.life==last and v.s.hazards.size()==1,"final attack survives burst damage")
					p.position=B.at(v.s.haven);v.tick(4.7)
					check(v.s.united and not v.s.shield,"took shelter for the rare ingredient")
				if v.s.foes.is_empty():check(v.s.mercy>v.elapsed,"shattering final ward staggers boss")
			v.tick(.08)
		check(blocks==2 and v.s.phase=="win","defeated "+B.NAMES[i])
		v.finish(true)
		check(w.shared.get(B.RARE[i],0)>0,"received the rare material")
		check(v.ledger.wins[i]==1 and v.ledger.depth[i]==1 and v.ledger.best[i]>0 and w.shared.gold==before+B.reward(i,1).gold,"unique rewards and records")
		v.tick(9.2)
		check(v.s.phase=="idle" and w.hud.visible and p.position==back and p.health==61. and v.theatre.hall==null,"returned safely")
		if i==0:check(v.relic(p)==0 and p.weapon_power("Axe")>power,"first relic equips automatically")
		else:command("wear",i);check(v.relic(p)==i,"equip earned relic")
	var history:=FortSave.capture(w)
	check(FortSave.validate(history)=="" and history.world.vaults.ledger.relics[p.class_id]==7,"all three relics persist")
	v.ledger=B.clean();v.restore(history.world.vaults)
	check(v.ledger.wins==[1,1,1] and v.relic(p)==2,"history round trip")
	travel(0);command("call",0,2);command("start")
	check(v.local() and v.s.depth==2,"second depth available")
	p.invulnerable=0.;w._set_health(1,0.);v.tick(.1)
	check(v.s.phase=="lost","party wipe")
	v.tick(5.1)
	check(p.health>0 and v.ledger.wins[0]==1 and not v.running(),"defeat restores without payout")
	command("call");command("start");v.tick(421.)
	check(v.s.phase=="lost","timeout")
	v.tick(6.);command("call");command("start")
	await key(KEY_ESCAPE);w.clock+=1.;await click(v.ui.leave)
	check(not v.running() and p.position.y<200,"manual retreat")
	v.ui.close()
	w.add_network_player(9,{"class":1,"name":"Bruni","ready":true})
	var guest:FortPlayer=w.players[9]
	var home:=guest.position
	command("call");v.action(9,{"cmd":"join","arg":0,"run":v.s.run});command("start")
	check(v.inside(9) and v.entry.has(9),"guest joins from home")
	guest.invulnerable=0.;w._set_health(9,0.)
	for n in 3:w.clock+=1.;w._interact(1,true)
	check(guest.health>0,"revive a fallen ally in the arena")
	w.recv_remove_player(9)
	check(v.local() and v.s.crew==[1] and w.saved_characters[1].position==home,"disconnect keeps the party running and saves guest home")
	command("leave")
	check(FortSave.validate(FortSave.capture(w))=="","post-disconnect checkpoint remains valid")
	print("VAULT48_RESULT ","PASS" if failures==0 else "FAIL"," failures=",failures)
	main.queue_free();await step(3);quit(failures)
