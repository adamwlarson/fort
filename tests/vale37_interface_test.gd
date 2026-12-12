extends SceneTree
## Live controls, illustrated tiers and all three stages of a room project.
## Use --capture-ui after the -- separator to save the actual interface.
var failures:=0
var movie:=""
var frame:=0

func _initialize()->void:run.call_deferred()

func check(ok:bool,what:String)->void:
	if not ok:failures+=1
	print("PASS " if ok else "FAIL ",what)

func layout(tag:String)->void:
	var frames:=0
	if not movie.is_empty():
		frames=int({"title":210,"funded":138,"plan":154,"supply":80,"build":122}.get(tag,0))
	for i in maxi(18,frames):
		await process_frame
		if i<frames and i%2==0:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg(movie+"frame%04d.jpg"%frame,.96)
			frame+=1
	if frames:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(movie+tag+".png")
	if DisplayServer.get_name()=="headless" or not "--capture-ui" in OS.get_cmdline_user_args():return
	await RenderingServer.frame_post_draw
	var folder:=ProjectSettings.globalize_path("res://build/ui37/")
	DirAccess.make_dir_recursive_absolute(folder)
	root.get_texture().get_image().save_png(folder+"check_"+tag+".png")

func run()->void:
	var main:Node=load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--motion-dir=") and DisplayServer.get_name()!="headless":
			movie=arg.trim_prefix("--motion-dir=").trim_suffix("/")+"/"
			DirAccess.make_dir_recursive_absolute(movie)
	main.class_picker.select(5)
	main._on_class_selected(5)
	await layout("title")
	check(main.hero_name.text==GameData.class_data(5).name and main.hero_name.size.x>=main.hero_name.get_minimum_size().x,"the long Warden name fits the character banner")
	main._solo()
	var w:FortWorld=main.world
	var p:=w.local_player()
	p.set_physics_process(false)
	w.autosave_enabled=false
	p.position=Vector3(2,.6,2)
	var hud:=w.hud
	var hearth:=hud.hearth_menu
	var architect:=w.castle.menu
	hearth.open_panel()
	await layout("hearth")
	check(hearth.tiers.tier==1 and hearth.tiers.stages==GameData.MAX_HEARTH,"the hearth skyline follows the live tier")
	check(hearth.get_node("Aurora").mouse_filter==Control.MOUSE_FILTER_IGNORE,"the moving light layer never consumes a click")
	check(hearth.upgrade.disabled and hearth.balance.text.contains("Still needed"),"the hearth itemizes missing supplies")
	for kind in GameData.RESOURCES:w.shared[kind]=1000
	await layout("funded")
	check(not hearth.upgrade.disabled and not hearth.balance.text.contains("Still needed"),"available stock unlocks the action")
	hearth.close_panel()
	w.toggle_build_mode()
	for tab in range(2,w.build_tabs().size()):
		w.select_tab(tab)
		await layout("tab"+str(tab))
		check(hud.get_node("PieceBar").visible,"construction tab %d renders"%tab)
	w.toggle_build_mode()
	p.position=w.castle.rooms["0:0:0"].sign
	architect.open_nearest()
	await layout("plan")
	check(architect.steps[0].get_meta("active")==0 and architect.ranks.stages==8,"the architect starts on the keep planning track")
	var toggle:Button
	for entry in architect.services.get_children():
		if entry is Button and entry.text.begins_with("Doors"):toggle=entry
	if toggle:
		toggle.button_pressed=true
		await layout("doors")
	check(toggle!=null and toggle.button_pressed and architect.panel.get_global_rect().end.y<=720,"door controls remain accessible in the expanded panel")
	architect.close_panel()
	for id in w.resource_nodes:w.recv_resource(id,0,false)
	w.scenery_keepouts.clear()
	w.castle.plan(1,"0:0:0",{"x":1,"z":0,"floor":0},"Courtyard",w.castle.revision)
	p.position=w.castle.rooms["1:0:0"].sign
	architect.open_nearest()
	await layout("supply")
	check(architect.steps[1].get_meta("active")==1 and architect.fund_button.visible and architect.ranks.stages==4,"an unfinished room shows its own rank and supply stage")
	w.castle.fund(1,"1:0:0",true,w.castle.revision)
	await layout("build")
	check(architect.steps[2].get_meta("active")==2 and architect.project_meter.visible and architect.detail.text.contains("fourth consecutive strike"),"a funded project shows progress and the double strike rhythm")
	architect.close_panel()
	main.queue_free()
	var shutdown:=Time.get_ticks_msec()
	while Time.get_ticks_msec()-shutdown<520:await process_frame
	print("VALE37_INTERFACE_RESULT ","PASS" if failures==0 else "FAIL")
	quit(failures)
