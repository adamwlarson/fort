extends SceneTree
## Graphics settings must be local, saved and reversible, and High must match the look the
## game had before they existed. With a window it also compares plant placement, switches
## to fullscreen and back, and captures the panel.
var failures:=0
var w:FortWorld
func _initialize()->void:run.call_deferred()
func check(ok:bool,message:String)->void:
	print(("PASS " if ok else "FAIL ")+message)
	if not ok:failures+=1

func look()->Dictionary:
	var view:=w.get_window()
	return {"scale":view.scaling_3d_scale,"msaa":view.msaa_3d,"shadows":w.sun.shadow_enabled,"splits":w.sun.directional_shadow_mode,
		"distance":w.sun.directional_shadow_max_distance,"first":snappedf(w.sun.directional_shadow_split_1,.001),"bias":w.sun.shadow_normal_bias,
		"plants":get_nodes_in_group(FortGraphics.COVER).map(func(b):return [b.visibility_range_end,b.multimesh.visible_instance_count,b.cast_shadow]),
		"motes":get_nodes_in_group(FortGraphics.MOTES).map(func(s):return s.mesh.surface_get_material(0).proximity_fade_enabled)}

func press(key:String,index:int)->void:w.hud.graphics.rows[key][index].pressed.emit()
func fitted()->bool:return is_equal_approx(root.scaling_3d_scale,FortGraphics.scale_for(Vector2(root.size),FortGraphics.PIXELS[FortGraphics.current.resolution]))
func saved(key:String)->Variant:return FortGraphics.stored().get_value(FortGraphics.SECTION,key,null)

func shot(title:String)->void:
	await create_timer(.5).timeout
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/graphics"))
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://build/graphics/"+title+".png"))

