extends SceneTree
## Live expansion and cache anchors. Optional --shoot after -- saves the four locations.
const Wilds:=preload("res://scripts/fort_wilds.gd")
var w:FortWorld
var camera:Camera3D
var fails:=0
var out:=""
func _initialize()->void:run.call_deferred()

func check(success:bool,what:String)->void:
	if not success:fails+=1
	print(("PASS " if success else "FAIL ")+what)

func shot(id:int,tag:String,offset:Vector3,goal:Vector3)->void:
	var hero:Node3D=w.frontier.get_node("OuterMarchTier%d/%s"%[2+id/2,Wilds.TITLES[id]])
	var at:=hero.global_transform
	camera.global_position=at*offset
	camera.look_at(at*goal)
	for i in 6:await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out+Wilds.NAMES[id]+tag+".png")

func capture()->void:
	out=ProjectSettings.globalize_path("res://build/wilds38/")
	DirAccess.make_dir_recursive_absolute(out)
	w.hud.hide()
	w.readability.hide()
	w.local_player().hide()
	camera=Camera3D.new()
	camera.far=2600
	camera.fov=62.
	w.add_child(camera)
	camera.current=true
	for night in [false,true]:
		w.is_night=night
		for i in 25:FortVista.update_light(w,.38,.48 if night else .29)
		for id in 4:
			await shot(id,"dusk" if night else "sun",[
				Vector3(-6,5.6,30),Vector3(7,3,24),Vector3(4,3.2,28),Vector3(-5,3.,26)][id],
				[Vector3(0,6,0),Vector3(0,8.,0),Vector3(0,9,0),Vector3(0,8.,0)][id])
			if not night:
				await shot(id,"high",Vector3(16,13,24),Vector3(0,6,0))
				await shot(id,"side",Vector3(-15,4,17),Vector3(0,6,0))

func run()->void:
	var main:Node=load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main._solo()
	w=main.world
	w.autosave_enabled=false
	w.expedition.configure(8402)
	w.encounters.unlock(1)
	await process_frame
	w.set_process(false)
	w.local_player().set_physics_process(false)
	var headless:=DisplayServer.get_name()=="headless"
	for level in [2,3]:
		w.set_hearth_level(level)
		await process_frame
		var valid:=true
		for j in 72:
			if not w.resource_nodes.has(1000+100*level+j):valid=false
		check(valid,"tier %d retains all 72 resource IDs"%level)
		var grove:=w.frontier.get_node("OuterMarchTier%d"%level)
		for id in range((level-2)*2,(level-1)*2):
			var hero:=grove.get_node_or_null(Wilds.TITLES[id]) as Node3D
			if headless:
				check(hero==null,Wilds.TITLES[id]+" is skipped on dedicated hosts")
				continue
			check(is_instance_valid(hero),Wilds.TITLES[id]+" present")
			if not hero:continue
			var lift:=4. if id==0 else 0.
			check(absf(hero.position.y-FortGround.height(hero.position.x,hero.position.z)-lift)<.02,"landmark follows its shelf")
			check(hero.find_children("*","CollisionObject3D",true,false).is_empty(),"no obstruction to combat or gathering")
			check(hero.has_node("Weather"),"local weather present")
			if id==0 or id==2:
				var gears:=hero.find_children("Gear*" if id==0 else "Astrolabe*","MeshInstance3D",true,false)
				check(gears.size()==3,"three moving parts")
				if gears.size():
					var start:Vector3=gears[0].rotation
					for k in 3:await process_frame
					check(gears[0].rotation!=start,"mechanism turns")
		if level==2:check(not w.frontier.has_node("OuterMarchTier3"),"third tier waits for upgrade")
	if not headless and "--shoot" in OS.get_cmdline_user_args():await capture()
	main.queue_free()
	var end:=Time.get_ticks_msec()+650
	while Time.get_ticks_msec()<end:await process_frame
	print("WILDS38_RESULT ", "PASS" if fails==0 else "FAIL", " failures=",fails)
	quit(1 if fails else 0)
