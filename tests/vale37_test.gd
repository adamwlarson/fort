extends SceneTree
## Exercise the real horde path, movement and attack code on a clear patch east of the keep.
var w:FortWorld
var hero:FortPlayer
var failures:=0
var spot:=Vector3(32,0,0)
var rendered:=false

func _initialize()->void:run.call_deferred()
func check(ok:bool,what:String)->void:
	print(("PASS " if ok else "FAIL ")+what)
	if not ok:failures+=1

func step(frames:int)->void:
	for i in frames:
		await physics_frame
		w.clock+=1./60.
		w._simulate_enemies(1./60.)
		w._animate_enemies(1./60.)

func shot(label:String)->void:
	if not rendered:return
	await RenderingServer.frame_post_draw
	var path:=ProjectSettings.globalize_path("res://build/enemies37/")
	DirAccess.make_dir_recursive_absolute(path)
	root.get_texture().get_image().save_png(path+label+".png")

func reset()->void:
	for id in w.enemies.keys():
		w.enemies[id].node.hide()
		w.recv_enemy_dead(id)
	hero.position=FortGround.on(spot,.05)
	hero.invulnerable=0
	hero.health=hero.max_health
	w.enemy_cells.clear()
	w.horde.buckets.clear()

func run()->void:
	rendered=DisplayServer.get_name()!="headless"
	var main:Node=load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main._solo()
	w=main.world
	w.autosave_enabled=false
	w.set_process(false)
	hero=w.local_player()
	hero.set_physics_process(false)
	w.is_night=true
	w.wave=3
	for key in w.resource_nodes:
		var r:Dictionary=w.resource_nodes[key]
		if r.node.position.distance_to(spot)<15 and r.amount>0:w.recv_resource(key,0,false)
	for i in 4:await physics_frame
	w.horde.field.settle()
	reset()
	if rendered:
		var cam:=Camera3D.new()
		w.add_child(cam)
		cam.position=spot+Vector3(2.1,2.57,3.4)
		cam.look_at(spot+Vector3(0,1.05,-3.84))
		cam.current=true
		w.hud.hide()
		w.readability.hide()
		for i in 36:w._update_lighting(.1)
	check("Briarhart" not in FortBalance.pool(1) and "Gloamwing" not in FortBalance.pool(1),"first raid unchanged")
	check("Briarhart" in FortBalance.pool(2) and "Gloamwing" not in FortBalance.pool(2) and "Gloamwing" in FortBalance.pool(3),"Vale specialists enter the second and third nights")
	check(FortBalance.special_cap("Briarhart",3,1)==2 and FortBalance.special_cap("Gloamwing",3,1)==1,"solo specialist limits")
	check(w._spawn_enemy("Gloamwing",.1) and w._spawn_enemy("Briarhart",.2),"both types spawn through the raid director's entry point")
	check(FortSave.validate(FortSave.capture(w))=="","saved night accepts both kinds")
	reset()
	var from:=FortGround.on(spot+Vector3(0,0,-7.25))
	w.recv_enemy(37001,"Briarhart",from,150.)
	var hart:Dictionary=w.enemies[37001]
	await step(19)
	check(hart.get("vale_cast","")=="windup" and hart.node.position.is_equal_approx(from) and hero.health==hero.max_health,"charge gives the dwarf a stationary windup")
	if rendered:check(is_instance_valid(hart.get("vale_marker")),"charge path exists")
	var sync:=w.full_state()
	check(sync.get("vale_warnings",[]).size()==1,"a late join receives the current charge")
	FortRaidcraft.Vale.clear_marker(hart)
	FortRaidcraft.Vale.sync_warnings(w,sync.vale_warnings)
	check(hart.get("vale_alert","")=="vale_charge","joining during a windup restores its warning")
	await shot("windup")
	hero.position+=Vector3.RIGHT*3.15
	await step(87)
	check(hero.health==hero.max_health and hart.stun>0 and not hart.has("vale_cast"),"sidestep leaves the charging creature vulnerable")
	if rendered:check(not is_instance_valid(hart.get("vale_marker")),"miss clears the lane")
	reset()
	w.recv_enemy(37002,"Briarhart",from,150.)
	await step(105)
	check(is_equal_approx(hero.max_health-hero.health,29.0*FortBalance.bite(3)),"staying in the lane takes one scaled hit")
	reset()
	w.recv_enemy(37003,"Briarhart",from,150.)
	await step(6)
	hart=w.enemies[37003]
	hart.stun=.5
	await step(2)
	check(not hart.has("vale_cast") and hart.get("vale_next",0)>w.clock,"stun cancels the rush")
	reset()
	var blocker:=StaticBody3D.new()
	var block:=BoxShape3D.new()
	block.size=Vector3(5,3,.32)
	var collision:=CollisionShape3D.new()
	collision.shape=block
	blocker.add_child(collision)
	blocker.position=from.lerp(hero.position,.5)+Vector3.UP
	w.add_child(blocker)
	w.recv_enemy(37007,"Briarhart",from,150.)
	await step(4)
	check(not w.enemies[37007].has("vale_cast"),"a wall protects dwarves on the other side")
	blocker.queue_free()
	reset()
	w.recv_enemy(37004,"Gloamwing",from,150.)
	var moth:Dictionary=w.enemies[37004]
	await step(5)
	check(not moth.has("vale_cast"),"a lone moth keeps moving")
	for j in 7:
		var pos:=FortGround.on(from+Vector3((j%2*2-1)*(1.4+j*.36),0,-1.2+j*.44))
		w.recv_enemy(37100+j,"Raider",pos,150.)
		w.enemies[37100+j].stun=3.0
	await step(31)
	check(moth.get("vale_cast","")=="song","nearby allies trigger the song")
	await shot("song")
	w._damage_enemy(37004,1.0)
	check(not moth.has("vale_cast") and moth.get("vale_next",0)>w.clock,"a dwarf hit silences the singer")
	if rendered:check(not is_instance_valid(moth.get("vale_marker")),"interrupt removes song marker")
	moth.vale_next=0.0
	await step(3)
	w._damage_enemy(37004,1.0,Vector3.ZERO,"tower_damage")
	check(moth.has("vale_cast"),"automated fire does not interrupt")
	await step(94)
	var buffed:=0
	for j in 7:
		if float(w.enemies[37100+j].get("tailwind_until",0))>w.clock:buffed+=1
	check(buffed==5,"a single song affects at most five allies")
	var ally:Dictionary=w.enemies[37100]
	ally.grid=true
	w.horde._move(ally,ally.node,Vector3.FORWARD,1./60.)
	check(is_equal_approx(-ally.node.velocity.z,ally.speed*FortRaidcraft.Vale.TAILWIND),"the pulse accelerates movement")
	await shot("tailwind")
	w.clock+=4.1
	w.horde._move(ally,ally.node,Vector3.FORWARD,1./60.)
	check(is_equal_approx(-ally.node.velocity.z,ally.speed),"the same raider returns to its original pace")
	reset()
	if rendered:
		w.recv_enemy(37200,"Briarhart",FortGround.on(from+Vector3(-1,0,0)),100.)
		w.recv_enemy(37201,"Gloamwing",FortGround.on(from+Vector3(2.5,0,-.6)),100.)
		w.recv_enemy(37202,"Raider",FortGround.on(from+Vector3(3.5,0,-2)),100.)
		await step(16)
		await shot("duo")
		hero.camera.current=true
		w.hud.show()
		w.readability.show()
		w.hud.siege_indicators.refresh()
		await step(5)
		await shot("duo_hud")
	main.queue_free()
	var shutdown:=Time.get_ticks_msec()
	while Time.get_ticks_msec()-shutdown<500:await process_frame
	print("VALE37_RESULT ","PASS" if failures==0 else "FAIL")
	quit(1 if failures else 0)
