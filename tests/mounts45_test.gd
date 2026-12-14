extends SceneTree
## Exercise the same UI, input and simulation as a solo player.
var p:FortPlayer
var w:FortWorld
var failures:=0
func _initialize()->void:run.call_deferred()

func check(ok:bool,msg:String)->void:
	if not ok:failures+=1
	print("PASS " if ok else "FAILED ",msg)

func step(n:int)->void:
	for i in n:await physics_frame

func key(k:int)->void:
	var ev:=InputEventKey.new();ev.physical_keycode=k;ev.keycode=k;ev.pressed=true
	Input.parse_input_event(ev)
	await step(2)
	ev=ev.duplicate();ev.pressed=false;Input.parse_input_event(ev)
	await step(2)

func click(b:Button)->void:
	var ev:=InputEventMouseButton.new();ev.position=b.get_global_rect().get_center()
	ev.button_index=MOUSE_BUTTON_LEFT;ev.pressed=true;root.push_input(ev,true)
	ev=ev.duplicate();ev.pressed=false;root.push_input(ev,true)
	await step(2)

func choose(mode:int)->void:
	w.clock+=1.
	w.server_action(1,"travel",{"mode":mode})
	await step(2)

func reset_pos()->void:
	p.velocity=Vector3.ZERO;p.position=FortGround.on(Vector3(0,0,38),.09)
	p.target_position=p.position;p.look_yaw=PI;p.visual_root.rotation.y=0.
	await step(15)

