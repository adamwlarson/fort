extends SceneTree
## A real solo session, with supplies staged only for the build menu review.
var main:Node
var w:FortWorld
var p:FortPlayer
var folder:=""
var fail:=false
func _initialize()->void:run.call_deferred()
func press(code:Key,ctrl:=false)->void:
	var event:=InputEventKey.new()
	event.physical_keycode=code;event.pressed=true;event.ctrl_pressed=ctrl
	p._unhandled_input(event)
func snap(name:String,n:=15)->void:
	for i in n:await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(folder+name+".png")
	print("SHOT ",name,"  ",w.pieces.status().split("\n")[0])
func check(condition:bool,what:String)->void:
	print(("PASS " if condition else "FAIL ")+what)
	if not condition:fail=true
func run()->void:
	folder=ProjectSettings.globalize_path("res://build/realms/")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):folder=a.trim_prefix("--out=").trim_suffix("/")+"/"
	DirAccess.make_dir_recursive_absolute(folder)
	main=load("res://scenes/main.tscn").instantiate()
	root.add_child(main);main._solo()
	w=main.world;p=w.local_player();w.autosave_enabled=false
	w.expedition.configure(8402);w.encounters.unlock(1)
	for res in GameData.RESOURCES:w.shared[res]=900
	w.set_hearth_level(3)
	# Treat the nearby camp as cleared so the controls can be studied in peace.
	w.progression.sites[1].active=true
	for site in w.encounters.sites.values():
		site.seen=true
		site.phase="claimed"
	p.position=FortGround.on(Vector3(40,0,9),.3)
	p.look_pitch=-.13;p.look_yaw=0
	for i in 28:await process_frame
	w.toggle_build_mode()
	press(KEY_Z);press(KEY_3)
	press(KEY_V)
	var book:=w.pieces.plans
	await snap("cabinghost")
	check(book.active and book.index==2 and book.pinned>=0 and book.result.why=="","Z enters designs, 3 selects a cabin and V finds a plot")
	var old:=w.pieces.pieces.size()
	var supplies:=w.shared.duplicate()
	w.place_build()
	press(KEY_Z);w.toggle_build_mode()
	await snap("cabin",73)
	check(w.pieces.pieces.size()>old,"click builds a complete cabin")
	w.toggle_build_mode()
	press(KEY_Z,true)
	await snap("frames")
	check(w.pieces.pieces.size()==old and supplies==w.shared,"control Z restores the price")
	w.select_tab(6)
	await snap("guilds")
	w.select_tab(3)
	await snap("walls")
	press(KEY_Z);press(KEY_5);press(KEY_Q);press(KEY_Q);press(KEY_V)
	await snap("gateghost")
	check(book.active and book.index==4 and book.rotation==2,"plan rotated 180 degrees")
	press(KEY_6);press(KEY_Q);press(KEY_Q);press(KEY_V)
	await snap("marketghost")
	w.place_build();w.toggle_build_mode()
	await snap("market",78)
	check(w.pieces.stations.size()==2,"two functioning workstations")
	w.toggle_build_mode();w.select_tab(2)
	p.look_pitch=-.34
	for i in 8:await process_frame
	press(KEY_L);p.look_yaw+=.73
	await snap("line")
	check(book.line,"line tool begins on the live crosshair")
	press(KEY_L)
	check(not book.line,"line tool cancels without building")
	main.queue_free()
	# Let the dummy audio thread finish its active music buffers before exit.
	var drained:=Time.get_ticks_msec()+500
	while Time.get_ticks_msec()<drained:await process_frame
	print("ARCHITECT38_REVIEW ","FAIL" if fail else "PASS");quit(1 if fail else 0)
