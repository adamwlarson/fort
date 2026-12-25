extends SceneTree
# Fort 57: what moves look and sound like must never cost the server anything, never leave a raider
# or the screen changed afterwards, and never cover what the player needs to read.
var failed:=0
var w:FortWorld
var p:FortPlayer
func check(ok:bool,what:String)->void:
	print(("PASS " if ok else "FAIL ")+what)
	if not ok:failed+=1
func _initialize()->void:run.call_deferred()
func clear()->void:
	for id in w.enemies.keys():w.recv_enemy_dead(id)
func raider(id:int,kind:String,offset:Vector3,elite:="")->Dictionary:
	w.recv_enemy(id,kind,FortGround.on(p.position+offset),400.,-1,elite)
	return w.enemies[id]
func look(seconds:float)->void:
	for i in ceili(seconds*30):
		w.clock+=1/30.;FortSight.tick(w,1/30.)
func bursts()->int:
	return root.find_children("Burst*","MeshInstance3D",true,false).size()
func sight()->void:
	clear();FortSight.veils.clear();FortSight.next_look=0.
	p.camera.make_current();await process_frame
	var lens:=p.camera.global_position;var way:=(p.global_position-lens);way.y=0.
	var between:=-way.normalized()*1.1
	var near:=raider(601,"Raider",between);var twin:=raider(602,"Raider",way.normalized()*3.)
	var wild:=raider(603,"Direwolf",between*1.4)
	var worn:Material=near.clay.material_override
	look(1.)
	check(FortSight.veils.has(601) and FortSight.veils.has(603) and not FortSight.veils.has(602),"only those in the way are thinned")
	check(near.clay.material_override!=worn and twin.clay.material_override==worn,"on their own copy of the paint")
	check(absf(float(near.clay.material_override.get_shader_parameter("veil"))-FortSight.THIN)<.02,"all the way")
	for id in [601,603]:w.enemies[id].node.position=FortGround.on(p.position+way.normalized()*4.+Vector3(id-602,0,0)*2.)
	look(1.2)
	check(FortSight.veils.is_empty() and near.clay.material_override==worn,"and given back what they wore")
	check(FortSight.spare.size()>0 and FortSight.spare.size()<=16,"the copy is kept for the next one")
	near.node.position=FortGround.on(p.position+between);look(.6);w.recv_enemy_dead(601);look(1.)
	check(not FortSight.veils.has(601),"a raider that dies while thinned is let go")
	var flag:=raider(604,"Raider",lens-p.global_position-way.normalized()*.6,"Frenzied")
	var crest:Node3D=flag.node.get_node("EliteCrest");look(.4)
	check(not crest.visible,"a champion's crest is put away at the lens")
	flag.node.position=FortGround.on(p.position+way.normalized()*3.);look(.4);check(crest.visible,"and comes back")
	clear()
