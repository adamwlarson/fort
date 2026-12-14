extends SceneTree
## Record the new art under the actual game lighting. No writes to saves.
## Pass -- --fort-test. Add --cards only to refresh the journal illustrations.
var w:FortWorld
var cam:Camera3D
var out:="res://build/perf44/views/"
func _initialize()->void:run.call_deferred()

func shot(label:String,card:=-1)->void:
	for j in 4:await process_frame
	await RenderingServer.frame_post_draw
	var image:=root.get_texture().get_image()
	image.save_jpg(out+label+".jpg",.93)
	if card>=0 and "--cards" in OS.get_cmdline_user_args():
		image.save_jpg("res://assets/journal/view%d.jpg"%(44+card),.93)
	print("CAPTURE ",label)

func measure(label:String)->void:
	for j in 36:await process_frame
	var frames:=PackedFloat32Array()
	var start:=Time.get_ticks_usec()
	while Time.get_ticks_usec()-start<2100000:
		var now:=Time.get_ticks_usec()
		await process_frame
		frames.append((Time.get_ticks_usec()-now)*.001)
	frames.sort()
	print("SKY_VIEW,%s,%d,%.2f,%.2f,%.2f,%d"%[label,frames.size(),frames[frames.size()/2],frames[int(.95*frames.size())],frames[int(.99*frames.size())],int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))])

func run()->void:
	if not "--fort-test" in OS.get_cmdline_user_args():quit(1);return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):out=arg.trim_prefix("--out=")+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	seed(3434)
	var main:Node=load("res://scenes/main.tscn").instantiate()
	root.add_child(main);main._solo()
	w=main.world;w.autosave_enabled=false
	w.expedition.configure(3434)
	var p:=w.local_player()
	p.invulnerable=10000.;p.set_physics_process(false)
	w.phase_time=w.day_length()*.68
	for j in 14:await process_frame
	await shot("opening")
	var guide=w.hud.journal
	guide.toggle();guide.flip_book();guide.pin_selected()
	p.position=w.expedition.tales.marker(0,0)+Vector3(1.1,.1,2.1)
	p.target_position=p.position
	for j in 30:await process_frame
	await shot("signal")
	guide.sky_open=false;guide.sky_pin=-1
	cam=Camera3D.new();cam.far=2400;w.add_child(cam);cam.current=true
	w.hud.hide()
	for level in range(2,9):w.set_hearth_level(level)
	var tales:=w.expedition.tales
	for i in tales.KEYS.size():
		var road:Vector3=tales.DIRECTIONS[i]
		var start:Vector3=FortGround.on(tales.center(i)-road*21.)
		p.position=start;p.target_position=start
		w.phase_time=w.day_length()*[.48,.92,.05,.42,.52,.28,.032,.065,.67,.16][i]
		for j in 72:
			w._update_lighting(.08)
			tales.animate(.08)
		var at:Vector3=tales.art.anchor(tales,i)
		var focus:Vector3=at+Vector3.UP*[2.7,2.8,1.6,.1,1.7,1.,2.4,.2,0.,2.2][i]
		cam.fov=59.;cam.position=start+Vector3.UP*2.1
		cam.look_at(focus.lerp(start+road*20.,.33))
		await shot(tales.KEYS[i]+"_road")
		if "--bench" in OS.get_cmdline_user_args():await measure(tales.KEYS[i])
		var angle:Vector3=(start-at).normalized()
		angle.y=[.07,-.19,.07,-.14,-.18,.08,.04,.18,.03,.03][i]
		cam.fov=41.;cam.position=focus+angle.normalized()*[34.,36.,36.,29.,29.,28.,31.,30.,30.,34.][i]
		cam.look_at(focus)
		await shot(tales.KEYS[i],i)
	# North, above the returning crew. Exercise the completed constellation.
	for key in tales.KEYS:tales.progress[key]=tales.FINISH
	w.is_night=true;w.wave=2;w.phase_time=60.
	p.position=Vector3(0,1,12);p.target_position=p.position
	cam.position=p.position+Vector3.UP*2.;cam.fov=69.
	cam.look_at(cam.position+Vector3(0,.46,-1))
	for j in 100:w._update_lighting(.1)
	await shot("stars")
	if "--bench" in OS.get_cmdline_user_args():await measure("stars")
	w.is_night=false;w.phase_time=121.
	tales.progress.clear()
	for j in 75:w._update_lighting(.1)
	w.hud.show();w.hud.journal.toggle()
	if w.hud.journal.has_method("flip_book"):w.hud.journal.flip_book()
	for j in 40:await process_frame
	await shot("journal")
	main.queue_free()
	await create_timer(.63).timeout
	quit()
