extends SceneTree
## Fort 54: the smoother night curve and raid ceiling, graphics settings, tiled scenery, melee
## chains and falls, the raiders in fired clay, what they throw, and minerals welded ahead of time.
var failed:=0
const Kiln=preload("res://scripts/fort_kiln.gd")
func _initialize()->void:run.call_deferred()
func check(ok:bool,what:String)->void:
	print(("PASS " if ok else "FAIL ")+what)
	if not ok:failed+=1

func run()->void:
	nights();graphics();chains();raiders();minerals()
	var main:Node=load("res://scenes/main.tscn").instantiate()
	FortSave.test_directory="res://build/polish54_%d"%OS.get_process_id()
	root.add_child(main);main._solo()
	while main.world==null or main.world.local_player()==null:await process_frame
	var w:FortWorld=main.world;w.autosave_enabled=false
	scenery(w)
	await shells(w)
	await fight(w)
	await solo_saves(main)
	print("POLISH54_RESULT ","FAIL" if failed else "PASS")
	quit(1 if failed else 0)

func nights()->void:
	var steady:=true;var fair:=true;var same:=true;var worst:=0.
	for crew in range(1,GameData.MAX_PLAYERS+1):
		for hearth in [1,4,8]:
			for night in range(1,12):
				var now:=FortBalance.budget(night,hearth,crew);var next:=FortBalance.budget(night+1,hearth,crew)
				steady=steady and next>now
				worst=maxf(worst,next/float(now))
				if night>=FortBalance.SETTLED:same=same and now==FortBalance.full_budget(night,hearth,crew)
			fair=fair and FortBalance.budget(2,hearth,crew)<=FortBalance.budget(1,hearth,crew)*1.85
	check(steady,"every night is a bigger raid than the last for every crew size")
	check(fair and worst<2.05,"no night is twice the one before (largest step %.2f)"%worst)
	check(same,"from night %d the raids are as large as they were in Fort 53"%FortBalance.SETTLED)
	var held:=true;var level:=true
	for crew in range(1,9):
		for night in range(1,31):
			held=held and FortBalance.active_cap(night,crew)<=300
			if night<FortBalance.SETTLED:level=level and is_equal_approx(FortBalance.mass(night,crew),1.)
			else:level=level and absf(FortBalance.mass(night,crew)*FortBalance.active_cap(night,crew)-minf(700,FortBalance._crowd(night,crew)))<2.
	check(held,"never more than 300 raiders at once in a normal raid")
	check(level,"a smaller late crowd carries the same weight between fewer raiders")

func graphics()->void:
	var cards:={"NVIDIA GeForce RTX 5090/PCIe/SSE2":"High","NVIDIA GeForce GTX 1060 6GB/PCIe/SSE2":"High","NVIDIA GeForce MX450/PCIe/SSE2":"Medium","AMD Radeon RX 6700 XT":"High","AMD Radeon(TM) Graphics":"Low","Intel(R) UHD Graphics 770":"Low","Intel(R) Iris(R) Xe Graphics":"Low","Intel(R) Arc(TM) A750 Graphics":"High","Intel(R) Arc(TM) Graphics":"Low","Apple M2":"Medium","llvmpipe (LLVM 15.0.7, 256 bits)":"Low"}
	var right:=true
	for card in cards:
		if FortGraphics.suggested(card)!=cards[card]:right=false;print("  ",card," -> ",FortGraphics.suggested(card))
	check(right,"first run picks a preset that suits the graphics card")
	var whole:=true
	for title in FortGraphics.PRESETS:
		for key in FortGraphics.CHOICES:
			var offered:=false
			for option in FortGraphics.CHOICES[key]:offered=offered or is_equal_approx(float(option[1]),float(FortGraphics.TABLE[title][key]))
			whole=whole and offered
	check(whole,"every preset is made of choices the panel offers")
	HudStub.point("res://build/polish54_graphics_%d.cfg"%OS.get_process_id())
	FortGraphics.load_preferences()
	FortGraphics.choose("High");FortGraphics.change("grass",0);FortGraphics.shake=false
	var custom:bool=FortGraphics.preset=="Custom" and FortGraphics.save()
	FortGraphics.loaded=false;FortGraphics.shake=true;FortGraphics.choose("Low");FortGraphics.load_preferences()
	check(custom and FortGraphics.preset=="Custom" and FortGraphics.level("grass")==0 and FortGraphics.level("shadows")==2 and not FortGraphics.shake,"a custom mix is kept for next time")
	FortGraphics.change("grass",2)
	check(FortGraphics.preset=="High","matching a preset again gives its name back")
	var config:=ConfigFile.new();config.set_value("graphics","preset","Custom");config.set_value("graphics","scale","huge");config.set_value("graphics","shadows",99);config.save(FortHUD.fps_settings_path())
	FortGraphics.loaded=false;FortGraphics.load_preferences()
	check(FortGraphics.values.scale is float and FortGraphics.level("shadows")<=3,"a damaged settings file falls back safely")
	FortGraphics.choose("High");FortGraphics.shake=true
	DirAccess.remove_absolute(ProjectSettings.globalize_path(FortHUD.fps_settings_path()))
	HudStub.point("")

