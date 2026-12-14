extends SceneTree
## Stage reproducible frames with the normal player camera, live rigs and host actions.
const B:=preload("res://scripts/fort_kingdom_book.gd")
var w:FortWorld
var p:FortPlayer
var k
var out:="res://build/perf50/views/"
func _initialize()->void:run.call_deferred()

func shot(title:String)->void:
	for j in 11:await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(out+title+".jpg",.96)
	print("CAPTURE ",title," calls=",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)," tris=",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))

func run()->void:
	if not "--fort-test" in OS.get_cmdline_user_args():quit(1);return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):out=arg.trim_prefix("--out=")+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	FortSave.test_directory=out+"save"
	FortGround.home_override=FortGround.HOME
	seed(3434)
	var main:Node=load("res://scenes/main.tscn").instantiate()
	root.add_child(main);main._solo()
	w=main.world;w.autosave_enabled=false;w.expedition.configure(3434)
	p=w.local_player();k=w.kingdom
	w.phase_time=w.day_length()*.64;w.set_hearth_level(3)
	for j in 22:await process_frame
	w.set_process(false)
	p.set_physics_process(false)
	for item in B.PRICE:
		for name in item:w.shared[name]=2999
	Engine.max_fps=0;DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	k.ui.open();await shot("charter")
	k.ui.activate();await shot("map");k.ui.close()
	w.hud.hide();w.readability.hide()
	var camera:=Camera3D.new();camera.fov=54.;w.add_child(camera);camera.current=true
	var focus:=Vector3(-40,0,-40)
	pose(camera,focus+Vector3(12.,9.1,16.81),focus+Vector3.UP*3.68)
	print("Available ",k.available(0))
	var cells:=[Vector2i(-2,-2),Vector2i(-1,-1),Vector2i(1,-1),Vector2i(1,0),Vector2i(0,-2),Vector2i(-2,-1),Vector2i(1,-2),Vector2i(-2,0),Vector2i(-1,-2),Vector2i(2,-1),Vector2i(-1,0),Vector2i(1,0),Vector2i(2,-2),Vector2i(2,0),Vector2i(0,-1)]
	for i in cells.size():
		var id:int=i if i<12 else 1
		var q:Vector2i=cells[i]
		if k.legal(q,id)!="":q=k.available(id).front()
		w.clock+=1.;k.send("plan",id,q,0,i%2)
		if k.s.plots.size()!=i+1:push_error("Unable to place "+B.NAME[id]);quit(1);return
		var site:Dictionary=k.s.plots[i]
		print(B.NAME[id],"   ",site.cell)
		for phase in 3:
			k.work(site,1,23)
			if i==0 and phase==1:
				k.sync();FortGround.ensure(w);await shot("work")
		k.sync()
	w.vaults.deep.bank.clears=1;w.vaults.deep.bank.gear[p.class_id]=3
	for i in 3:w.vaults.ledger.wins[i]=1
	for i in 5:w.clock+=1.;k.send("honor",i)
	for i in range(1,14):w.clock+=1.;k.send("hire",i)
	for i in [3,4,5,6,8,9,12,13]:w.clock+=1.;k.send("finish",i,Vector2i.ZERO,0,1+i%6)
	FortGround.ensure(w)
	for j in 190:w.clock+=.062;k.art.animate(.062)
	pose(camera,focus+Vector3(9.4,6.2,15.84),focus+Vector3.UP*3.78)
	await shot("hall")
	pose(camera,Vector3(50,32,26),Vector3(0,3.,-21))
	await shot("kingdom")
	pose(camera,Vector3(2,18,22),Vector3(0,3,-19))
	await shot("city")
	pose(camera,Vector3(-44,23,-4),Vector3(-24,5,-33))
	await shot("highcourt")
	pose(camera,focus+Vector3(0,2.53,4.96),focus+Vector3(0,2.45,-4.75))
	await shot("gallery")
	for id in [1,2,3,6,8,9]:
		focus=B.at(k.s.plots[id])
		pose(camera,focus+Vector3(-7,4.7,13.8),focus+Vector3.UP*2.91)
		if id==8:pose(camera,focus+Vector3(-11,9,25),focus+Vector3.UP*8.81)
		await shot(B.KINDS[id])
	for entry in [[1,12,"citizen"],[3,4,"trophy"],[2,1,"train"],[4,1,"armor"]]:
		k.ui.open(entry[0],entry[1]);await shot(entry[2]);k.ui.close()
	pose(camera,Vector3(48,29,20),Vector3(1,3.,-22))
	w.is_night=true
	for j in 76:w._update_lighting(.13);k.art.animate(.13)
	await shot("night")
	pose(camera,Vector3(-39,10.,-20),Vector3(-29,3.,-40))
	await shot("festival")
	w.is_night=false
	for j in 66:w._update_lighting(.13);k.art.animate(.13)
	p.camera.current=true;p.set_physics_process(true)
	w.recv_teleport(1,B.pole(k.s.plots[k.index(9)]));w.clock+=1.;k.send("ride");w.clock+=3.;k.tick(.2)
	await shot("ride")
	w.clock+=7.;k.tick(.1)
	await shot("mine")
	camera.current=true;camera.environment=p.camera.environment;camera.far=132.
	pose(camera,B.MINE+Vector3(11,8,18),B.MINE+Vector3(-4,3,-3))
	await shot("auralis")
	k.depart(1)
	main.queue_free();await process_frame;await process_frame;quit()

func pose(cam:Camera3D,pos:Vector3,focus:Vector3)->void:
	cam.position=pos;cam.look_at(focus)