func run()->void:
	if not "--fort-test" in OS.get_cmdline_user_args():quit(1);return
	FortGround.home_override=FortGround.HOME
	seed(3434)
	var main:Node=load("res://scenes/main.tscn").instantiate()
	root.add_child(main);main._solo()
	w=main.world;w.autosave_enabled=false;w.expedition.configure(3434)
	p=w.local_player();p.invulnerable=10000.
	var t:=w.expedition.tales
	var stable=w.hud.stable
	await reset_pos()
	await choose(4);await choose(3);await choose(5);await choose(-1);await choose(99)
	check(p.travel_mode==0,"host rejects locked and unknown travel requests")
	await key(KEY_P)
	check(stable.visible and w.menu_open,"P opens mounts")
	await click(stable.cards[1]);await click(stable.primary)
	check(w.hud.journal.open and w.hud.journal.sky_open and w.hud.journal.sky_index==0,"locked dragon leads to the first available tale")
	await key(KEY_ESCAPE)
	check(not w.menu_open,"return from journal")
	for n in 3:
		w.clock+=1.;p.position=t.marker(0,n);w._interact(1)
	check(t.done(0) and FortMounts.available(w,3) and not FortMounts.available(w,4),"first discovery unlocks Moonhart")
	await reset_pos()
	await key(KEY_P);await click(stable.cards[0]);await click(stable.primary)
	check(p.travel_mode==3 and not p.horse_shape.disabled and p.saddle_bone>=0,"button summons a seated stag with collision")
	await key(KEY_SPACE);await step(21)
	var before:=p.position.y
	Input.action_press("move_left")
	await key(KEY_SPACE)
	check(before>FortGround.height(p.position.x,p.position.z)+1. and p.velocity.y>7. and absf(p.velocity.x)>8. and not p.mount.air_jump,"midair leap redirects")
	Input.action_release("move_left");await step(9)
	var rise:=p.velocity.y
	await key(KEY_SPACE)
	check(p.velocity.y<rise,"no third jump")
	await step(75)
	await key(KEY_T)
	check(p.travel_mode==0 and p.horse_shape.disabled and p.visual_root.position==Vector3.ZERO,"T dismount restores the dwarf")
	w.set_hearth_level(3)
	t.progress={"march":99,"elder":99,"iron":99}
	check(FortMounts.available(w,4) and not FortMounts.available(w,5),"three tales earn the dragon independently of Tidefin")
	await reset_pos()
	var block:=StaticBody3D.new();var shape:=CollisionShape3D.new();var box:=BoxShape3D.new()
	box.size=Vector3(2.,.25,2.);shape.shape=box;block.add_child(shape)
	w.add_child(block);block.position=p.position+Vector3.UP*1.91
	await step(2);await choose(4)
	check(p.travel_mode==0,"low ceiling prevents mounting")
	block.queue_free();await step(3);await choose(4)
	check(p.travel_mode==4 and p.saddle_bone>=0,"dragon in open space")
	Input.action_press("jump");await step(137)
	var top:=p.position.y
	check(top>14. and top<=FortGround.height(p.position.x,p.position.z)+25. and p.mount.wind<3.,"hold Space to climb with bounded lift")
	Input.action_release("jump");Input.action_press("move_forward");await step(32)
	check(p.velocity.y>=-2.4 and p.velocity.y<0. and p.position.y>top-2.,"release for a shallow glide")
	Input.action_press("sprint");await step(25)
	check(p.velocity.y< -8. and Vector2(p.velocity.x,p.velocity.z).length()>13.,"dive accelerates traversal")
	Input.action_release("sprint");Input.action_release("move_forward")
	var lift:=p.mount.wind
	await choose(0);await choose(4)
	check(p.mount.wind<=lift+.02,"switching gear midair cannot recharge wings")
	p.position=t.marker(0,1)+Vector3.UP*12.
	p.velocity=Vector3.ZERO;p.mount.wind=.3
	await step(35)
	check(p.mount.current==0 and p.mount.wind>2. and p.position.y>t.marker(0,1).y+7.,"sky-road updraft restores lift in flight")
	await reset_pos();await step(161)
	check(p.mount.wind>=4.79,"resting on land restores lift")
	t.progress.storm=99
	await choose(5)
	check(p.travel_mode==5 and p.mount_rig!=null,"Cloud Skater unlocks Tidefin")
	var lake:=Vector3.INF
	for z in range(-193,193,3):
		for x in range(-193,193,3):
			if x*x+z*z>192*192:continue
			if FortGround.height(x,z)<FortGround.WATER-.68:lake=Vector3(x,FortGround.WATER+.21,z);break
		if lake.is_finite():break
	check(lake.is_finite(),"seeded test lake")
	if lake.is_finite():
		p.position=lake;p.velocity=Vector3.ZERO;await step(24)
		check(absf(p.position.y-FortGround.WATER-.18)<.12 and p.mount.wake>3.8,"skim above water without sinking")
		var direction:=Vector3.FORWARD
		var closest:=INF
		for n in 16:
			var heading:=Vector3.FORWARD.rotated(Vector3.UP,n*TAU/16.)
			for d in range(2,20):
				var at:=lake+heading*d
				if d<closest and FortGround.height(at.x,at.z)>FortGround.WATER+.36:
					closest=d;direction=heading;break
		p.look_yaw=atan2(-direction.x,-direction.z)
		Input.action_press("move_forward")
		await step(73)
		Input.action_release("move_forward");await step(26)
		check(not FortGround.wet(p.position.x,p.position.z) and p.mount.wake>1. and p.mount.wake<4.,"water boost carries onto land")
		await key(KEY_SPACE)
		check(p.velocity.y>4. and p.mount.surge>2.,"launch from shore")
		await step(85)
	var data:=FortSave.capture(w)
	check(FortSave.validate(data).is_empty(),"checkpoint with new companions validates")
	var saved:=FortSave.player_state(p)
	w.saved_characters[p.class_id]=saved
	p.set_travel_mode(0);FortSave.restore_player(w,p)
	check(p.travel_mode==5,"resume on earned companion")
	data.characters[p.class_id].travel_mode=33
	check(not FortSave.validate(data).is_empty(),"reject invalid travel ID in saved data")
	await choose(0)
	w.credit_crystals(20)
	for i in [1,2,0]:
		w.clock+=1.;await key(KEY_T)
		check(p.travel_mode==i,"workshop cycle %d"%i)
	print("MOUNTS_RESULT ","PASS" if failures==0 else "FAIL"," ",failures)
	main.queue_free();await process_frame;quit(failures)