class HudStub:
	static func point(path:String)->void:FortHUD.test_settings_file=path

func chains()->void:
	# Fort 57 moved the chains to FortMoves and gave every melee weapon three blows.
	var p:=FortPlayer.new()
	p.weapon="Axe"
	var steps:=[]
	for i in 4:
		steps.append(FortStrike.upcoming(p,i*.6,false));FortStrike.remember(p,i*.6,steps[i])
	check(steps==["light1","light2","light3","light1"],"three quick axe swings chain and start over")
	FortStrike.remember(p,2.4,"light2")
	check(FortStrike.upcoming(p,2.4+FortStrike.rest(p,"light2")+FortMoves.GRACE+.05,false)=="light1","waiting too long starts the chain again")
	FortStrike.remember(p,4.2,"light1");p.weapon="Runeblade"
	check(FortStrike.upcoming(p,4.5,false)=="light1","changing weapon starts a new chain")
	p.free()
	check(FortMoves.damage("Axe","light3")>FortMoves.damage("Axe","light1") and FortMoves.windup("Axe","light3")>FortMoves.windup("Axe","light1"),"the third blow winds up longer and hits harder")
	var every:=true
	for index in 8:
		var model:=FortArt.dwarf(index);var anim:=FortPlayer.find_animation(model)
		for weapon in FortMoves.BLADES+FortMoves.MAULS+["Pike"]:
			for move in FortMoves.MOVES:
				var clip:=FortMoves.playable(anim,weapon,move)
				every=every and anim.has_animation(clip) and anim.get_animation(clip).length>FortMoves.CONTACT[clip]
		model.free()
	check(every,"every keeper has a clip for every move, with room after the hit")

func triangles(node:Node)->int:
	var sum:=0
	for part in node.find_children("*","MeshInstance3D",true,false):
		for s in part.mesh.get_surface_count():
			var arrays:Array=part.mesh.surface_get_arrays(s)
			sum+=(arrays[Mesh.ARRAY_INDEX].size() if arrays[Mesh.ARRAY_INDEX]!=null else arrays[Mesh.ARRAY_VERTEX].size())/3
	return sum

func raiders()->void:
	for kind in ["Prowler","Shieldguard","Hexer","Cinderlobber","FireArcher","Ashwing","Bombwing","Raider","Brute","EmberRunner"]:
		var model:=FortArt.make_enemy(kind);root.add_child(model)
		var anim:=FortPlayer.find_animation(model);var part:MeshInstance3D=model.find_children("*","MeshInstance3D",true,false)[0]
		var fine:bool=anim.has_animation("Attack_B") and anim.has_animation("Death_B") and part.material_override==FortArt.kiln_paint and Kiln.MASK_HEIGHT.has(kind)
		var first:=FortArt._attack_clip(model,anim);var last:=first;var repeats:=0;var used:={first:true}
		for i in 40:
			var next:=FortArt._attack_clip(model,anim)
			if next==last:repeats+=1
			last=next;used[next]=true
		check(fine and first=="Attack" and repeats==0 and used.size()>=2 and triangles(model)<8000,"%s: fired clay, %d triangles, %d attacks and never the same one twice running"%[kind,triangles(model),used.size()])
		if anim.has_animation("Death_C"):fine=fine and FortStrike.death(anim,Vector3.FORWARD,Vector3.BACK*15.,1)=="Death_C"
		fine=fine and FortStrike.death(anim,Vector3.FORWARD,Vector3.BACK*3.,1)=="Death" and FortStrike.death(anim,Vector3.FORWARD,Vector3.FORWARD*3.,2)=="Death_B"
		check(fine,kind+" falls the way it was struck")
		model.free()
	var missing:=[]
	for kind in FortWarmup.RAID:
		if not ResourceLoader.exists(FortWarmup.model_path(kind)):missing.append(kind)
	check(missing.is_empty(),"every raid model can be loaded ahead of the first raid "+str(missing))

func minerals()->void:
	for key in ["stone_outcrop_a","stone_outcrop_b","stone_outcrop_c","crystal_vein","iron_ore","aether_geode"]:
		var mesh:Mesh=load("res://assets/props/%s.res"%key)
		var stages:Array=mesh.get_meta("stages",[]);var last:=0;var grows:=stages.size()==6
		for stage in stages+[mesh]:
			var size:=0
			for s in stage.get_surface_count():size+=stage.surface_get_arrays(s)[Mesh.ARRAY_VERTEX].size()
			grows=grows and size>last;last=size
		check(grows and mesh.get_surface_count()==1,key+" is one piece in each of its seven mining stages")

