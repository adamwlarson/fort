extends SceneTree
## Production assets, rig contracts, menu inspection and the live action bar.
var failed:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,what:String)->void:
	print(("PASS " if ok else "FAIL ")+what)
	if not ok:failed+=1

func run()->void:
	for key in ["elder_oak","pine_tree","birch_tree"]:
		var tree:=FortArt.asset(key)
		root.add_child(tree)
		var motion:=FortPlayer.find_animation(tree)
		var canopy:=tree.find_child("Boughs*",true,false) as MeshInstance3D
		var valid:=canopy!=null and canopy.skin==null and motion!=null
		for clip in ["Idle","Hit","Destruction"]:
			valid=valid and motion.has_animation(clip)
		if valid:
			motion.play("Destruction")
			motion.seek(motion.current_animation_length*.9,true)
			valid=absf(canopy.transform.basis.y.normalized().dot(Vector3.UP))<.3
		check(valid,key+" sways and falls without skinning")
		tree.free()
	var roles:={}
	for index in 8:
		var model:=FortArt.dwarf(index)
		root.add_child(model)
		var skeleton:Skeleton3D=model.find_children("*","Skeleton3D",true,false)[0]
		var anim:=FortPlayer.find_animation(model)
		var outfit:=model.find_child("Regalia*",true,false) as MeshInstance3D
		var valid:bool=skeleton.find_bone("trailing")>=0 and skeleton.find_bone("grip.R")>=0 and outfit!=null and outfit.material_override==FortArt.kiln_paint
		for name in FortEquipment.LOOPS+FortEquipment.ONCE:
			valid=valid and anim.has_animation(name)
		anim.play("Run");anim.advance(.14)
		valid=valid and not skeleton.get_bone_pose_rotation(skeleton.find_bone("trailing")).is_equal_approx(Quaternion.IDENTITY)
		roles[model.scene_file_path]=true
		check(valid,"Keeper %d preserves clips and grip with animated regalia"%index)
		model.free()
	check(roles.size()==8,"all eight distinct keeper variants")
	for kind in FortArt.KILN_CAST:
		var model:=FortArt.make_enemy(kind)
		root.add_child(model)
		var anim:=FortPlayer.find_animation(model)
		var parts:=model.find_children("*","MeshInstance3D",true,false)
		var valid:bool=parts.size()==1 and parts[0].material_override==FortArt.kiln_paint and parts[0].mesh.get_surface_count()==1
		for clip in ["Idle","Walk","Attack","Hit","Death"]:
			valid=valid and anim.has_animation(clip)
		var skeleton:Skeleton3D=model.find_children("*","Skeleton3D",true,false)[0]
		if kind=="EmberRunner":valid=valid and skeleton.find_bone("tail2")>=0 and skeleton.find_bone("pawBL")>=0
		FortArt.animate_enemy(model,0,true,false)
		anim.advance(.33)
		check(valid and anim.current_animation=="Attack",kind+" has the new rig and an active approach to contact")
		model.free()
	var main:Node=load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var drag:=InputEventMouseMotion.new()
	drag.button_mask=MOUSE_BUTTON_MASK_LEFT
	drag.relative=Vector2(126,0)
	main._turn_character(drag)
	check(absf(main.preview_dwarf.rotation.y)>1.,"turntable drag rotates the live keeper")
	var click:=InputEventMouseButton.new()
	click.double_click=true
	main._turn_character(click)
	check(main.preview_dwarf.rotation.is_zero_approx(),"double click resets the character")
	main._solo()
	var w:FortWorld=main.world
	w.autosave_enabled=false
	w.pieces.starter()
	for i in 10:await process_frame
	var fire:FortCampfire=w.get_node("Hearthhold/Campfire")
	check(fire.signals.size()==4 and fire.rim.size()==2 and fire.heart!=null and fire.floor_inlay.get_child_count()>=5,"new fire retains four raid directions and sightline fading")
	var p:=w.local_player()
	p.ability_cooldown=3.2
	w.hud.ribbon_keys.refresh(p)
	check(w.hud.ribbon_keys.readouts[0].text.contains("3.2s"),"action strip shows remaining time")
	p.ability_cooldown=0.
	w.hud.ribbon_keys.refresh(p)
	check(w.hud.ribbon_keys.readouts[0].text.contains("READY"),"action strip resets")
	if w.kiln.running:
		w.recv_enemy(64593,"Brute",Vector3(0,.61,-4),100.)
		var e:Dictionary=w.enemies[64593]
		e.attack=1.19
		w._animate_enemies(.016)
		check(e.has("clay") and e.clay.material_override==FortArt.kiln_windup and e.smoke.size()==2,"Brute windup, two stacks and client materials")
		e.attack=.81
		w._animate_enemies(.016)
		check(e.clay.material_override==FortArt.kiln_paint,"contact clears cue")
		w.recv_enemy_dead(64593)
		await create_timer(1.35).timeout
		check(w.kiln.bursts==0,"porcelain particles released")
	main.queue_free()
	# Fixed-rate capture can run faster than the audio thread draining at shutdown.
	var shutdown:=Time.get_ticks_msec()
	while Time.get_ticks_msec()-shutdown<550:await process_frame
	print("KILN36_RESULT ", "PASS" if failed==0 else "FAIL")
	quit(1 if failed else 0)
