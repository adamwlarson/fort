extends SceneTree
## In-engine inspection from real world geometry and staged progression states.
var main:Node
var w:FortWorld
var camera:Camera3D
var folder:String
func _initialize()->void:run.call_deferred()

func shot(tag:String,eye:Vector3,target:Vector3,frames:=8)->void:
	camera.global_position=eye
	camera.look_at(target)
	for i in frames:await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(folder+tag+".png")
	print("SHOT ",tag," draws ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))

func time_of_day(night:bool,t:float)->void:
	w.is_night=night
	for i in 30:FortVista.update_light(w,.32,t)

func run()->void:
	folder=ProjectSettings.globalize_path("res://build/vale/")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--prefix="):folder+=a.trim_prefix("--prefix=")
	seed(8402)
	main=load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main._solo()
	w=main.world
	w.autosave_enabled=false
	w.expedition.configure(8402)
	w.encounters.unlock(1)
	if w.pieces.pieces.is_empty():w.pieces.starter()
	for i in 28:await process_frame
	w.set_process(false)
	var p:=w.local_player()
	p.set_physics_process(false)
	p.hide()
	w.hud.hide()
	w.readability.hide()
	camera=Camera3D.new()
	camera.far=2600
	camera.fov=62
	w.add_child(camera)
	camera.current=true
	time_of_day(false,.38)
	await shot("vale",Vector3(2,3.3,7.2),Vector3(0,2,-13))
	await shot("grove",FortGround.on(Vector3(-21,0,36),2.1),FortGround.on(Vector3(-32,0,25),2.75))
	await shot("trail",Vector3(-.3,2.3,12),Vector3(-19,2,22))
	await shot("north",Vector3(0,2.7,-12),Vector3(0,3,-45))
	await shot("keep",Vector3(18,11,21),Vector3(0,1.5,0))
	if "--forest" not in OS.get_cmdline_user_args():
		w.set_hearth_level(4)
		await shot("tier4",Vector3(2,3.3,7.2),Vector3(0,2,-13),96)
		w.set_hearth_level(8)
		var c:=w.castle
		for row in [[-1,0,"Research"],[1,0,"Merchant"],[0,-1,"Stairs"],[1,-1,"Sentry"],[-1,-1,"Gatherers"]]:
			var r:Dictionary=c.rooms["0:0:0"].duplicate(true)
			r.x=row[0];r.z=row[1];r.kind=row[2];r.level=4;r.sign=FortCastle.position(r)+Vector3(-7,0,-7)
			FortCastleClearance.apply(c,FortCastleClearance.inspect(c,r))
			c.rooms[FortCastle.key(row[0],row[1],0)]=r
		var wing:Dictionary=c.rooms["1:0:0"]
		wing.task="build";wing.complete=false;wing.work=16.;wing.total=28.;wing.funded=c.cost(wing).duplicate();wing.sign=Vector3(12,.6,0)
		c.revision+=1
		c.rebuild()
		FortGround.ensure(w)
		FortGround.ensure(w)
		await shot("work",Vector3(6,4,5),Vector3(20,1.2,0),18)
		wing.task="";wing.complete=true;wing.sign=Vector3(13,.6,-7)
		c.revision+=1
		c.rebuild()
		FortGround.ensure(w)
		await shot("wings",Vector3(30,26,42),Vector3(0,1.3,-6),105)
		await shot("hall",Vector3(16,3,-6),Vector3(20,2,4))
		await shot("vendor",Vector3(21,2.27,1.45),Vector3(20.5,1.73,4.7))
		time_of_day(true,.54)
		await shot("night",Vector3(2,3.3,7.2),Vector3(0,2,-13))
		await shot("citadel",Vector3(36,15,33),Vector3(5,2,-5))
	main.queue_free()
	await create_timer(.65).timeout
	quit()
