extends SceneTree
## Exercise the real host loop, interaction and save paths with isolated expeditions.
var w:FortWorld
var main:Node
var p:FortPlayer
var l
var site:Dictionary
var base:Vector3
const FIRST:=2003232
var failures:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,what:String)->void:
	print("PASS " if ok else "FAILED ",what)
	if not ok:failures+=1
func step(seconds:float)->void:
	for frame in ceili(seconds*60):
		w.clock+=1./60.
		w._simulate_enemies(1./60.)
		if frame%8==0:await physics_frame
func visit()->void:
	w.clock+=.41;w.encounters.next_check=0;w.encounters.tick()
func setup(save:Dictionary={})->void:
	if main:
		main.queue_free()
		for i in 3:await process_frame
	main=load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main.pending_save=save
	main._solo()
	w=main.world;w.autosave_enabled=false;w.set_process(false)
	p=w.local_player();p.set_physics_process(false)
	if save.is_empty():w.set_hearth_level(2)
	l=w.encounters.legion;site=l.keep();base=site.node.position
	for i in 5:await physics_frame
func run()->void:
	if not "--fort-test" in OS.get_cmdline_user_args():quit(1);return
	FortSave.test_directory=OS.get_user_data_dir()+"/fort51-test-"+str(OS.get_process_id())
	FortGround.home_override=FortGround.HOME;seed(947)
	await setup()
	check(site.phase=="sleeping" and base.length()>98.,"Briarwatch appears on its existing Hearth 2 shelf")
	for kind in l.KINDS:
		var model:=FortArt.make_enemy(kind)
		var rig:=FortPlayer.find_animation(model)
		check(rig!=null and rig.has_animation("Walk") and rig.has_animation("Attack") and rig.has_animation("Death"),kind+" animated")
		model.free()
	check(FortNavigation.clear(w,base,base+Vector3(0,0,10)),"portcullis leaves a real entrance")
	check(not FortNavigation.clear(w,base+Vector3(3,0,3),base+Vector3(3,0,10)),"curtain wall blocks line of sight")
	check(not l.rescue(p),"remote rescue rejected")
	l.dawn();l.dawn();l.dawn()
	check(l.rank==2,"unopposed legion musters to cap")
	check(l.inside_cast("cross",Vector3(4.,0,4.),PI/4.) and not l.inside_cast("cross",Vector3(4.,0,0.),PI/4.),"rotated cross leaves safe quadrants")
	p.position=base+Vector3(0,0,22)
	visit()
	check(site.phase=="active" and w.encounters.members(202).size()==2,"solo patrol discovered")
	var captain:Dictionary=w.enemies[FIRST]
	var seer:Dictionary=w.enemies[FIRST+1]
	var start:Vector3=captain.node.position
	await step(1.6)
	check(captain.node.position.distance_to(start)>.55,"patrol moves before contact")
	captain.node.position=base+Vector3(0,0,2)
	seer.node.position=base
	var hp:float=seer.hp
	w._damage_enemy(FIRST+1,20.)
	check(is_equal_approx(seer.hp,hp-11.),"shield reduces damage to the seer")
	p.position=base+Vector3(0,0,5)
	await step(.43)
	check(seer.has("briar_cast") and l.art.warnings.has(FIRST+1),"seer marks an avoidable strike")
	w._damage_enemy(FIRST,999.)
	check(not seer.has("briar_cast") and seer.flee>w.clock and not l.art.warnings.has(FIRST+1),"breaking the line interrupts and routes followers")
	var stage:=FortSave.capture(w)
	check(not stage.enemies[FIRST+1].has("meshes"),"checkpoint excludes render cache")
	stage.enemies[FIRST+1].meshes=[null]
	check(FortSave.validate(stage)=="","mid-encounter checkpoint")
	var damaged:=stage.duplicate(true)
	damaged.world.encounters.sites=false
	check(FortSave.validate(damaged)!="","missing patrol records rejected")
	w._damage_enemy(FIRST+1,999.)
	p.position=site.chest.global_position
	w.encounters.interact(1)
	check(l.stormed and not l.held and w.enemies[FIRST].kind=="Vargan","chest race starts the commander instead of bypassing him")
	var boss:Dictionary=w.enemies[FIRST]
	boss.hp=boss.max_hp*.49
	await step(.05)
	check(l.rallied and w.encounters.members(202).size()==4,"unrescued scout allows a full reinforcement wave")
	l.muster()
	check(w.encounters.members(202).size()==4,"reserves arrive only once")
	p.position=Vector3.ZERO
	visit();w.clock+=31.;visit()
	check(site.phase=="sleeping" and w.encounters.members(202).is_empty(),"leaving the fortress retires the garrison")
	p.position=base+Vector3(0,0,14)
	visit()
	check(w.enemies[FIRST].kind=="Vargan" and w.encounters.members(202).size()==4,"returning restores the commander and one reinforcement wave")
	w._damage_enemy(FIRST,999.)
	check(w.enemies[FIRST+1].get("flee",0.)>w.clock,"the commander falling breaks morale")
	await setup(stage)
	check(l.rank==2 and not l.stormed and not l.freed and w.enemies.has(FIRST+1),"mid-patrol save restores correctly")
	p.position=base+Vector3(-2.45,0,1.35);p.health=60
	check("Free Mira" in w.context_prompt(p),"rescue prompt at cage")
	w.player_interact(p)
	check(l.freed and not site.cage.visible and p.health==95,"E frees the captive and heals the crew")
	check(not l.rescue(p) and p.health==95,"rescue cannot be farmed")
	w._damage_enemy(FIRST+1,999.);visit()
	boss=w.enemies[FIRST]
	boss.hp=boss.max_hp*.49
	p.position=base+Vector3(0,0,3.65)
	await step(.05)
	check(w.encounters.members(202).size()==1 and l.rallied,"rescue cuts off reinforcements")
	check(boss.get("briar_cast","")=="crown" and w.full_state().has("briar_warnings"),"late join snapshot includes telegraph")
	# The fixture freezes the player physics clock, including post-load grace.
	p.invulnerable=0.
	var checkpoint:=FortSave.capture(w)
	var health:=p.health
	p.position=base
	await step(1.81)
	check(p.health==health,"close safe ring avoids the blast")
	l.start_cast(FIRST,boss,"quake",boss.node.position)
	await step(1.61)
	check(p.health<health,"standing inside the shockwave causes damage")
	await setup(checkpoint)
	p.invulnerable=0.
	boss=w.enemies[FIRST]
	check(not boss.has("briar_cast") and not w.full_state().has("briar_warnings"),"loading drops in-flight strikes")
	p.position=base+Vector3(0,0,-.1);p.health=p.max_health
	for i in 16:
		if not w.enemies.has(FIRST):break
		w._resolve_hit(1,p.position.direction_to(boss.node.position),"Axe")
		await step(.64)
	visit()
	check(site.phase=="cleared" and p.health>0,"solo starter equipment can finish the wounded marshal")
	p.position=site.chest.global_position;w.player_interact(p)
	check(l.held and site.phase=="claimed" and "Greatmaul" in p.owned_weapons,"E claims Briarwatch and grants the crew reward")
	var iron:int=w.shared.iron
	w.encounters.interact(1);l.dawn()
	check(w.shared.iron==iron+3,"one payout plus daily iron delivery")
	p.position=Vector3.ZERO;w.wave=9;visit()
	check(site.phase=="claimed","garrison stays captured after leaving")
	check(FortSave.write_slot("slot1",w)=="","claimed save writes")
	var saved:=FortSave.read_slot("slot1")
	if saved.error!="":push_error(saved.error);quit(1);return
	await setup(saved.data)
	check(l.held and l.freed and site.phase=="claimed" and not site.cage.visible,"capture and ally survive a restart")
	var bad:Dictionary=saved.data.duplicate(true)
	bad.world.encounters.legion.rank=80
	check(FortSave.validate(bad)!="","invalid campaign state rejected")
	w.wave=4;w.is_night=true;w.phase_time=90;w.director.start()
	var d:=w.director
	d.pulse=1;d.allowance=d.packet(1)
	check(not l.packet(d,d.population(),200),"claimed fortress suppresses regular night sorties")
	w.wave=6;d.start();d.pulse=1;d.allowance=d.packet(1)
	var initial:=w.next_enemy_id
	check(l.packet(d,d.population(),200) and d.spent==102 and w.next_enemy_id==initial+4,"retaliation uses existing threat allowance")
	check(not l.packet(d,d.population(),200),"no duplicate sortie within one assault")
	var scout:Dictionary=w.enemies[initial+2]
	var partner:Dictionary=w.enemies[initial+3]
	p.position=Vector3(0,0,10);scout.node.position=Vector3(0,0,18);partner.node.position=scout.node.position
	l.direct(scout,p);l.direct(partner,p)
	check(scout.dest.x*partner.dest.x<0,"hound pair approaches opposite flanks")
	print("BLACKTHORN51_RESULT ","PASS" if failures==0 else "FAIL"," failures=",failures)
	main.queue_free();await process_frame;quit(failures)
