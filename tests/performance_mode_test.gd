extends SceneTree
## Performance mode must be a reversible, local display choice. Run headless for the
## rules, or with a window to also compare plant placement and capture the menu.
var failures:=0
var w:FortWorld
func _initialize()->void:run.call_deferred()
func check(ok:bool,message:String)->void:
	print(("PASS " if ok else "FAIL ")+message)
	if not ok:failures+=1

func look()->Dictionary:
	var view:=w.get_window()
	var plants:=[]
	for batch in get_nodes_in_group(FortGraphics.COVER):plants.append([batch.visibility_range_end,batch.multimesh.visible_instance_count])
	return {"scale":view.scaling_3d_scale,"splits":w.sun.directional_shadow_mode,"distance":w.sun.directional_shadow_max_distance,"split":w.sun.directional_shadow_split_1,"bias":w.sun.shadow_normal_bias,"plants":plants,
		"motes":get_nodes_in_group(FortGraphics.MOTES).map(func(s):return s.mesh.surface_get_material(0).proximity_fade_enabled)}

func shot(name:String)->void:
	await create_timer(.4).timeout
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/performance_mode"))
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://build/performance_mode/"+name+".png"))

func run()->void:
	if not "--fort-test" in OS.get_cmdline_user_args():quit(1);return
	for adapter in ["Apple A18 Pro","Apple M1","Apple M4","Intel(R) Iris(TM) Plus Graphics"]:
		check(FortGraphics.small_gpu("macOS",adapter),adapter+" starts in performance mode")
	for adapter in ["Apple M1 Pro","Apple M3 Max","Apple M2 Ultra",""]:
		check(not FortGraphics.small_gpu("macOS",adapter),"'"+adapter+"' keeps the full look")
	check(not FortGraphics.small_gpu("Windows","Intel(R) UHD Graphics 630"),"Windows defaults are unchanged")
	var config:=ConfigFile.new()
	config.set_value("display",FortGraphics.KEY,true);check(FortGraphics.preference(config),"a saved choice turns it on anywhere")
	config.set_value("display",FortGraphics.KEY,false);check(not FortGraphics.preference(config),"a saved choice turns it off anywhere")
	check(FortGraphics.scale_for(Vector2(1280,720))==1.,"small windows render at native resolution")
	var retina:=FortGraphics.scale_for(Vector2(2408,1506))
	check(absf(2408*retina*1506*retina-FortGraphics.PIXELS)<2.,"Retina panels stay within the pixel budget")
	check(FortGraphics.scale_for(Vector2(7680,4320))==.5,"scaling never drops below half resolution")

	FortHUD.test_settings_file="res://build/performance_mode_%d.cfg"%OS.get_process_id()
	config.set_value("display",FortGraphics.KEY,true)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build"))
	config.save(FortHUD.fps_settings_path())
	var main:Node=load("res://scenes/main.tscn").instantiate();root.add_child(main);main._solo()
	w=main.world;w.autosave_enabled=false;w.set_hearth_level(3)
	await create_timer(1.).timeout
	w.process_mode=Node.PROCESS_MODE_DISABLED
	# Scenery nearest the keep is planted before the preference loads. It must follow it too.
	var start:=look()
	check(start.splits==DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS and start.plants.size()>100 and start.plants.all(func(p):return p[0]<60.),"a saved preference covers every plant from the first frame")
	FortGraphics.toggle(w,false)
	var full:=look()
	check(full.scale==1. and full.splits==DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS and full.distance==110. and is_equal_approx(full.split,.1) and full.bias==2.,"full look keeps the original resolution and shadows")
	check(full.plants.size()>100 and full.plants.all(func(p):return p[0] in [88.,105.] and p[1]==-1),"full look keeps every plant at its original distance")
	check(full.motes.size()>0 and full.motes.all(func(on):return on),"full look keeps soft motes")
	FortGraphics.toggle(w,true)
	var light:=look()
	check(light.splits==DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS and light.distance<full.distance,"performance mode draws fewer shadow splits")
	check(light.plants.all(func(p):return p[0]<60.),"performance mode shortens every plant batch")
	check(start==light,"starting in performance mode matches switching to it")
	check(light.motes.all(func(on):return not on),"performance mode stops reading the depth buffer")
	FortGraphics.toggle(w,false);check(look()==full,"switching back restores the full look exactly")
	var button:CheckButton=w.hud.menu.find_child("PerformanceMode",true,false)
	button.button_pressed=not button.button_pressed;button.button_pressed=true
	var saved:=ConfigFile.new();saved.load(FortHUD.fps_settings_path())
	check(FortGraphics.enabled and saved.get_value("display",FortGraphics.KEY)==true,"the camp menu applies and saves the choice")
	var wild:=w.find_children("*","MultiMeshInstance3D",true,false).filter(func(b):return b.multimesh and b.multimesh.instance_count>0 and FortLandscape.asset_parts.get("wildflowers",[]).any(func(part):return part.mesh==b.multimesh.mesh))
	check(wild.size()>20 and wild.all(func(b):return b.visibility_range_end>0. and b.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF),"no wildflower batch spans the whole map or casts shadows")

	if DisplayServer.get_name()!="headless":
		# Same poses through the old single batch and the new tiles: nothing may move.
		var rng:=RandomNumberGenerator.new();rng.seed=54
		var poses:Array[Transform3D]=[]
		for i in 400:poses.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*rng.randf_range(.6,1.3)),Vector3(rng.randf_range(-140,140),0,rng.randf_range(-140,140))))
		var one:=Node3D.new();var many:=Node3D.new();w.add_child(one);w.add_child(many)
		FortLandscape.instance_asset(one,"wildflowers",poses);FortLandscape.scatter(many,"wildflowers",poses)
		check(spots(one)==spots(many),"tiled plants stand exactly where the single batch put them")
		w.hud.menu.show();await shot("menu")
	print("PERFORMANCE_MODE_RESULT ","PASS" if failures==0 else "FAIL"," failures=",failures)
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