func scenery(w:FortWorld)->void:
	var holder:=Node3D.new();w.add_child(holder)
	var poses:Array[Transform3D]=[];var rng:=RandomNumberGenerator.new();rng.seed=54
	for i in 400:poses.append(Transform3D(Basis.IDENTITY,Vector3(rng.randf_range(-90,90),0,rng.randf_range(-90,90))))
	var kept:=FortGraphics.preset
	FortGraphics.choose("Medium");FortLandscape.scatter(holder,"fern",poses)
	var parts:int=FortLandscape.asset_parts.fern.size();var planted:=0;var near:=true;var bare:=true
	for batch in holder.get_children():
		planted+=batch.multimesh.instance_count
		bare=bare and batch.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and batch.visibility_range_end>0.
		for i in batch.multimesh.instance_count:
			var at:Vector3=batch.multimesh.get_instance_transform(i).origin
			near=near and maxf(absf(at.x),absf(at.z))<=FortLandscape.SCATTER_TILE*.5+1.5
	check(planted==400*parts and holder.get_child_count()>=30*parts,"loose plants are drawn in squares and none are lost (%d in %d)"%[planted,holder.get_child_count()])
	check(near and bare,"each square holds only its own plants, without shadows on Medium")
	FortGraphics.choose("High")
	for batch in holder.get_children():FortGraphics.shade_small(batch)
	check(holder.get_children().all(func(b):return b.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_ON),"High gives them shadows")
	if FortGraphics.TABLE.has(kept):FortGraphics.choose(kept)
	holder.free()
	w.kiln.nightfall(.8,w.crowd.groups)
	var lit:float=FortArt.kiln_foe.get_shader_parameter("menace")
	var hearthfolk:Variant=FortArt.kiln_paint.get_shader_parameter("menace")
	check(is_equal_approx(lit,.8) and (hearthfolk==null or is_zero_approx(hearthfolk)),"after dark only raiders catch the firelight")
	w.kiln.nightfall(0.,w.crowd.groups)

func entered(main:Node)->void:
	var end:=Time.get_ticks_msec()+40000
	while (main.world==null or is_instance_valid(main.entry)) and Time.get_ticks_msec()<end:await process_frame

## A solo load goes through the loading curtain, which can be cancelled or clicked through twice.
func solo_saves(main:Node)->void:
	main.relay.edition=true
	var w:FortWorld=main.world;var first:=w.expedition.seed_value
	w.shared.wood=541;w.wave=3
	var kept:bool=w.save_expedition("slot1")
	w.shared.wood=99
	kept=kept and w.save_expedition("slot2")
	await main._leave_game()
	main.load_expedition("slot1",true)
	await process_frame
	main.load_expedition("slot2",true)
	await entered(main)
	check(kept and main.world!=null and main.world.expedition.seed_value==first and main.world.shared.wood==541 and main.world.wave==3,"a solo save returns whole, even if another slot is picked while it loads")
	check(main.multiplayer.multiplayer_peer is OfflineMultiplayerPeer and main.world.players.size()==1,"a solo load stays offline")
	await main._leave_game()
	main.load_expedition("slot1",true)
	for i in 4:await process_frame
	main.entry.cancelled.emit()
	while main.returning_to_menu:await process_frame
	check(main.world==null and main.pending_save.is_empty() and main.menu.visible,"cancelling a load returns to the title")
	main._enter_solo()
	await entered(main)
	check(main.world!=null and main.world.expedition.seed_value!=first and main.world.wave!=3,"a new expedition after a cancelled load starts fresh")
	main.world.autosave_enabled=false

func shells(w:FortWorld)->void:
	for kind in FortShell.ARC:
		var from:=Vector3(3,4,5);var to:=Vector3(-6,1,-4)
		check(FortShell.at(kind,from,to,0.).is_equal_approx(from) and FortShell.at(kind,from,to,1.).distance_to(to)<.001 and FortShell.body(kind).get_surface_count()==1,kind+" leaves the hand and lands on its mark")
	var shot:=FortShell.launch(w,"enemy_arrow",Vector3(0,12,0),Vector3(8,12,0),.6)
	while is_instance_valid(shot) and shot.position.x<=0.:await process_frame
	var nose:=shot.basis.z.normalized()
	check(nose.dot(Vector3.RIGHT)>.6,"an arrow flies point first")
	await create_timer(.9).timeout
	check(not is_instance_valid(shot),"a landed arrow is cleared away")

func fight(w:FortWorld)->void:
	var p:=w.local_player();p.invulnerable=1e6
	w.recv_enemy(5401,"Raider",p.position+Vector3(0,0,-1.5),60.,-1,"")
	await process_frame
	FortStrike.landed(w,p.peer_id,[5401],2)
	check(p.hold>0. and float(w.enemies[5401].get("hold",0.))>w.clock,"a landed blow holds the striker and the struck")
	var body:Node3D=w.enemies[5401].node
	w.recv_enemy_dead(5401,Vector3(0,0,-9))
	check(not w.enemies.has(5401) and is_instance_valid(body),"a fallen raider is out of the fight but still seen")
	await create_timer(1.5 if DisplayServer.get_name()=="headless" else FortStrike.REST+2.).timeout
	check(not is_instance_valid(body),"and is cleared away afterwards")
