extends SceneTree
## Run with the published Fort 50 executable, then 51 using the same --out directory.
func _initialize()->void:run.call_deferred()
func run()->void:
	var out:=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):out=arg.trim_prefix("--out=")
	if not "--fort-test" in OS.get_cmdline_user_args() or not out.ends_with("/briar51-fixture"):quit(1);return
	FortSave.test_directory=out
	FortGround.home_override=FortGround.HOME
	var main:Node=load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var old:Dictionary={}
	var digest:=""
	if GameData.VERSION!="50":
		digest=FileAccess.get_sha256(FortSave.path("slot1"))
		var result:=FortSave.read_slot("slot1")
		if result.error!="" or result.data.build!="50":push_error("Missing original slot");quit(1);return
		old=result.data;main.pending_save=old.duplicate(true)
	main._solo()
	var w:Node=main.world
	w.set_process(false);w.autosave_enabled=false
	var p:FortPlayer=w.local_player()
	p.set_physics_process(false)
	if GameData.VERSION=="50":
		w.set_hearth_level(2)
		w.shared.wood=158;w.shared.stone=65
		w.kingdom.send("plan",0,w.kingdom.available(0).front())
		p.position=w.encounters.sites[202].node.position+Vector3(6.,0.,6.)
		w.encounters.activate(202)
		w._damage_enemy(2003232,5.)
		if w.kingdom.s.plots.size()!=1 or FortSave.write_slot("slot1",w)!="":push_error("Fixture failed");quit(1);return
	else:
		var l=w.encounters.legion
		if w.kingdom.s!=old.world.kingdom or w.shared.wood!=old.world.shared.wood or w.expedition.seed_value!=old.world.expedition.seed:
			push_error("Changed expedition");quit(1);return
		if w.encounters.members(202).size()!=2 or l.held or l.freed or l.stormed:push_error("Changed patrol");quit(1);return
		if p.position.distance_to(l.keep().node.position+Vector3(0,0,8.4))>.4:push_error("Stuck in new walls");quit(1);return
		for id in w.encounters.members(202):w._damage_enemy(id,999.)
		w.clock+=1.;w.encounters.next_check=0;w.encounters.tick()
		if not l.stormed or w.enemies[2003232].kind!="Vargan":push_error("Cannot play campaign");quit(1);return
		if FortSave.write_slot("slot2",w)!="" or FortSave.read_slot("slot2").error!="" or digest!=FileAccess.get_sha256(FortSave.path("slot1")):
			push_error("Migration altered original slot");quit(1);return
	print("BRIAR MIGRATION PASS build=",GameData.VERSION," seed=",w.expedition.seed_value," wood=",w.shared.wood)
	main.queue_free();await process_frame;quit()
