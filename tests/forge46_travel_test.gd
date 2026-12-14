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
	w.set_hearth_level(3)
	w.expedition.tales.progress={"march":99,"elder":99,"storm":99,"rime":99}
	await reset_pos()
	var base:=p.position
	equip(2)
	Input.action_press("move_forward");Input.action_press("sprint")
	await step(11)
	Input.action_release("sprint");Input.action_release("move_forward")
	check(p.blink_delay>2.5 and p.position.z-base.z>2.85,"sprint triggers Stormcaller stride")
	var wall:=Node3D.new();w.add_child(wall)
	FortArt.box_collider(wall,Vector3(6.,3.4,.25),base+Vector3(0.,1.5,2.))
	await reset_pos();p.blink_delay=0.
	Input.action_press("move_forward");Input.action_press("sprint")
	await step(15)
	Input.action_release("sprint");Input.action_release("move_forward")
	check(p.position.z<base.z+1.87 and p.position.z>base.z+.7,"a physical wall blocks the blink")
	wall.queue_free()
	equip(3)
	var lake:=Vector3.INF
	for z in range(-193,193,3):
		for x in range(-193,193,3):
			if x*x+z*z>192*192:continue
			if FortGround.height(x,z)<FortGround.WATER-.68:lake=Vector3(x,FortGround.WATER+.21,z);break
		if lake.is_finite():break
	check(lake.is_finite(),"seeded test lake")
	if lake.is_finite():
		p.position=lake;p.velocity=Vector3.ZERO;await step(24)
		check(absf(p.position.y-FortGround.WATER-.045)<.035,"Frostwalker supports a dwarf on the lake")
		var space:=InputEventKey.new();space.physical_keycode=KEY_SPACE;space.keycode=KEY_SPACE;space.pressed=true
		Input.parse_input_event(space);await step(8)
		space=space.duplicate();space.pressed=false;Input.parse_input_event(space)
		check(p.position.y>FortGround.WATER+.45,"jump off the ice")
		await step(50)
		equip(1)
		await step(29)
		check(p.position.y<FortGround.WATER-.36,"taking off the set releases the ice")
		check(p.boons.has("lantern") and is_instance_valid(p.buff_light),"Deepdelver illuminates the wearer")
	await reset_pos();equip(4)
	await choose(4)
	Input.action_press("jump");await step(63)
	Input.action_release("jump")
	check(p.position.y>base.y+9.75 and p.mount.wind>4.15,"Dragonlord climbs faster with half lift consumption")
	await choose(0)
	await reset_pos();equip(5)
	check(w.wildlife.nearest_dwarf(p.position,5.)==null,"Wildkeeper truce")
	p.mount.surge=3.
	p.mount.speed(p,.5,false)
	check(is_equal_approx(p.mount.surge,2.375),"Wildkeeper speeds up mount recovery")
	equip(0)
	check(w.wildlife.nearest_dwarf(p.position,5.)==p,"wildlife can find the dwarf again")
	print("FORGE_TRAVEL_RESULT ","PASS" if failures==0 else "FAILED ",failures)
	main.queue_free();await step(5);quit(failures)

func equip(f:int)->void:
	var b:={"rev":w.smith.book(p).rev+1,"wear":{},"owned":{}}
	for i in 4:
		var id:=f*9+i
		b.wear[i]=id;b.owned[id]=[1,0,0]
	w.smith.receive({p.class_id:b})