func run()->void:
	FortSave.test_directory="res://build/test_save_flair57";seed(57)
	var main:Node=load("res://scenes/main.tscn").instantiate();root.add_child(main);main._solo()
	while main.world==null or main.world.local_player()==null:await process_frame
	w=main.world;w.autosave_enabled=false;p=w.local_player();p.invulnerable=1e6
	await create_timer(.4).timeout
	w.set_process(false);w.set_physics_process(false);p.set_physics_process(false)
	var headless:=FortBurst.quiet()
	clear()

	# --- every move of every weapon and class
	raider(501,"Raider",Vector3(0,0,-2.));raider(502,"Brute",Vector3(.9,0,-2.2))
	for kind in ["Axe","Cleaver","Runeblade","Hammer","Greatmaul","Warpick","Pike"]:
		if not kind in p.owned_weapons:p.owned_weapons.append(kind)
		p.equip_weapon(kind)
		for move in FortMoves.MOVES:
			FortFlair.swing(w,p,move,.05,1.);FortFlair.impact(w,p,move,[501,502],p.position+Vector3(0,1,-2),1.)
			FortFlair.impact(w,p,move,[],p.position,0.)
		await process_frame
	var trade:=p.class_id
	for id in 8:
		p.class_id=id;FortFlair.swing(w,p,"signature",.05,0.);await create_timer(.08).timeout
		FortFlair.impact(w,p,"signature",[501,99999,-1],Vector3.INF,0.)
	p.class_id=trade
	for step in [0.,.5,1.,1.,-1.,-1.]:FortFlair.charging(w,p,step)
	FortFlair.dodge(w,p,Vector3.RIGHT);FortFlair.dodge(w,p,Vector3.ZERO);FortFlair.evaded(w,p)
	check(true,"every move, weapon and class runs, also on a miss and on a raider already gone")
	if headless:check(bursts()==0 and p.trail==null and not p.has_meta("aura"),"a server draws none of it")
	else:
		check(FortBurst.live<=FortBurst.LIMIT,"effects keep to their limit")
		FortFlair.swing(w,p,"signature",.5,0.);var token:=int(p.get_meta("flair_swing"))
		FortFlair.dodge(w,p,Vector3.RIGHT)
		check(int(p.get_meta("flair_swing"))!=token and p.trail.until<=0. and p.get_meta("flair_tied").is_empty(),"a dodge takes the unfinished swing with it")
	if headless:
		var trail:=FortTrail.attach(p)
		for power in [1,2,3,4,9]:trail.begin(0.,.2,power)
		check(trail.visible and trail.until>0.,"the old way to start a trail still works, at any power");trail.stop()
		check(trail.until<=0.,"and it can be stopped")

	# --- combo
	var combo:=FortCombo.of(w)
	combo.left=-9.;combo.count=0;w.menu_open=false;w.local_build_mode=false
	FortCombo.landed(w,p,"light1",[501],0.)
	check(combo.count==1 and not combo.wanted(),"one blow is not a combo")
	FortCombo.landed(w,p,"sweep",[501,502],0.)
	check(combo.count==3 and combo.title=="SWEEP" and combo.wanted(),"raiders struck are counted and the move is named")
	FortCombo.landed(w,p,"light1",[],0.)
	check(combo.count==3,"a miss neither counts nor breaks it")
	FortCombo.landed(w,p,"smash",[501],1.);check(combo.title=="FULL SMASH","a full charge has its own name")
	FortCombo.landed(w,p,"signature",[-1],0.);check(combo.count==5 and combo.title==FortMoves.SIGNATURES[p.role_id],"the finisher carries its name; a vault foe counts too")
	var tones:={};for n in [1,10,25,50]:tones[FortCombo.color_for(n)]=true
	check(tones.size()==4 and FortCombo.color_for(9)==FortCombo.color_for(1) and FortCombo.color_for(24)==FortCombo.color_for(10),"colour steps at 10, 25 and 50")
	w.menu_open=true;check(not combo.wanted(),"gone in a menu");w.menu_open=false
	w.local_build_mode=true;check(not combo.wanted(),"gone while building");w.local_build_mode=false
	combo._process(FortCombo.HOLD-.1);check(combo.count==5 and combo.left>0.,"it waits two and a half seconds")
	combo._process(.2);combo._process(FortCombo.FADE);combo._process(.01)
	check(combo.count==0 and not combo.visible,"then it is gone")
	FortCombo.landed(w,p,"light1",[501],0.);check(combo.count==1,"and starts over")
	var area:=FortCombo.PLACE.grow(14.)
	check(area.end.x<1280*.25 and area.end.y<570. and area.position.y>200.,"clear of the middle, the health and the siege panel")

	# --- the dwarf stays in view
	var eye:=Vector3(0,2.6,5.);var me:=Vector3(0,1,0)
	var see:=func(at:Vector3,boss:=false)->float:return FortSight.wanted(eye,me,at,.48,1.75,boss)
	check(see.call(Vector3(0,0,1.6))==FortSight.THIN and see.call(Vector3(0,0,1.6),true)==FortSight.THIN_BOSS,"a raider in front of the dwarf thins, a boss less")
	check(FortSight.THIN>=.25 and FortSight.THIN<=.35 and see.call(Vector3(0,1,4.8))<1.,"to about a third, and so does one at the lens")
	check(see.call(Vector3(0,0,-1.5))==1. and see.call(Vector3(2.4,0,1.6))==1. and see.call(Vector3(0,0,9.))==1. and see.call(Vector3(0,6.,2.))==1.,"behind the dwarf, beside, behind the lens or overhead stay whole")
	# Raiders have no bodies on a server; run this file with a window to check the paint itself.
	if not headless:await sight()
	clear()

	# --- sound
	for kind in ["swing","swing_heavy","swing_spin","cut","thud","quake","charge_rise","charge_ready","roll","perfect","rocket","shield_ring","bell_toll"]:
		for file in FortSound.FILES[kind]:
			var clip:AudioStream=load(FortSound.DIR+"sfx/%s.ogg"%file)
			if clip==null or clip.get_length()<.05 or clip.get_length()>6.:check(false,"sound "+file)
	for title in FortSound.ONSET:
		var clip:AudioStream=load("res://assets/audio/sfx/%s.ogg"%title)
		check(clip.get_length()>float(FortSound.ONSET[title])+.15,"%s still has its blow after the silence is skipped"%title)

	# --- warnings lie lighter over one another but are all there
	if not headless:
		var one:=FortBurst.warning(w,p.position,3.,.5);var two:=FortBurst.warning(w,p.position+Vector3.RIGHT,3.,.5)
		check(float(two.material_override.get_shader_parameter("floor_cover"))<1.,"overlapping warnings share the floor")
		check(is_instance_valid(one),"both stay")
	print("FLAIR57 ","OK" if failed==0 else "FAILED %d"%failed)
	quit(1 if failed else 0)
