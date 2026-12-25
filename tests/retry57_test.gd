extends SceneTree
## Fort 57: "Try the night again" brings back the whole expedition as it stood at dusk.
var failures:=0
var main:Node
var w:FortWorld
func _initialize()->void:run.call_deferred()
func check(ok:bool,message:String)->void:
	print(("PASS " if ok else "FAIL ")+message)
	if not ok:failures+=1
func hold()->void:
	w=main.world;w.set_process(false);w.local_player().set_physics_process(false)
func fall()->void:
	w.fort_health=0.;w.broadcast("recv_end",[false])
func again()->void:
	await main.try_night_again();hold()
## Every value of a that b does not repeat. The few that must change are named by the caller.
func differences(a:Variant,b:Variant,at:String,found:PackedStringArray)->void:
	if a is Dictionary and b is Dictionary:
		for key in a:
			if b.has(key):differences(a[key],b[key],at+"/"+str(key),found)
			else:found.append(at+"/"+str(key)+" is missing")
		for key in b:
			if not a.has(key):found.append(at+"/"+str(key)+" is new")
	elif a is Array and b is Array and a.size()==b.size():
		for i in a.size():differences(a[i],b[i],at+"/"+str(i),found)
	elif (a is float or a is int) and (b is float or b is int):
		if not is_equal_approx(a,b):found.append("%s %s -> %s"%[at,a,b])
	elif a is Vector3 and b is Vector3:
		if a.distance_to(b)>.02:found.append("%s %s -> %s"%[at,a,b])
	elif a!=b:found.append("%s %s -> %s"%[at,str(a).left(60),str(b).left(60)])
