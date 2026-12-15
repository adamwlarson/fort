extends SceneTree
var w:FortWorld
var camera:Camera3D
var out:="res://build/perf51/"
var origin:Vector3
func _initialize()->void:run.call_deferred()
func shot(title:String,eye:Vector3,goal:Vector3)->void:
	camera.position=origin+eye;camera.look_at(origin+goal)
	for j in 11:
		w.clock+=.016;w._animate_enemies(.016)
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(out+title+".jpg",.95)
	print("CAPTURE ",title," calls=",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))

func run()->void:
	if not "--fort-test" in OS.get_cmdline_user_args():quit(1);return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	FortSave.test_directory=out+"save";FortGround.home_override=FortGround.HOME
	seed(3434)
	var main:Node=load("res://scenes/main.tscn").instantiate()
	root.add_child(main);main._solo()
	w=main.world;w.autosave_enabled=false;w.expedition.configure(3434)
	var p:=w.local_player()
	w.phase_time=w.day_length()*.64;w.set_hearth_level(2)
	var legion=w.encounters.legion
	var site:Dictionary=legion.keep()
	origin=site.node.position
	for i in 15:await process_frame
	w.set_process(false);p.set_physics_process(false);p.position=origin+Vector3(0,0,16)
	w.hud.hide();w.readability.hide();p.hide()
	camera=Camera3D.new();camera.fov=50;w.add_child(camera);camera.current=true
	legion.dawn();legion.dawn()
	w.encounters.activate(202)
	await shot("approach",Vector3(11.,8.,25.),Vector3(0,4.8,0))
	await shot("gate",Vector3(2.5,2.5,17.),Vector3(0,4.1,5.))
	await shot("captive",Vector3(-3.25,1.58,4.4),Vector3(-4.,1.33,1.35))
	for id in w.encounters.members(202):w.recv_enemy_dead(id)
	await create_timer(1.22).timeout
	for i in 4:
		w.recv_enemy(78910+i,legion.KINDS[i],origin+Vector3([-2.35,2.51,1.21,-.46][i],0,[.6,.18,1.33,-.56][i]),200.,-1202)
		w.enemies[78910+i].label.hide()
	site.label.hide()
	await shot("ranks",Vector3(0.,1.38,6.04),Vector3(0,1.62,0))
	legion.start_cast(78913,w.enemies[78913],"crown",origin)
	await shot("cast",Vector3(1.,16.2,7.1),Vector3(0,0,0))
	for i in 4:w.recv_enemy_dead(78910+i)
	w.hud.show();w.readability.show();p.show()
	camera.current=false;p.camera.current=true
	w.recv_teleport(1,origin+Vector3(0,0,2.55))
	p.look_pitch=-.42;p.look_yaw=0.;p.set_physics_process(true)
	w.encounters.tick()
	w.set_process(true)
	await create_timer(1.11).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(out+"battle.jpg",.95)
	main.queue_free()
	await process_frame
	quit()
