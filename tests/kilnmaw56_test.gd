extends SceneTree
# Fort 56: the night three boss, its timing, its state and what it leaves behind.
var failed:=0
var world:FortWorld
func check(ok:bool,what:String)->void:
	print(("PASS " if ok else "FAIL ")+what)
	if not ok:failed+=1
func _initialize()->void:run.call_deferred()
func boss()->Dictionary:
	var id:=world.expedition.maw.alive()
	return world.enemies[id] if id>=0 else {}
func clear()->void:
	for id in world.enemies.keys():world.recv_enemy_dead(id)
	world.raiders.projectiles.clear()
## Let the fight itself run for a while; the raid stays away.
func pass_time(seconds:float)->void:
	for i in ceili(seconds*60):
		world.clock+=1/60.
		world._simulate_enemies(1/60.)
		if i%8==0:await physics_frame
func place(gap:float)->Dictionary:
	clear()
	var at:=Vector3(30,0,30)
	world.recv_teleport(1,FortGround.on(at),false)
	world.recv_enemy(910003,"Kilnmaw",FortGround.on(at+Vector3(0,0,gap)),960.,-10)
	var p:=world.local_player();p.health=p.max_health;p.invulnerable=0.
	return boss()
func run()->void:
	FortSave.test_directory="res://build/test_save_kilnmaw56"
	seed(56)
	var main:Node=load("res://scenes/main.tscn").instantiate();root.add_child(main);main._solo()
	while main.world==null or main.world.local_player()==null:await process_frame
	world=main.world;world.autosave_enabled=false
	world.set_process(false);world.set_physics_process(false)
	await create_timer(.3).timeout
	var maw:=world.expedition.maw;var p:=world.local_player();p.set_physics_process(false)
	check(not maw.due(1) and not maw.due(2) and maw.due(3) and not maw.due(4),"first comes on night three")
	world.wave=2
	check(maw.warn(),"the day before it says so")
	world.wave=3;world.is_night=true;clear();world.director.start()
	var full:=FortBalance.budget(3,1,1)*world.director.power
	check(absf(world.director.total-full*.8)<2,"the raid is a fifth smaller that night")
	maw.night_start();maw.night_start()
	check(world.enemies.values().filter(func(e):return e.kind=="Kilnmaw").size()==1,"one Kilnmaw, however often night starts")
	var e:=boss()
	check(FortSiegeIndicators.sector(e.node.position)==world.director.lanes()[0],"it walks in on the announced side")
	check(is_equal_approx(e.max_hp,960.),"alone it has 960 health")
	check(e.anim!=null and FortKilnmaw.CLIPS.all(func(c):return e.anim.has_animation(c)),"every clip it calls for exists")
	# Slam: warned, then lands on whoever stayed.
	e=place(3.2);e.maw_next=0.
	await pass_time(.05)
	check(e.get("maw","")=="slam","up close it slams")
	await pass_time(FortKilnmaw.SLAM_AT-.2)
	check(p.health==p.max_health,"nothing lands during the warning")
	await pass_time(.3)
	check(p.health<p.max_health and p.health>=p.max_health-31,"standing in it costs 30")
	e=place(3.2);e.maw_next=0.;await pass_time(.05)
	world.recv_teleport(1,FortGround.on(Vector3(30,0,20)),false);await pass_time(1.5)
	check(p.health==p.max_health,"walking out of the ring is safe")
	# Charge.
	e=place(8.);e.maw_next=0.;await pass_time(.05)
	check(e.get("maw","")=="wind","from further off it charges")
	var from:Vector3=e.node.position
	await pass_time(FortKilnmaw.WIND-.1)
	check(e.node.position.distance_to(from)<.3 and p.health==p.max_health,"it stands still while the lane shows")
	await pass_time(1.1)
	check(p.health<=p.max_health-27 and p.health>p.max_health-60,"the charge hits once")
	check(e.get("maw","")!="stagger","a charge that connects does not open the furnace")
	e=place(8.);e.maw_next=0.;await pass_time(.1)
	world.recv_teleport(1,FortGround.on(Vector3(36,0,30)),false);await pass_time(2.6)
	check(p.health==p.max_health and FortKilnmaw.exposed(e),"sidestepped, it staggers with the furnace open")
	var hp:float=e.hp
	world._damage_enemy(910003,50.);check(is_equal_approx(hp-e.hp,100.),"the open furnace takes double damage")
	await pass_time(FortKilnmaw.STAGGER);hp=e.hp
	check(not FortKilnmaw.exposed(e),"the furnace shuts again")
	world._damage_enemy(910003,50.);check(is_equal_approx(hp-e.hp,50.),"and then damage is ordinary")
	# Coals.
	e=place(9.);e.maw_next=0.;e.maw_last="wind";await pass_time(1.)
	check(world.raiders.projectiles.size()==5,"five coals are lobbed")
	# Fury and stuns.
	e=place(12.);e.maw_next=1e9;e.hp=400.;await pass_time(.05)
	check(e.get("maw","")=="roar" and e.maw_fury,"below half health it roars")
	e.stun=3.;await pass_time(.05);check(e.stun==0.,"it cannot be stun-locked")
	# Dawn: it runs, and that is saved.
	maw.dawn();await process_frame
	check(boss().is_empty() and maw.fate==FortKilnmaw.ESCAPED and maw.due(4) and not maw.due(10),"it flees at dawn and returns, but not on a Colossus night")
	var state:=world.expedition.state();maw.fate=0;state.revision=int(state.revision)+1;world.expedition.receive(state)
	check(maw.fate==FortKilnmaw.ESCAPED,"its fate travels with the expedition")
	state.erase("maw");state.revision=int(state.revision)+1;world.expedition.receive(state)
	check(maw.fate==FortKilnmaw.UNMET,"an older save simply has not met it")
	maw.fate=FortKilnmaw.ESCAPED;world.wave=4;maw.night_start()
	check(is_equal_approx(boss().max_hp,720.),"it comes back with three quarters of its health")
	# Reward.
	var crystal:int=world.shared.crystal;var bosses:int=world.expedition.bosses_defeated
	world.fort_health=world.fort_max_health*.5
	world._damage_enemy(maw.alive(),9999.)
	check(maw.fate==FortKilnmaw.BEATEN and boss().is_empty() and not maw.due(5),"beaten, it never returns")
	check(world.shared.crystal==crystal+8 and is_equal_approx(world.fort_health,world.fort_max_health*.75),"eight crystal and a quarter of the hearth")
	check(world.expedition.bosses_defeated==bosses,"Colossus rewards stay with the Colossus")
	# Telegraphed blows land with the damage.
	for kind in FortWorld.CUE:
		var cue:Array=FortWorld.CUE[kind];clear()
		world.recv_enemy(77,kind,FortGround.on(Vector3(30,0,36)),500.,-10)
		var big:Dictionary=world.enemies[77];big.attack=cue[0];big.anim.play("Attack")
		while big.attack>cue[1]:
			big.attack-=1/60.;big.anim.advance(world._stroke(big,1/60.))
		check(absf(big.anim.current_animation_position-float(cue[2]))<.05,"%s's swing arrives with its blow"%kind)
	print("KILNMAW56 ","OK" if failed==0 else "FAILED %d"%failed)
	quit(1 if failed else 0)
