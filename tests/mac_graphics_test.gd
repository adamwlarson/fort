extends SceneTree
## Graphics on Macs: which preset a chip starts on, the pixel caps for Retina screens, the frame
## limit, and that Windows keeps its own numbers. With a window it also checks what the renderer
## is really told, and that resizing refits the 3D view.
const HudStub:=preload("res://scripts/fort_hud.gd")
var failures:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,message:String)->void:
	print(("PASS " if ok else "FAIL ")+message)
	if not ok:failures+=1

func pixels(size:Vector2,choice:float)->float:
	var scale:=FortGraphics.scale_for(size,choice)
	return size.x*scale*size.y*scale

func run()->void:
	if not "--fort-test" in OS.get_cmdline_user_args():quit(1);return
	var real:=FortGraphics.system
	HudStub.test_settings_file="res://build/mac_graphics_%d.cfg"%OS.get_process_id()
	for card in ["Apple A18 Pro","Apple M1","Apple M4"]:check(FortGraphics.suggested(card)=="Medium",card+" starts on Medium")
	for card in ["Apple M1 Pro","Apple M3 Max","Apple M2 Ultra","AMD Radeon Pro 5500M OpenGL Engine"]:check(FortGraphics.suggested(card)=="High",card+" starts on High")
	check(FortGraphics.suggested("Intel(R) Iris(TM) Plus Graphics OpenGL Engine")=="Low","Intel graphics in an older Mac start on Low")

	var link:=preload("res://scripts/fort_buildcade.gd")
	check(link.install_folder("/Users/a/6/files/Fort.app/Contents/MacOS/Fort")=="/Users/a/6/files","a Mac looks for its Buildcade manifest beside Fort.app")
	check(link.install_folder("C:/Games/6/files/Fort.exe")=="C:/Games/6/files","Windows looks beside Fort.exe")

	check(FortGraphics.opening_size(1.,Vector2i(1920,1055))==Vector2i(1280,720),"an ordinary screen opens the usual window")
	var retina:=FortGraphics.opening_size(2.,Vector2i(2408,1430))
	check(retina.x>2200 and retina.x<=2408 and retina.y<=1430 and absf(retina.x/float(retina.y)-16./9.)<.01,"a Retina screen opens a full-size window that still fits (%s)"%retina)
	check(FortGraphics.opening_size(2.,Vector2i(5120,2700))==Vector2i(2560,1440),"a larger one leaves room around it")
	check(FortGraphics.opening_size(2.,Vector2i.ZERO)==Vector2i(2560,1440),"a screen that reports nothing is safe")

	FortGraphics.load_preferences() # The first lookup would otherwise replace a chosen preset.
	FortGraphics.system="Windows"
	for title in FortGraphics.PRESETS:check(FortGraphics.recipe(title)==FortGraphics.TABLE[title],"Windows / "+title+" is unchanged")
	var ranges:={}
	for title in FortGraphics.PRESETS:FortGraphics.choose(title);ranges[title]=roundi(FortGraphics.plant_range(88.))
	check(ranges=={"Low":60,"Medium":80,"High":88,"Ultra":116},"Windows plants keep their distances")
	FortGraphics.system="macOS"
	for title in FortGraphics.PRESETS:
		FortGraphics.choose(title)
		var plants:=roundi(FortGraphics.plant_range(88.))
		check(plants<ranges[title] if title in ["Low","Medium"] else plants==ranges[title],"macOS / "+title+" plants reach %d m"%plants)
		var kept:=FortGraphics.values.duplicate();kept.erase("scale")
		var table:Dictionary=FortGraphics.TABLE[title].duplicate();table.erase("scale")
		check(kept==table,"macOS / "+title+" only differs in resolution")
		FortGraphics.change("aa",2 if FortGraphics.values.aa!=2 else 0);FortGraphics.change("aa",table.aa)
		check(FortGraphics.preset==title,"macOS / "+title+" is recognised after changing an option and back")
		check(FortGraphics.CHOICES.scale.any(func(option):return is_equal_approx(option[1],FortGraphics.values.scale)),"macOS / "+title+" resolution has a button")
	for key in FortGraphics.CHOICES:
		var steps:int=FortGraphics.CHOICES[key].size()
		if key in ["shadows","grass"]:check(steps==(FortGraphics.SHADOWS if key=="shadows" else FortGraphics.GRASS).size(),"every %s option has numbers behind it"%key)
	check(FortGraphics.GRASS[-1].plants+16.<FortFoliage.PREFETCH and FortGraphics.GRASS[-1].reach+23.<FortFoliage.PREFETCH,"the widest meadow stays inside the planted land")
	FortGraphics.choose("High");check(FortGraphics.values.scale==1.0,"strong Macs draw every pixel")
	check(absf(pixels(Vector2(2408,1506),900.)-1600.*900.)<2.,"900p holds a Retina window to its pixels")
	check(absf(pixels(Vector2(3024,1964),720.)-1280.*720.)<2.,"720p holds any window shape to its pixels")
	check(FortGraphics.scale_for(Vector2(1280,720),900.)==1.,"a small window is never scaled up")
	check(FortGraphics.scale_for(Vector2(3840,2160),.67)==.67,"a share of the window stays a share")
	check(FortGraphics.scale_for(Vector2.ZERO,900.)==1.,"a window with no size yet is safe")
	FortGraphics.choose("Low")
	for size in [Vector2(1280,720),Vector2(1440,900)]:check(is_equal_approx(FortGraphics.view_scale(size),.67),"Low is never heavier than its usual share on a small Mac (%s)"%size)
	check(absf(pixels(Vector2(2560,1600),720.)-pixels(Vector2(2560,1600),FortGraphics.view_scale(Vector2(2560,1600))))<2.,"and still 720p on a Retina one")
	FortGraphics.choose("Medium");check(FortGraphics.view_scale(Vector2(1280,720))==1.,"Medium draws a small window in full")

	var before:=Engine.max_fps
	Engine.max_fps=90;FortGraphics.limit=0;FortGraphics.apply_limit()
	check(Engine.max_fps==90,"a limit from the command line stays until the player picks one")
	FortGraphics.limit=60;FortGraphics.apply_limit();check(Engine.max_fps==60 and FortGraphics.save(),"a chosen limit applies and is saved")
	FortGraphics.limit=0;FortGraphics.apply_limit();check(Engine.max_fps==0,"None lifts it again")
	FortGraphics.loaded=false;FortGraphics.load_preferences();check(FortGraphics.limit==60,"the limit is back next time")
	var config:=ConfigFile.new();config.load(HudStub.fps_settings_path());config.set_value("graphics","limit","fast");config.save(HudStub.fps_settings_path())
	FortGraphics.limit=0;FortGraphics.loaded=false;FortGraphics.load_preferences();check(FortGraphics.limit==0,"a damaged limit is ignored")
	FortGraphics.limited=false;Engine.max_fps=before
	FortGraphics.choose("Medium");FortGraphics.save()

	var main:Node=load("res://scenes/main.tscn").instantiate();root.add_child(main);main._solo()
	while main.world==null or main.world.local_player()==null:await process_frame
	var w:FortWorld=main.world;w.autosave_enabled=false
	await create_timer(1.).timeout
	w.toggle_pause();w.hud.graphics.open_panel();w.hud.menu.hide();await process_frame
	var panel:=w.hud.graphics
	check(panel.get_global_rect().end.y<=720. and panel.get_combined_minimum_size().y<=panel.size.y+1.,"every row fits the panel (%s of %s)"%[panel.get_combined_minimum_size(),panel.size])
	check(panel.get_combined_minimum_size().x<=871.,"the panel keeps its width")
	panel.pick("limit",30);check(FortGraphics.limit==30 and FortGraphics.preset=="Medium","a frame limit is not part of the preset")
	panel.pick("limit",0)
	if DisplayServer.get_name()!="headless":
		var sun:=w.sun
		check(is_equal_approx(root.scaling_3d_scale,FortGraphics.scale_for(Vector2(root.size),900.)),"Medium caps this window")
		var size:=root.size
		root.size=Vector2i(1920,1080) if size!=Vector2i(1920,1080) else Vector2i(1840,1035);await create_timer(.4).timeout
		check(root.size!=size and absf(root.size.x*root.size.y*pow(root.scaling_3d_scale,2)-1600.*900.)<4.,"a larger window is refitted (%s at %.3f)"%[root.size,root.scaling_3d_scale])
		root.size=size;await create_timer(.4).timeout
		check(is_equal_approx(root.scaling_3d_scale,FortGraphics.scale_for(Vector2(root.size),900.)),"and back")
		check(is_equal_approx(sun.directional_shadow_split_1,.3) and sun.shadow_normal_bias==3.,"near shadows use the clean two-cascade shape")
		w.process_mode=Node.PROCESS_MODE_DISABLED
		var lit:=sun.light_energy
		panel.pick("shadows",0);check(not sun.shadow_enabled and is_equal_approx(sun.light_energy,lit*FortGraphics.UNSHADED),"no shadows, same daylight")
		panel.pick("shadows",0);check(is_equal_approx(sun.light_energy,lit*FortGraphics.UNSHADED),"picking it twice does not brighten twice")
		panel.pick("shadows",1);check(sun.shadow_enabled and is_equal_approx(sun.light_energy,lit),"shadows back, light back")
		for key in FortGraphics.CHOICES:
			for option in FortGraphics.CHOICES[key]:panel.pick(key,option[1]);await process_frame
		var flowers:=get_nodes_in_group("small_shade").filter(func(n):return n is MultiMeshInstance3D)
		panel.pick("preset","High");check(flowers.size()>100 and flowers.all(func(b):return b.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_ON),"High gives flowers and ferns their shadows")
		panel.pick("preset","Medium");check(flowers.all(func(b):return b.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF),"Medium leaves them out")
		panel.pick("preset","Ultra");check(is_equal_approx(sun.directional_shadow_split_1,.1) and sun.shadow_normal_bias==2. and root.scaling_3d_scale==1.,"Ultra keeps the original shadows and every pixel")
	FortGraphics.system=real
	DirAccess.remove_absolute(ProjectSettings.globalize_path(HudStub.test_settings_file))
	print("MAC_GRAPHICS_RESULT ","PASS" if failures==0 else "FAIL"," failures=",failures)
	main.queue_free();await process_frame;await process_frame
	quit(1 if failures else 0)