func run()->void:
	if not "--fort-test" in OS.get_cmdline_user_args():quit(1);return
	var windowed:=DisplayServer.get_name()!="headless"
	for adapter in ["Apple A18 Pro","Apple M1","Apple M4","Intel(R) Iris(TM) Plus Graphics OpenGL Engine"]:
		check(FortGraphics.recommended("macOS",adapter)=="Medium","macOS / "+adapter+" starts on Medium")
	for adapter in ["Apple M1 Pro","Apple M3 Max","Apple M2 Ultra","AMD Radeon Pro 5500M OpenGL Engine",""]:
		check(FortGraphics.recommended("macOS",adapter)=="High","macOS / '"+adapter+"' starts on High")
	for adapter in ["NVIDIA GeForce RTX 5090","Intel(R) UHD Graphics 630"]:
		check(FortGraphics.recommended("Windows",adapter)=="High","Windows / "+adapter+" keeps the original look")
	var config:=ConfigFile.new()
	config.set_value("graphics","shadows",99);config.set_value("graphics","plants","many");config.set_value("graphics","smoothing",3)
	var mixed:=FortGraphics.read(config,"High")
	check(mixed.shadows==3 and mixed.plants==2 and mixed.smoothing==3,"damaged values fall back and valid ones are kept")
	check(FortGraphics.scale_for(Vector2(7680,4320),INF)==1.,"native never scales")
	var scale:=FortGraphics.scale_for(Vector2(2408,1506),FortGraphics.PIXELS[1])
	check(absf(2408*scale*1506*scale-FortGraphics.PIXELS[1])<2.,"a resolution setting caps the pixels of any window shape")
	check(FortGraphics.scale_for(Vector2(1280,720),FortGraphics.PIXELS[2])==1.,"small windows are never scaled up")

	FortHUD.test_settings_file="res://build/graphics_%d.cfg"%OS.get_process_id()
	var fps:=Engine.max_fps;var sync:=DisplayServer.window_get_vsync_mode()
	FortGraphics.start()
	check(Engine.max_fps==fps and DisplayServer.window_get_vsync_mode()==sync,"window settings stay untouched until chosen")
	check(FortGraphics.remember(FortGraphics.PRESETS.Low),"settings are written")
	var main:Node=load("res://scenes/main.tscn").instantiate();root.add_child(main);main._solo()
	w=main.world;w.autosave_enabled=false;w.set_hearth_level(3)
	await create_timer(1.).timeout
	w.process_mode=Node.PROCESS_MODE_DISABLED
	# Scenery nearest the keep is planted before the settings load. It must follow them too.
	var start:=look()
	check(FortGraphics.preset()=="Low" and start.plants.size()>100 and start.plants.all(func(p):return p[0]<46. and p[1]>=0),"saved settings cover every plant from the first frame")

	w.hud.graphics.open_panel()
	press("preset",2)
	var high:=look()
	check(high.scale==1. and high.msaa==int(ProjectSettings.get_setting("rendering/anti_aliasing/quality/msaa_3d")),"High keeps the project's resolution and anti-aliasing")
	check(high.shadows and high.splits==DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS and high.distance==110. and high.first==.1 and high.bias==2.,"High keeps the original shadows")
	check(high.plants.all(func(p):return p[0] in [88.,105.] and p[1]==-1),"High keeps every plant at its original distance")
	check(high.motes.size()>0 and high.motes.all(func(on):return on),"High keeps soft motes")
	var wild:=w.find_children("*","MultiMeshInstance3D",true,false).filter(func(b):return b.multimesh and b.multimesh.instance_count>0 and FortLandscape.asset_parts.get("wildflowers",[]).any(func(part):return part.mesh==b.multimesh.mesh))
	check(wild.size()>20 and wild.all(func(b):return b.visibility_range_end>0. and b.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_ON),"High keeps wildflower shadows without map-wide batches")
	press("preset",0);check(look()==start,"starting on Low matches switching to it")
	check(wild.all(func(b):return b.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF),"lower shadows leave out wildflowers")
	press("preset",3)
	check(w.sun.directional_shadow_max_distance>110. and look().plants.all(func(p):return p[0]>110.),"Ultra reaches further than High")
	press("preset",2);check(look()==high,"High returns exactly after Low and Ultra")
	check(saved("plants")==2 and FortGraphics.preset()=="High","a preset is saved")
	press("shadows",0)
	check(w.sun.shadow_enabled and w.sun.directional_shadow_max_distance<1.,"Off drops the shadows but keeps the sunlight as bright")
	check(FortGraphics.preset()=="Custom" and saved("shadows")==0 and saved("plants")==2,"one option changes and saves alone")
	check(w.hud.graphics.rows.preset.all(func(b):return not b.button_pressed) and w.hud.graphics.rows.shadows[0].button_pressed,"the panel shows a custom mix")
	press("shadows",3);check(look()==high and FortGraphics.preset()=="High","restoring the option restores the preset")
	press("limit",1);check(Engine.max_fps==60 and saved("limit")==60,"the frame limit applies and is saved")
	Engine.max_fps=0;FortGraphics.start();check(Engine.max_fps==60,"the frame limit returns at launch")
	Engine.max_fps=fps
	w.hud.save_display_preference("show_fps",false)
	check(saved("limit")==60 and FortGraphics.stored().get_value("display","show_fps")==false,"graphics and display settings share one file")
	w.menu_open=true;w.toggle_pause()
	check(not w.hud.graphics.visible and w.hud.menu.visible,"Esc steps back to the camp menu")

	if windowed:
		# Same poses through the old single batch and the new tiles: nothing may move.
		var rng:=RandomNumberGenerator.new();rng.seed=54
		var poses:Array[Transform3D]=[]
		for i in 400:poses.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*rng.randf_range(.6,1.3)),Vector3(rng.randf_range(-140,140),0,rng.randf_range(-140,140))))
		var one:=Node3D.new();var many:=Node3D.new();w.add_child(one);w.add_child(many)
		FortLandscape.instance_asset(one,"wildflowers",poses);FortLandscape.scatter(many,"wildflowers",poses)
		check(spots(one)==spots(many),"tiled plants stand exactly where the single batch put them")
		# The HUD clears itself away behind menus, so let the world run again first.
		w.process_mode=Node.PROCESS_MODE_INHERIT;w.menu_open=true
		await shot("camp")
		w.hud.graphics.open_panel();await shot("panel")
		press("preset",0);var before:=root.size
		root.size=Vector2i(1440,810);await create_timer(.5).timeout
		check(root.size==Vector2i(1440,810) and fitted() and root.scaling_3d_scale<.9,"a larger window refits the 3D resolution")
		root.size=before;await create_timer(.5).timeout
		press("fullscreen",1);await create_timer(2.).timeout
		check(FortGraphics.is_fullscreen() and saved("fullscreen")==true and fitted(),"fullscreen is chosen and saved")
		# macOS leaves the window as it was while the screen is locked.
		if root.size==before:print("SKIP fullscreen did not resize the window (is the screen locked?)")
		else:check(root.size.x>before.x,"fullscreen fills the screen at %s"%root.size);await shot("fullscreen")
		press("fullscreen",0);await create_timer(2.).timeout
		check(not FortGraphics.is_fullscreen() and saved("fullscreen")==false and root.size==before,"the window comes back at its old size")
	print("GRAPHICS_SETTINGS_RESULT ","PASS" if failures==0 else "FAIL"," failures=",failures)
	main.queue_free();await process_frame;await process_frame
	quit(1 if failures else 0)

func spots(parent:Node3D)->Array:
	var out:=[]
	for batch:MultiMeshInstance3D in parent.find_children("*","MultiMeshInstance3D",true,false):
		for i in batch.multimesh.instance_count:
			var pose:=batch.global_transform*batch.multimesh.get_instance_transform(i)
			out.append(str(pose.origin.snappedf(.01)+Vector3.ZERO)+str(pose.basis.x.snappedf(.01)+Vector3.ZERO))
	out.sort()
	return out