func run()->void:
	FortSave.test_directory="res://build/retry57_%d"%Time.get_ticks_usec()
	main=load("res://scenes/main.tscn").instantiate();root.add_child(main)
	main._solo();hold()
	check(w.retry.ready() and is_equal_approx(w.retry.mercy(),1.),"day one starts with a snapshot and the full raid")
	check([0,1,2,3,4,9].map(func(n:int):return roundi(FortRetry.easing(n)*100))==[0,8,16,24,30,30],"each try takes 8% off the raid, never more than 30%")

	# Night one: everything built during the opening day comes back.
	var p:=w.local_player()
	var spawn:=w.next_defense_id
	w._spawn_defense("Watchtower",Vector3(11,0,3),.4,false);w.defenses[spawn].hp=151.
	w.recv_resource(3,2,false);w.shared={"wood":71,"stone":33};p.carrying={"wood":9,"iron":2}
	w.ready_votes[1]=true;w.phase_time=0.;w._advance_phase()
	check(w.is_night and w.wave==1 and w.director.share==1.,"the first night comes with the whole raid")
	var budget:=w.director.total
	w.director.tick(3.1);w.director.tick(6.)
	check(not w.enemies.is_empty() or w.director.pulse>=0,"the raid is on its way")
	w.recv_remove_defense(spawn);w.shared.wood=0;p.carrying={}
	w.kingdom.ui.panel.hide();w.toggle_pause()
	check(w.menu_open,"the pause menu is open when the hearth falls")
	fall()
	check(w.ended and not w.menu_open and w.has_node("EndScreen"),"the end screen closes open menus")
	var buttons:=w.retry.buttons
	check(buttons.map(func(b:Button):return b.text)==["Try night 1 again","Restart day one","Return to title"],"three choices, the retry first")
	check(buttons[0].disabled,"a key still held from the fight cannot choose")
	await create_timer(FortRetry.SETTLE+.1).timeout
	check(not buttons[0].disabled and root.gui_get_focus_owner()==buttons[0],"then the retry has the keyboard")
	buttons[1].grab_focus();buttons[1].pressed.emit();await process_frame
	check(main.world==w and buttons[1].text=="Press again to start over","starting over asks once more")
	buttons[0].grab_focus();check(buttons[1].text=="Restart day one","moving away forgets it")
	var old:=w
	buttons[0].pressed.emit()
	while main.world==old or main.world==null:await process_frame
	hold();p=w.local_player()
	check(not is_instance_valid(old) or not old.is_inside_tree(),"the lost land is gone")
	check(w.wave==0 and not w.is_night and not w.ended and is_equal_approx(w.fort_health,1000.),"back in the day before")
	check(w.phase_time>FortRetry.DAYLIGHT-1. and w.phase_time<=FortRetry.DAYLIGHT,"with ninety seconds of light")
	check(w.defenses.has(spawn) and w.defenses[spawn].hp==151. and w.shared.wood==71 and w.shared.stone==33 and w.resource_nodes[3].amount==2,"the tower, the stockpile and a cut tree are as they were at dusk")
	check(p.carrying.get("wood",0)==9 and p.carrying.get("iron",0)==2,"and so is the pack")
	check(w.ready_votes.is_empty() and w.delayed_hits.is_empty() and w.fallen.is_empty() and not w.menu_open and not w.director.active,"no votes, blows, bodies or menus followed")
	check(w.enemies.values().filter(FortRaidDirector.is_raider).is_empty(),"no raider followed")
	check("8% smaller" in w.toast_text,"the easier raid is announced")
	w._advance_phase()
	check(w.wave==1 and w.director.total==roundi(budget*.92),"and it is 8% smaller")
	# The second and third fall.
	for turn in [2,3,4,5]:
		if turn>2:w._advance_phase()
		fall()
		check(w.retry.buttons[0].text=="Try night 1 again","offered again")
		await again()
		check(w.retry.tries==turn and w.defenses.size()==1 and w.shared.wood==71 and w.wave==0,"try %d finds the same fort"%turn)
	w._advance_phase()
	check(w.director.total==roundi(budget*.7),"the raid never shrinks by more than 30%")
	w._advance_phase()
	check(not w.is_night and w.retry.tries==0 and w.retry.helped==1 and w.retry.counted()==0,"surviving ends the mercy, and that night is not counted")

	# A rich expedition with an absent dwarf, somebody on the train and a snapshot at dusk.
	w.set_hearth_level(4);w.wave=9;w.expedition.bosses_defeated=1
	w.shared={"wood":900,"stone":800,"crystal":70,"iron":60,"aether":50,"gold":12}
	p=w.local_player();p.owned_weapons=PackedStringArray(["Axe","Crossbow","Runeblade"]);p.equip_weapon("Crossbow");p.loadout_revision=5
	p.apply_progression(2,PackedStringArray(["Ironheart"]),true,90);p.apply_weapon_levels({"Crossbow":2},4)
	FortStats.apply(p,{"rune":"","legacy_claims":0,"xp":40,"level":6,"points":2,"stats":{},"stats_revision":9})
	p.position=Vector3(3,FortCastle.BASE+.1,6);p.carrying={"wood":11,"iron":3};p.buffs={"thick":61.};p.health=0.;p.down_time=9.
	w.add_network_player(22,{"name":"Former guest","class":1});w.players[22].health=49;w.players[22].carrying={"stone":9};w.recv_remove_player(22)
	w.pets._create(1,0,Vector3(19,0,9));w.pets.next_id=2;w.pets.pets[1].cargo=4
	for i in 6:w._spawn_defense("Ballista" if i%2 else "Watchtower",Vector3(20+i*5,0,4),0.,false)
	w.kingdom.visits[1]={"pos":p.position,"mode":0,"yaw":.3,"pitch":-.2,"landed":true}
	w.expedition.event_name="Bountiful Dawn";w.phase_time=0.
	w._advance_phase()
	check(w.kingdom.visits.is_empty() and w.enemies.has(900010),"night ten calls the traveller home and brings the Colossus")
	var dusk:Dictionary=bytes_to_var(w.retry.kept)
	var giant:float=w.enemies[900010].hp
	# The night ruins it all.
	for id in w.defenses.keys():w.recv_remove_defense(id)
	w.shared={};w.expedition.boss_killed();p.apply_progression(0,PackedStringArray(),false,99);w.pets._create(2,1,Vector3(9,0,9))
	fall();await again();p=w.local_player()
	var found:=PackedStringArray();differences(dusk,FortSave.capture(w),"",found)
	print("DIFFERENCES ",found.size());for line in found:print("  ",line)
	# Counters that only order network messages, and who gets credit for a loaded building site.
	for i in range(found.size()-1,-1,-1):
		if "revision " in found[i] or "/owner_class" in found[i] or "/work_owner" in found[i] or "/work_visual_stage" in found[i]:found.remove_at(i)
	var expected:=["/saved_at","/world/time","/world/retry/tries","/characters/0/health","/characters/0/down_time","/characters/0/position"]
	check(Array(found).all(func(line:String):return expected.any(func(name:String):return line.begins_with(name))),"apart from daylight and a downed dwarf back on its feet, dusk and retry are the same expedition")
	print("DWARF ",w.phase_time," of ",w.day_length()," ",p.health," ",p.level," ",p.weapon," ",p.armor," ",p.buffs)
	check(p.health>0. and p.level==6 and p.weapon=="Crossbow" and p.armor and p.buffs.get("thick",0.)>60.,"class, level, armour, weapon and meal return")
	check(absf(w.phase_time-w.day_length()*.5)<.2,"half a day where days are longer")
	w.add_network_player(77,{"name":"Former guest","class":1})
	check(w.players[77].carrying.get("stone",0)==9,"a dwarf who had left can still come back to its things");w.recv_remove_player(77)
	w._advance_phase()
	check(w.enemies.has(900010) and is_equal_approx(w.enemies[900010].hp,giant*.92),"the Colossus returns, a little weaker")

	# In the middle of the night: save, load, lose.
	w.director.tick(3.1);w.director.tick(8.);w._spawn_enemy("Raider",1.)
	check(FortSave.write_slot("slot1",w)=="","a retried night can be saved")
	main._leave_game("test");await process_frame;await process_frame
	main.pending_save=FortSave.read_slot("slot1").data;main._solo();hold()
	check(w.is_night and w.retry.tries==1 and w.retry.helped==1 and is_equal_approx(w.director.share,.92),"a loaded night keeps its count and its raid")
	fall();await again()
	check(not w.is_night and w.wave==9 and w.retry.tries==2 and w.expedition.boss_night==0,"a night loaded halfway goes back to its day")
	check(w.enemies.values().filter(func(e:Dictionary):return FortRaidDirector.is_raider(e) or e.kind=="Colossus").is_empty() and w.defenses.size()==7,"without its raiders, with its towers")
	w._advance_phase()
	check(w.enemies.has(900010) and w.wave==10,"and the Colossus comes again")
	w._advance_phase()
	check(w.retry.counted()==8,"two of ten nights were won on another try")

	# A dungeon run. Scouts can break the hearth by day while a party is below.
	p=w.local_player();p.health=80.;p.position=w.vaults.portals[0];w.vaults.ledger.found=7
	var gate:=p.position
	w.server_action(1,"vault",{"cmd":"call","arg":0,"depth":1,"run":w.vaults.s.run});w.clock+=1.
	w.server_action(1,"vault",{"cmd":"start","arg":0,"depth":1,"run":w.vaults.s.run})
	check(w.vaults.running() and w.vaults.inside(1),"a party is in the vault")
	w.retry.keep();w.vaults.ui.open_panel() if w.vaults.ui.has_method("open_panel") else null
	fall()
	check(w.retry.buttons[0].text=="Try day 11 again","a hearth lost by day offers the day")
	await again();p=w.local_player()
	check(not w.vaults.running() and w.vaults.s.phase=="idle" and p.position.distance_to(gate)<1.5 and p.health==80.,"the diver stands at the gate again")
	check(w.wave==10 and w.retry.tries==1,"on the same day")

	# Autosaves carry on, and starting over is what it was.
	w.autosave_enabled=true;w._advance_phase();fall();await again()
	check(w.autosave_enabled,"autosaves go on after a retry")
	w._advance_phase();w._advance_phase()
	check(FortSave.read_slot("autosave").error=="" and FortSave.read_slot("autosave").data.world.retry.helped==3,"the dawn autosave remembers the count")
	w._advance_phase();fall()
	check(FortSave.read_slot("autosave").error=="" and FortSave.read_slot("autosave").data.world.wave==11,"the last dawn is safe during the end screen")
	check("saved" in str(w.retry.buttons[2].get_parent().get_child(1).text),"and the screen says so")
	main.retry_expedition();hold()
	check(w.wave==0 and w.defenses.is_empty() and not w.autosave_enabled and w.retry.tries==0 and w.retry.helped==0,"day one starts clean and leaves the autosave alone")
	var began:=Time.get_ticks_usec();w.retry.keep();print("KEEP small %.1f ms  %d bytes"%[(Time.get_ticks_usec()-began)/1000.,w.retry.kept.size()])
	main.queue_free();await create_timer(.1).timeout
	print("RETRY57_RESULT ","PASS" if failures==0 else "FAIL");quit(failures)
