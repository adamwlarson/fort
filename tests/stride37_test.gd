extends SceneTree
## Check the imported clips and exercise input, gait changes and mounted actions.
var failed:=0
var film:=false
var folder:=ProjectSettings.globalize_path("res://build/motion37/")
func check(ok:bool,msg:String)->void:
	if not ok:failed+=1
	print(("PASS " if ok else "FAIL ")+msg)

func _initialize()->void:run.call_deferred()

func step(ticks:int)->void:
	for tick in ticks:await physics_frame

func shot(tag:String)->void:
	if not film:return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(folder+"live_"+tag+".png")

func run()->void:
	film="--film" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless"
	if film:DirAccess.make_dir_recursive_absolute(folder)
	for id in 8:
		var actor:=FortArt.dwarf(id)
		root.add_child(actor)
		var anim:=FortPlayer.find_animation(actor)
		var valid:=anim.has_animation("Ride_Rush")
		for clip in FortPlayer.STRIDE:
			valid=valid and anim.get_animation(clip).length>=.99
		check(valid,"keeper %d has complete distance-based cycles"%id)
		actor.free()
	var main:Node=load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main._solo()
	var w:FortWorld=main.world
	w.autosave_enabled=false
	var p:=w.local_player()
	p.position=Vector3(0,.73,4.0)
	p.look_yaw=-PI/2
	p.look_pitch=-.12
	await step(28)
	check(p.animation_player.current_animation=="Idle","idle at rest")
	Input.action_press("move_forward")
	await step(18)
	var anim:=p.animation_player
	var speed:=Vector2(p.velocity.x,p.velocity.z).length()
	check(anim.current_animation=="Walk" and absf(anim.speed_scale/anim.current_animation_length*2.56-speed)<.15,"walking cadence follows real ground speed")
	Input.action_press("sprint")
	await step(12)
	check(anim.current_animation=="Run","sprint switches gait")
	Input.action_release("sprint")
	Input.action_release("move_forward")
	await step(26)
	check(anim.current_animation=="Idle","slowing to rest returns to idle")
	p.set_travel_mode(1)
	await step(22)
	var pony:AnimationPlayer=p.mount_visual.get_meta("paces")
	check(pony.current_animation=="Idle" and anim.current_animation=="Ride","rider settles at rest")
	check(p.mount_rig!=null and p.saddle_bone>=0,"horse exposes animated saddle")
	await shot("mounted")
	if film:check(w.sound.clips.has("hoof") and w.sound.clips.has("hoof_pair"),"paired hoof sounds loaded")
	p.jump_buffer=.15
	await step(22)
	check(pony.current_animation=="Leap","jump holds the tucked pose at the apex")
	await step(36)
	check(pony.current_animation=="Idle","landed mount settles to idle")
	# Isolate the animation controller from terrain so every transition is sampled.
	p.set_physics_process(false)
	var camera:=Camera3D.new()
	w.add_child(camera)
	if film:
		w.hud.hide()
		for label in w.find_children("*","Label3D",true,false):label.hide()
		camera.fov=29
		camera.current=true
		camera.position=p.position+Vector3(5.,1.78,2.9)
		camera.look_at(p.position+Vector3.UP*1.18)
	p.visual_root.rotation.y=.18
	for pair in [[1.9,"Walk"],[5.6,"Trot"],[11.1,"Gallop"]]:
		p.velocity=Vector3(0,0,pair[0])
		for i in 24:
			p._animate(1./60.)
			await physics_frame
		check(pony.current_animation==pair[1],"horse changes gait to "+str(pair[1]))
		await shot(pair[1])
	var low:=INF
	var high:=-INF
	var centered:=true
	for i in 45:
		p._animate(1./60.)
		await physics_frame
		low=minf(low,p.visual_root.position.y)
		high=maxf(high,p.visual_root.position.y)
		centered=centered and p.mount_visual.global_position.distance_to(p.position)<.001
	check(low>.57 and high<1. and high-low>.04 and centered,"rider follows the saddle, mount root stays planted")
	print("SADDLE_HEIGHT ",low,"  ",high)
	p.play_action("gather")
	await step(9)
	check(anim.current_animation=="Ride_Gather","mounted tool clip remains available")
	p.action_time=0.
	p.velocity=Vector3.ZERO
	p.set_travel_mode(0)
	p._animate(1./60.)
	check(p.visual_root.position.is_zero_approx() and p.gear_root.get_child_count()==0,"dismount restores feet to ground")
	p.equip_weapon("Crossbow")
	p.visual_root.rotation.y=0
	p.velocity=Vector3(0,0,-3.5)
	p._animate(1./60.)
	check(anim.current_animation=="March" and anim.speed_scale<0,"backpedal while aimed")
	main.queue_free()
	var finish:=Time.get_ticks_msec()
	while Time.get_ticks_msec()-finish<550:await process_frame
	print("STRIDE37_RESULT ", "PASS" if failed==0 else "FAIL")
	quit(1 if failed else 0)
