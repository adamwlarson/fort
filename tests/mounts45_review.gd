extends SceneTree
## Render the real mount browser and saddle poses. Never writes player saves.
var w:FortWorld
var p:FortPlayer
var cam:Camera3D
var out:="res://build/perf45/views/"
func _initialize()->void:run.call_deferred()

func shot(title:String)->void:
	for j in 8:await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(out+title+".jpg",.95)
	print("CAPTURE ",title)

func run()->void:
	if not "--fort-test" in OS.get_cmdline_user_args():quit(1);return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):out=arg.trim_prefix("--out=")+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	FortGround.home_override=FortGround.HOME
	seed(3434)
	var main:Node=load("res://scenes/main.tscn").instantiate()
	root.add_child(main);main._solo()
	w=main.world;w.autosave_enabled=false;w.expedition.configure(3434)
	p=w.local_player();p.invulnerable=10000.;p.set_physics_process(false)
	w.phase_time=w.day_length()*.64
	for j in 26:await process_frame
	var stable=w.hud.stable
	stable.toggle()
	await create_timer(.33).timeout
	await shot("locked")
	var t:=w.expedition.tales
	t.progress={"march":99,"elder":99,"storm":99}
	w.credit_crystals(23)
	for i in [3,4,5,1,2]:
		stable.choose(i)
		await shot("menu%d"%i)
	stable.close_panel()
	w.hud.hide()
	w.set_hearth_level(3)
	cam=Camera3D.new();cam.far=1900.;w.add_child(cam);cam.current=true
	cam.fov=41.
	for i in [3,4,5]:
		var at:=FortGround.on(Vector3(0,0,42),.06)
		p.position=at;p.target_position=at;p.visual_root.rotation.y=0.
		p.set_travel_mode(i);p.velocity=Vector3.ZERO
		for j in 12:p._animate(.016);await process_frame
		var focus:=at+Vector3.UP*1.22
		cam.position=focus+Vector3(4.35,.43,2.54)
		cam.look_at(focus)
		await shot("ground%d"%i)
		print("RIDE ",i," seat ",p.saddle_bone," socket ",p.visual_root.position," clips ",p.mount_visual.get_meta("paces").get_animation_list())
		var height:float=[0.,0.,0.,2.9,17.,4.5][i]
		p.position.y+=height
		p.velocity=Vector3(0,5.6,14.)
		for j in 11:p._animate(.033);await process_frame
		focus.y+=height
		cam.position=focus+(Vector3(4.36,.66,2.53) if i==3 else Vector3(4.96,1.77,4.87))
		cam.look_at(focus)
		await shot("soar%d"%i)
		p.velocity.y=-2.2
		for j in 14:p._animate(.033);await process_frame
		cam.position=focus+Vector3(.33,2.13,-7.8)
		cam.fov=63.;cam.look_at(focus)
		await shot("back%d"%i)
		cam.fov=41.
		if i==4:
			var origin:=p.position
			var previous:=cam.global_transform
			p.position=t.marker(0,1)+Vector3(0,10.,16.)
			p.visual_root.rotation.y=PI
			p.velocity=Vector3(0,-2.,-12.)
			cam.position=p.position+Vector3(0,3.7,8.33)
			cam.look_at(p.position+Vector3(0,1.,-4.));cam.fov=65.
			for j in 18:p._animate(.016);await process_frame
			await shot("current")
			p.position=origin;p.visual_root.rotation.y=0.
			cam.global_transform=previous;cam.fov=41.
		if "--bench" in OS.get_cmdline_user_args():
			var times:=PackedFloat32Array()
			var start:=Time.get_ticks_usec()
			while Time.get_ticks_usec()-start<2000000:
				var before:=Time.get_ticks_usec()
				p._animate(.016)
				await process_frame
				times.append(.001*(Time.get_ticks_usec()-before))
			times.sort()
			print("RIDE_VIEW,%d,%d,%.2f,%.2f,%.2f"%[i,times.size(),times[times.size()/2],times[int(times.size()*.95)],times[int(times.size()*.99)]])
	if "--bench" in OS.get_cmdline_user_args():
		await fly_course()
		await flight_crew()
	main.queue_free();await create_timer(.48).timeout
	quit()

