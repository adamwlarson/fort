extends SceneTree
var out:="res://build/roads/review/"
var failed:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,why:String)->void:
	if not ok:failed+=1
	print("PASS " if ok else "FAIL ",why)
func shoot(tag:String)->void:
	for i in 24:await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out+tag+".png")
func press(code:Key)->void:
	for down in [true,false]:
		var e:=InputEventKey.new();e.physical_keycode=code;e.pressed=down
		root.push_input(e,true)
		await process_frame
func click(button:Button)->void:
	var at:=button.get_global_rect().get_center()
	var hover:=InputEventMouseMotion.new();hover.position=at;root.push_input(hover,true)
	for down in [true,false]:
		var e:=InputEventMouseButton.new()
		e.button_index=MOUSE_BUTTON_LEFT;e.pressed=down;e.position=at
		root.push_input(e,true)
		await process_frame
func run()->void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):out=a.trim_prefix("--out=").trim_suffix("/")+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	var main:Node=load("res://scenes/main.tscn").instantiate();root.add_child(main);main._solo()
	var w:FortWorld=main.world;var p:=w.local_player()
	w.autosave_enabled=false;w.expedition.configure(7240);p.invulnerable=5000.
	var j:=w.hud.journal
	await shoot("home")
	await press(KEY_N)
	await shoot("early")
	check(j.open and w.menu_open and j.selected==6,"N opens the journal with the first village selected")
	check(root.get_visible_rect().encloses(j.panel.get_global_rect()),"journal fits viewport")
	await click(j.rows[3])
	check(j.selected==8 and j.primary.disabled,"locked towns show their upgrade gate")
	await click(j.rows[1]);await click(j.primary)
	check(not w.menu_open and w.roads.selected==6,"pinning an open town returns to play")
	w.set_hearth_level(3)
	w.roads.trails.start()
	await press(KEY_N);await click(j.rows[0])
	await shoot("event")
	check(j.selected==0 and j.picture.texture!=null,"live event has artwork and a track button")
	await click(j.primary)
	var trail:=w.roads.trails
	var loc:Vector3=trail.target(p.position)
	p.position=FortGround.on(loc+Vector3(0,0,8),.15)
	p.look_yaw=0.;p.look_pitch=-.16
	w.toast_time=0
	await shoot("pin")
	await press(KEY_M);await press(KEY_M);await press(KEY_M)
	await shoot("chart")
	await press(KEY_M);await press(KEY_M)
	for id in w.roads.VILLAGES:
		w.progression.sites[id].opened=true;w.progression.sites[id].active=true
		w.roads.rescue(id)
	w.roads.enroll(6);w.roads.credit("wood",4)
	w.roads.ranks[7]=4;w.roads.ranks[8]=3
	w.roads.changed()
	await press(KEY_N);await click(j.rows[1]);await shoot("contract")
	await click(j.rows[2]);await shoot("clock")
	await click(j.rows[3]);await shoot("starfall")
	await press(KEY_N)
	check(not w.menu_open,"N also closes the journal")
	await press(KEY_B)
	w.select_tab(7)
	await shoot("town")
	check(w.build_tab==7 and w.pieces.selected()=="SpringWell","town plans appear in the real build loop")
	await press(KEY_B)
	await press(KEY_N);await press(KEY_ESCAPE)
	check(not j.open and not w.menu_open,"escape restores controls")
	main.queue_free()
	var end:=Time.get_ticks_msec()+510
	while Time.get_ticks_msec()<end:await process_frame
	print("ROADS39_REVIEW ","PASS" if not failed else "FAIL")
	quit(1 if failed else 0)
