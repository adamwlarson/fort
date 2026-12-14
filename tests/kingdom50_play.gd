extends SceneTree
## Fixed-step local play. Supply the starting materials and move to the front
## of each site. All construction, walking and travel use ordinary controls.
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

const B:=preload("res://scripts/fort_kingdom_book.gd")
var k
func send(cmd:String,arg:=0,cell:=Vector2i.ZERO,face:=0,dye:=0)->void:
	w.clock+=1.;k.send(cmd,arg,cell,face,dye)
func stock()->void:
	for item in B.PRICE:
		for name in item:w.shared[name]=2000
	w.shared.cinder=50
func walk(action:String,frames:int)->void:
	Input.action_press(action)
	await step(frames)
	Input.action_release(action)
	await step(16)
func construct(id:int)->void:
	p.look_yaw=0.;p.look_pitch=-.19
	await key(KEY_Y)
	if id==9:await click(k.ui.tabs[2]);await click(k.ui.rows[1])
	await click(k.ui.primary)
	await click(k.ui.primary)
	await step(26)
	check(k.index(id)>=0,"reserve "+B.NAME[id])
	if k.index(id)<0:quit(1);return
	var site:Dictionary=k.s.plots[k.index(id)]
	var sign:=B.pole(site)
	w.recv_teleport(1,sign+Vector3(.72,.13,1.06))
	await step(22)
	check(k.near(p)>=0 and "Hold E" in k.prompt(p),"build prompt reachable")
	Input.action_press("interact")
	var frames:=0
	while not k.has(id) and frames<2500:
		await physics_frame;frames+=1
	Input.action_release("interact")
	await step(26)
	print("BUILD ",B.NAME[id]," seconds=",frames/60.," pos=",p.position," plot=",site.cell)
	check(k.has(id),"ordinary held interaction completes "+B.NAME[id])
	if not k.has(id):quit(1);return
func run()->void:
	if not "--fort-test" in OS.get_cmdline_user_args():quit(1);return
	FortSave.test_directory="res://build/perf50/play-"+str(Time.get_ticks_usec())
	FortGround.home_override=FortGround.HOME;seed(3434)
	var main:Node=load("res://scenes/main.tscn").instantiate()
	root.add_child(main);main._solo()
	w=main.world;p=w.local_player();w.autosave_enabled=false;k=w.kingdom
	w.set_hearth_level(2);stock();await step(45)
	await construct(0)
	await key(KEY_E)
	check(k.ui.panel.visible and k.ui.page==3,"E by the finished sign opens the gallery")
	await click(k.ui.tabs[1]);await click(k.ui.rows[1]);await click(k.ui.primary)
	check(k.s.people.has(1),"hire Nella from the charter")
	await key(KEY_ESCAPE)
	var hall:=B.at(k.s.plots[0])
	w.recv_teleport(1,hall+Vector3(0,.12,7.44))
	await step(19)
	await walk("move_forward",165)
	print("GALLERY ",p.position-hall)
	check(p.position.z<hall.z-1. and p.position.z>hall.z-4.6,"walk through hall and stop at back wall")
	await walk("move_back",91)
	check(p.position.z>hall.z+2.,"can leave gallery")
	await construct(9)
	var station:=p.position
	await key(KEY_E);await click(k.ui.primary)
	check(k.local() and k.underway(1),"E and board at station")
	await step(514)
	check(k.local() and not k.underway(1) and p.is_on_floor(),"train delivers passenger to solid platform")
	var start:=p.position
	await walk("move_forward",52)
	check(p.position.z<start.z-2. and p.position.y>=B.MINE.y-.1,"walk on platform")
	await key(KEY_Y)
	check(k.ui.panel.visible and k.ui.page==2 and k.ui.pick==2,"mine selected on lower platform")
	await key(KEY_ESCAPE);await key(KEY_ESCAPE);await step(24)
	check(not k.local() and not w.menu_open and station.distance_to(p.position)<.5,"Esc returns to same station")
	print("KINGDOM50_PLAY_RESULT ","PASS" if failures==0 else "FAIL")
	main.queue_free();await step(4);quit(failures)
