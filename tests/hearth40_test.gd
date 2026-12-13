extends SceneTree
## Exercise live input, host placement, visible shared activities and a disk restart.
var w:FortWorld
var p:FortPlayer
var fails:=0
var film:=false
var path:="res://build/run40/"

func _initialize()->void:run.call_deferred()

func check(ok:bool,msg:String)->void:
	print("PASS " if ok else "FAIL ",msg)
	if not ok:fails+=1

func key(code:int)->void:
	var event:=InputEventKey.new();event.keycode=code;event.physical_keycode=code;event.pressed=true
	Input.parse_input_event(event)
	await process_frame;await process_frame
	event=event.duplicate();event.pressed=false
	Input.parse_input_event(event)
	await process_frame

func click(button:Button)->void:
	var ev:=InputEventMouseButton.new()
	ev.position=button.get_global_rect().get_center()
	ev.button_index=MOUSE_BUTTON_LEFT;ev.pressed=true
	root.push_input(ev,true)
	ev=ev.duplicate();ev.pressed=false;root.push_input(ev,true)
	await process_frame

func photo(file:String)->void:
	if not film:return
	for i in 22:await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path+file+".png")

# Optional 16-second in-engine capture with Godot Movie Maker at 30 fps.
func reel(cam:Camera3D,at:Vector3)->void:
	var music:=AudioServer.get_bus_index("Music")
	if music>=0:AudioServer.set_bus_mute(music,true)
	w.clock=ceilf(w.clock/16.)*16.
	for id in [1,5]:w.home.social.action(id,0,"song",0)
	w.home.social.action(3,0,"toast",0)
	var start:=w.clock
	print("REEL_FRAME ",Engine.get_frames_drawn())
	for frame_no in 480:
		var t:=float(frame_no)/480.
		w.clock=start+frame_no/30.
		if frame_no==58:
			w.home.social.action(3,0,"instrument",2)
			w.home.social.action(3,0,"song",0)
		cam.position=at+Vector3(-.65+.80*sin(TAU*t),2.42-.5*sin(PI*t),1.65-.48*sin(PI*t))
		cam.fov=62.+4.*sin(PI*t)
		cam.look_at(at+Vector3(-.75,1.22,-2.45))
		w.home.tick(1./30.)
		await process_frame

func scene(main:Node)->void:
	root.add_child(main);main._solo()
	w=main.world;p=w.local_player()
	w.autosave_enabled=false

func run()->void:
	FortSave.test_directory=path+"checkpoint-"+str(Time.get_ticks_usec())
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path))
	film=DisplayServer.get_name()!="headless"
	var main:Node=load("res://scenes/main.tscn").instantiate()
	scene(main)
	var ui:=w.hud.house
	# A cleared plot and a funded crew. All placement uses the regular in-game controls.
	for key_id in w.resource_nodes:
		if w.resource_nodes[key_id].node.position.length()<40.:
			w.resource_nodes[key_id].respawn=65.
			w.recv_resource(key_id,0,false)
	w.shared.wood=300;w.shared.stone=200
	p.position=Vector3(-17,.5,12);p.look_yaw=0
	for i in 14:await physics_frame
	await key(KEY_O);check(ui.open,"keyboard opens catalogue")
	await click(ui.groups[1]);check(ui.selected=="Tavern","click the taproom collection")
	await click(ui.place);check(ui.tool.kind=="Tavern","choose a site")
	await key(KEY_V)
	for i in 9:await physics_frame
	check(ui.tool.pinned.is_finite() and ui.tool.report.why=="","V finds a buildable inn site")
	if fails>0:quit(1);return
	var at:=ui.tool.pinned
	await photo("Blueprint")
	var ev:=InputEventMouseButton.new();ev.pressed=true;ev.button_index=MOUSE_BUTTON_LEFT
	root.push_input(ev,true)
	ev=ev.duplicate();ev.pressed=false;root.push_input(ev,true)
	await process_frame
	check(w.home.items.size()==14,"single click places fourteen interactive furnishings")
	if fails>0:quit(1);return
	var probe:=Node3D.new();probe.position=at
	check(not w.resource_respawn_clear({"node":probe}),"trees cannot regrow through a furnished floor")
	probe.free()
	await create_timer(1.6).timeout
	p.position=at+Vector3(.2,.1,-1.6)
	await create_timer(.3).timeout
	await photo("Visitor")
	await key(KEY_O);await click(ui.tabs[3])
	await click(ui.keys[7]);await key(KEY_O)
	check(not ui.open and w.home.social.instrument(1)==0,"lend a lute and close the menu")
	await key(KEY_4)
	check(w.home.social.strikes.has(1) and not w.local_build_mode,"number key plays with the menu closed")
	p.set_physics_process(false);p.velocity=Vector3.ZERO
	w.set_process(false)
	w.clock+=1.
	var locs:=[Vector3(-.75,.02,-2.5),Vector3(.62,.02,-1.64),Vector3(-2.,.02,-2.51),Vector3(-3.7,.02,-2.27),Vector3(1.97,.02,-2.26)]
	var moods:=["instrument","step","toast","dance","instrument"]
	for i in 5:
		var id:=1+i
		if i>0:w.add_network_player(id,{"class":i,"name":["Mira","Ari","Thora","Borin","Gim"][i],"ready":true})
		var dwarf:FortPlayer=w.players[id]
		dwarf.set_physics_process(false);dwarf.position=at+locs[i];dwarf.target_position=dwarf.position
		dwarf.visual_root.rotation.y=-.12*locs[i].x;dwarf.velocity=Vector3.ZERO;dwarf.nameplate.hide()
		w.home.social.action(id,0,moods[i],1 if i==4 else 0)
	w.hud.hide();w.readability.hide()
	var cam:=Camera3D.new();cam.fov=60;w.add_child(cam);cam.current=true
	cam.position=at+Vector3(-.16,2.44,1.6);cam.look_at(at+Vector3(-.75,1.22,-2.45))
	for i in 38:
		w.clock+=.032
		w.home.tick(.032)
		await process_frame
	check(w.home.social.rigs.size()==5,"five unique performances animate together")
	await photo("Band")
	if "--reel" in OS.get_cmdline_user_args():await reel(cam,at)
	var count:=w.home.items.size()
	var err:=FortSave.write_slot("slot1",w)
	var save:=FortSave.read_slot("slot1")
	check(err=="" and save.error=="","disk checkpoint "+err)
	if not save.has("data"):quit(1);return
	main.queue_free()
	for frame in 6:await process_frame
	main=load("res://scenes/main.tscn").instantiate()
	scene(main);w.set_process(false)
	FortSave.restore(w,save.data);FortSave.restore_player(w,w.local_player())
	await physics_frame
	check(w.home.items.size()==count and w.home.items[1].kind=="Bar","reload taproom and furniture on fresh launch")
	check(w.home.social.poses.is_empty() and w.home.social.games.tables.is_empty(),"performances and card hands end on restart")
	w.clock+=2.;w.home.tick(.1)
	check(w.home.items.size()==count,"restored furnishings stay attached to floors")
	main.queue_free()
	for i in 6:await process_frame
	print("HEARTH40_RESULT ","PASS" if not fails else "FAIL")
	quit(fails)
