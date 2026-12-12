extends SceneTree

var failures:=0

func _initialize()->void:run.call_deferred()

func check(ok:bool,description:String)->void:
	print(("PASS " if ok else "FAIL ")+description)
	if not ok:failures+=1

func run()->void:
	var main:Node=load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	check(not main.internet_toggle.button_pressed,"router mapping requires explicit opt-in")
	main._solo()
	var w:FortWorld=main.world
	w.autosave_enabled=false
	w.set_process(false)
	var p:=w.local_player()
	p.set_physics_process(false)
	w.pieces.starter()
	check(main.multiplayer.multiplayer_peer is OfflineMultiplayerPeer,"solo uses no network socket")
	var d:=w.director
	var fire:=w.get_node("Hearthhold/Campfire") as FortCampfire
	var good:=true
	var seen:={}
	for value in range(971,991):
		w.wave=0;w.is_night=false
		w.expedition.configure(value)
		var lane:=d.lane_base
		fire._process(.2)
		for i in 4:good=good and fire.signals[i].visible==(i==lane)
		seen[lane]=true
		var flank:=w.construction.flank()
		good=good and flank.is_finite() and FortSiegeIndicators.sector(flank)==lane
		w._advance_phase()
		var start_id:=w.next_enemy_id
		for i in 90:d.tick(.1)
		good=good and w.next_enemy_id>start_id and d.total==1470
		for id in range(start_id,w.next_enemy_id):
			var e:Dictionary=w.enemies[id]
			good=good and FortSiegeIndicators.sector(e.node.position)==lane and e.kind=="Raider" and e.max_hp==32.0
			w.recv_enemy_dead(id)
		d.active=false
	check(good and seen.size()==4,"20 seeds agree on lit tile, valid tower flank, first assault, type, health and budget")
	w.is_night=false;w.wave=0
	w.expedition.configure(8787)
	w.toggle_build_mode();w.construction.toggle_guide(p)
	var target:=w.construction.suggested
	p.position=target.move_toward(Vector3.ZERO,4.3);p.position.y=FortCastle.BASE
	w._update_preview()
	check(w.preview_valid and w.build_position.is_equal_approx(target),"guided preview is legal from normal work reach")
	w.server_action(1,"build",{"pos":target,"kind":"Watchtower","rotation":0.0})
	var project:=w.construction.nearest(p)
	check(project>=0,"can work on a newly placed tower without a dead step")
	if project>=0:
		for i in 8:
			w.clock+=.8
			w.server_action(1,"interact",{})
		var tower:Dictionary=w.defenses[project]
		check(not FortConstruction.pending(tower) and tower.node.has_node("Turret"),"guided construction finishes and retains aiming pivot")
		FortArt.set_stage(tower.node,6)
		check(tower.node.find_child("Up3",true,false).visible,"last watchtower upgrade is attached")
	w.toggle_build_mode()
	w._advance_phase()
	d.tick(3.2)
	w.recv_enemy(97000,"EmberRunner",Vector3(0,.6,-1.9),150)
	var runner:Dictionary=w.enemies[97000]
	d.elapsed=22;d.scan()
	check(d.status().begins_with("CONTACT") and d.count()==w.raid_spawned+1,"nearby runner suppresses repair call, wildlife excluded")
	var hp:=w.fort_health
	w.horde._raid_hearth(runner,runner.node)
	check(w.fort_health==hp and runner.has("swing_target"),"first contact telegraphs without instant damage")
	runner.node.position.z=-8;runner.attack=.80
	w.horde._raid_hearth(runner,runner.node)
	check(w.fort_health==hp and not runner.has("swing_target"),"leaving reach cancels the swing")
	runner.node.position.z=-1.9;runner.attack=0
	w.horde._raid_hearth(runner,runner.node)
	runner.attack=.8;w.horde._raid_hearth(runner,runner.node)
	check(w.fort_health<hp and d.first_reach==2 and d.runners==1,"delayed hit records a unique breach")
	w.recv_enemy_dead(97000);d.scan()
	check(not d.status().begins_with("BREATHER"),"no immediate regroup following a hearth hit")
	d.tick(3.2)
	check(d.status().begins_with("BREATHER"),"safe repair call follows clearance")
	var saved:=FortSave.capture(w)
	var first_side:=d.lane_base
	check(w.full_state().raid.has("summary") and not w.snapshot(false).raid.has("summary"),"reports travel in reliable snapshots only")
	check(FortSave.validate(saved)=="","mid-assault save validates")
	w._advance_phase()
	fire._process(.2)
	check(fire.scar and w.expedition.bell_side==first_side,"dawn damage marks the original approach")
	check(w.expedition.bell==FortExpedition.Bell.BROKEN,"first dawn reveals the cracked bell")
	var crystals:=w.lifetime_crystal
	p.position=w.encounters.sites[101].chest.global_position
	w.encounters.interact(1);w.encounters.interact(1)
	check(w.expedition.bell==FortExpedition.Bell.CASTING and w.lifetime_crystal==crystals+4,"caravan delivers casting and travel credit once")
	w.server_action(1,"bell",{"restore":true})
	check(w.expedition.bell==FortExpedition.Bell.CASTING,"remote claim from outside the keep is rejected")
	p.position=w.expedition.bell_anchor()
	var choice:=FortSave.capture(w)
	var wood:int=w.shared.wood
	w.server_action(1,"bell",{"restore":false});w.server_action(1,"bell",{"restore":false})
	check(w.shared.wood==wood+24 and w.expedition.bell==FortExpedition.Bell.SALVAGED,"salvage is credited only once")
	var value:=w.expedition.seed_value
	w.recv_end(false);main.retry_expedition()
	w=main.world;w.set_process(false)
	check(w.wave==0 and not w.ended and w.expedition.seed_value==value and not w.autosave_enabled,"same seed fresh retry protects prior save")
	FortSave.restore(w,choice)
	p=w.local_player();p.position=w.expedition.bell_anchor()
	w.server_action(1,"bell",{"restore":true});w.server_action(1,"bell",{"restore":false})
	check(w.expedition.bell==FortExpedition.Bell.RESTORED and w.shared.wood==wood and w.expedition.bell_visual.get_node("Restored").visible,"restored bell survives load and excludes salvage")
	w._advance_phase()
	w.director.tick(3.1)
	w.director.tick(w.director.pulse_start(1)-w.director.elapsed-7.9)
	check(w.director.warning_pulse==1 and not w.director.opening,"restored bell gives advance warning on later nights")
	w.recv_end(false);main.retry_expedition()
	w=main.world;w.set_process(false)
	FortSave.restore(w,saved)
	check(w.director.opening and w.director.first_reach==2 and w.director.runners==1 and w.director.total==1470,"midnight resume preserves pacing and breach record")
	main.queue_free()
	await process_frame;await process_frame
	print("BEACON35_RESULT ","PASS" if failures==0 else "FAIL")
	quit(failures)
