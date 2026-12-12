extends SceneTree
## A neutral floor and fixed camera for checking feet, rider seating and silhouette in Godot.
func _initialize()->void:run.call_deferred()
var camera:Camera3D

func snap()->Image:
	await process_frame
	await RenderingServer.frame_post_draw
	var image:=root.get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	return image

func run()->void:
	var stage:=Node3D.new()
	root.add_child(stage)
	var env:=WorldEnvironment.new()
	env.environment=Environment.new()
	env.environment.background_mode=Environment.BG_COLOR
	env.environment.background_color=Color("#416b79")
	env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color=Color("#cadbe4")
	env.environment.ambient_light_energy=.57
	stage.add_child(env)
	for dir in [Vector3(-2,-3,-1),Vector3(.5,-.55,1.4)]:
		var light:=DirectionalLight3D.new()
		stage.add_child(light)
		light.look_at(dir)
		light.shadow_enabled=dir.x<0
		light.light_energy=1.42 if dir.x<0 else .67
		light.light_color=Color("#ffe1bf") if dir.x<0 else Color("#a5d6ff")
	stage.add_child(Visuals.box(Vector3(20,.05,20),Color("#4b666e"),Vector3(0,-.025,0)))
	var camera_node:=Camera3D.new()
	stage.add_child(camera_node)
	camera=camera_node
	camera.fov=27
	var body:=FortArt.dwarf(0)
	stage.add_child(body)
	FortEquipment.prepare(body)
	var hero:=FortPlayer.find_animation(body)
	var horse:=FortArt.make_mount(1)
	stage.add_child(horse)
	horse.position=Vector3.ZERO
	var mount:=FortPlayer.find_animation(horse)
	for i in 3:await process_frame
	var folder:=ProjectSettings.globalize_path("res://build/motion37/")
	DirAccess.make_dir_recursive_absolute(folder)
	for clip in ["Walk","Run","Ride","Gallop"]:
		var ride:bool=clip in ["Ride","Gallop"]
		horse.visible=ride
		var sheet:=Image.create(4*420,3*236,false,Image.FORMAT_RGB8)
		var current:String="Ride_Rush" if clip=="Gallop" else clip
		hero.play(current)
		hero.pause()
		if ride:
			mount.play("Gallop" if clip=="Gallop" else "Idle")
			mount.pause()
		for k in 12:
			var phase:=k/12.
			hero.seek(phase*hero.current_animation_length,true)
			body.position=Vector3.ZERO
			if ride:
				mount.seek(phase*mount.current_animation_length,true)
				var sk:Skeleton3D=horse.find_children("*","Skeleton3D",true,false)[0]
				if sk.find_bone("saddle")>=0:
					body.position=sk.get_bone_global_pose(sk.find_bone("saddle")).origin-Vector3.UP*float(FortPlayer.SEAT_OFFSETS[0])
			var view:Vector3=Vector3(3,.5,.64) if k<8 else Vector3(1.45,.6,-2.1)
			if k==0:view=Vector3(1.25,.4,2.24)
			var at:=Vector3.UP*(1.14 if ride else .78)
			camera.position=at+view.normalized()*(5.8 if ride else 3.8)
			camera.look_at(at)
			var image:=await snap()
			if k==0:image.save_png(folder+clip+".png")
			image.resize(420,236,Image.INTERPOLATE_LANCZOS)
			sheet.blit_rect(image,Rect2i(0,0,420,236),Vector2i((k%4)*420,(k/4)*236))
		sheet.save_png(folder+clip+"Sheet.png")
		print(clip," saved")
	stage.queue_free()
	await process_frame
	quit()