func fly_course()->void:
	# Return camera control to the dwarf and drive the actual movement loop.
	w.hud.show();p.camera.current=true
	p.position=FortGround.on(Vector3(0,0,38),.12)
	p.velocity=Vector3.ZERO;p.visual_root.rotation.y=0.;p.look_yaw=PI;p.look_pitch=-.22
	p.set_travel_mode(FortMounts.DRAKE);p.set_physics_process(true)
	for j in 28:await physics_frame
	var start:=p.position
	Input.action_press("move_forward");Input.action_press("jump")
	var times:=PackedFloat32Array()
	var started:=Time.get_ticks_usec()
	var peak:=0.
	while Time.get_ticks_usec()-started<4250000:
		var before:=Time.get_ticks_usec()
		if before-started>=1940000:Input.action_release("jump")
		await process_frame
		peak=maxf(peak,p.position.y-start.y)
		times.append(.001*(Time.get_ticks_usec()-before))
	times.sort()
	print("FLIGHT samples=%d median_ms=%.2f p95_ms=%.2f p99_ms=%.2f gain_m=%.2f distance_m=%.2f"%[times.size(),times[times.size()/2],times[int(.95*times.size())],times[int(.99*times.size())],peak,FortGround.flat(start,p.position)])
	Input.action_release("move_forward");Input.action_release("jump")
	await shot("flight")
	if peak<8. or FortGround.flat(start,p.position)<30.:push_error("flight route incomplete")

func flight_crew()->void:
	# Seven additional local rigs. This measures character rendering and
	# animation with a moving camera, not latency or eight network clients.
	p.set_physics_process(false)
	for i in range(1,8):
		w.add_network_player(i+1,{"class":i,"name":"Scout "+str(i+1),"ready":true})
		w.players[i+1].set_travel_mode(FortMounts.DRAKE)
	for id in w.players:
		var rider:FortPlayer=w.players[id]
		rider.position=Vector3(0,14,48)
		rider.visual_root.rotation.y=0.;rider.target_yaw=0.
		rider.mount_visual.get_meta("paces").play("Leap")
		rider.mount_visual.get_meta("paces").seek(id*.094)
	cam.current=true;cam.fov=57.
	var times:=PackedFloat32Array()
	var started:=Time.get_ticks_usec()
	while Time.get_ticks_usec()-started<5100000:
		var before:=Time.get_ticks_usec()
		var t:float=(before-started)*.000001
		var base:=Vector3(0,16.,47.+t*13.)
		for i in 8:
			var rider:FortPlayer=w.players[i+1]
			var lane:=i%4-1.5
			rider.target_position=base+Vector3(7.2*lane+(1.65 if i>3 else -1.65),2.4*sin(1.8*t+i)+4.*floori(i/4.),-8.*floori(i/4.)-absf(lane)*2.)
			rider.velocity=Vector3(0,4.32*cos(1.8*t+i),13.)
			rider.remote_moving=true
		p.position=p.target_position;p._animate(p.get_process_delta_time())
		cam.position=base+Vector3(5.*sin(t*.63),8.,18.)
		cam.look_at(base+Vector3(0,2.,-6.))
		await process_frame
		if t>1.:times.append(.001*(Time.get_ticks_usec()-before))
	times.sort()
	print("FORMATION riders=%d samples=%d median_ms=%.2f p95_ms=%.2f p99_ms=%.2f"%[w.players.size(),times.size(),times[times.size()/2],times[int(times.size()*.95)],times[int(times.size()*.99)]])
	w.hud.hide()
	for id in w.players:w.players[id].nameplate.hide()
	await shot("crew")
