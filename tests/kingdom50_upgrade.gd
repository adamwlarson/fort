extends SceneTree
## Run this external script on 48 or 49, then 50 with the same temporary --out folder.
## Only isolated fixtures, never a real expedition slot.
func _initialize()->void:run.call_deferred()
func run()->void:
	var out:=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):out=arg.trim_prefix("--out=")
	if not "--fort-test" in OS.get_cmdline_user_args() or not out.ends_with("/kingdom50-fixture"):quit(1);return
	FortSave.test_directory=out
	FortGround.home_override=FortGround.HOME
	var main:Node=load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var legacy:=GameData.VERSION in ["48","49"]
	var old:Dictionary={}
	if not legacy:
		var result:=FortSave.read_slot("slot1")
		if result.error!="" or not result.data.build in ["48","49"]:push_error("Missing original save");quit(1);return
		old=result.data
		main.pending_save=old.duplicate(true)
	main._solo()
	var world:Node=main.world
	world.set_process(false);world.autosave_enabled=false
	var p:FortPlayer=world.local_player();p.set_physics_process(false)
	if legacy:
		world.set_hearth_level(3)
		world.shared.wood=122;world.shared.stone=79
		p.position=FortHearthGrowth.workshop(world)+Vector3.RIGHT
		world.server_action(1,"smith",{"cmd":"craft","id":0,"arg":0,"fid":0,"rev":0})
		if GameData.VERSION=="49":world.vaults.deep.bank.banks=1
		world.vaults.ledger.wins[0]=1;world.vaults.ledger.depth[0]=1
		world.vaults.ledger.relics[p.class_id]=1;world.vaults.ledger.active[p.class_id]=0
		if p.boons.get("health")!=10 or FortSave.write_slot("slot1",world)!="":push_error("Legacy fixture failed");quit(1);return
	else:
		if world.expedition.seed_value!=old.world.expedition.seed or world.hearth_level!=3 or p.boons.get("health")!=10 or world.shared.wood!=old.world.shared.wood:
			push_error("Upgrade lost a character, item or world field");quit(1);return
		if world.vaults.portals.size()!=3 or world.vaults.s.phase!="idle":push_error("Missing gates");quit(1);return
		if world.vaults.relic(p)!=0 or world.vaults.ledger.depth[0]!=1 or world.vaults.portals!=old.world.vaults.portals:
			push_error("Lost Oath history");quit(1);return
		if old.build=="49" and (world.vaults.deep.bank.banks!=1 or world.vaults.deep.shaft!=old.world.vaults.shaft):push_error("Lost Underkingdom data");quit(1);return
		var kingdom:Node=world.get("kingdom")
		if not kingdom.s.plots.is_empty():push_error("Old save got a city");quit(1);return
		world.clock+=1.
		kingdom.send("plan",0,kingdom.available(0).front())
		if kingdom.s.plots.size()!=1:push_error("Old save could not build");quit(1);return
		p.position=world.vaults.deep.shaft+Vector3.BACK*2.
		world.vaults.send("delve",0);world.clock+=1.;world.vaults.send("start")
		if not world.vaults.local() or FortSave.write_slot("slot2",world)!="":push_error("Checkpoint failed");quit(1);return
		var copy:=FortSave.read_slot("slot2")
		if copy.error!="" or copy.data.characters[p.class_id].position.y>150. or copy.data.world.vaults.has("s") or copy.data.world.kingdom!=kingdom.s:
			push_error("Room leaked into save");quit(1);return
		world.clock+=1.;world.vaults.send("leave")
	print("KINGDOM MIGRATION PASS build=",GameData.VERSION," seed=",world.expedition.seed_value," helm=",p.boons.get("health")," wood=",world.shared.wood)
	main.queue_free();await process_frame;quit()
