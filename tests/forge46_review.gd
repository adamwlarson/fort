extends SceneTree
## Render the real forge and equipped crew. Never writes player saves.
var w:FortWorld
var p:FortPlayer
var cam:Camera3D
var out:="res://build/perf46/views/"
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
	var ui=w.hud.outfitter
	w.set_process(false)
	p.position=FortHearthGrowth.workshop(w)+Vector3(1.2,0,.4)
	w.open_forge();await shot("legacy");w.toggle_pause()
	ui.open_panel(0)
	await create_timer(.32).timeout
	await shot("starter")
	ui.submit();await shot("craft")
	w.toast_time=0.;await create_timer(.66).timeout
	for i in range(6,9):w.roads.ranks[i]=1
	w.expedition.bosses_defeated=1
	w.expedition.tales.progress["rime"]=99
	w.set_hearth_level(3)
	for i in 6:
		outfit(p,i)
		ui.choose(0)
		await shot("set%d"%i)
	ui.change(2);ui.pick(4)
	await shot("enchant")
	ui.change(3);ui.pick(2)
	await shot("dye")
	ui.choose(8)
	await shot("tack")
	ui.change(1)
	await shot("refine")
	ui.change(4)
	for i in 8:
		ui.choose(i);await shot("shop%d"%i)
	ui.build()
	await create_timer(.3).timeout
	await shot("build")
	w.hud.house.close_panel()
	w.hud.hide()
	cam=Camera3D.new();cam.far=1900.;w.add_child(cam);cam.current=true;cam.fov=41.
	for id in w.resource_nodes:
		if w.resource_nodes[id].node.position.length()<49.:w.recv_resource(id,0,false)
	var at:=FortGround.on(Vector3(0,0,37),.05)
	for i in 8:
		var pos:=at+Vector3((i%4-1.5)*2.5,0.,(i/4)*-4.)
		var item:={"kind":FortSmith.C.STATIONS[i],"pos":pos,"yaw":.1,"style":0,"slot":0,"name":"Dorrin","stash":{},"rank":i%3+1}
		w.home.install(1+i,item)
		if i>0:w.add_network_player(i+1,{"class":i,"name":"Miner "+str(i+1),"ready":true})
		var player:FortPlayer=w.players[i+1]
		player.set_physics_process(false);player.nameplate.hide()
		player.position=at+Vector3((i-3.5)*1.39,0.,2.31+.2*sin(i))
		player.target_position=player.position;player.target_yaw=0.;player.visual_root.rotation.y=0.
		outfit(player,i%6)
	w.hud.show()
	var original:=p.position
	p.position=w.home.items[2].pos+Vector3.BACK*1.8;w.shared.iron=10;w.shared.mithril=3;w.shared.aether=8
	ui.open_panel(2);ui.change(4)
	await create_timer(.32).timeout
	await shot("improve")
	ui.close_panel();p.position=original;w.hud.hide()
	cam.position=at+Vector3(2.,4.7,12.)
	cam.look_at(at+Vector3.UP)
	await shot("crew")
	cam.position=at+Vector3(-.2,1.5,6.09)
	cam.look_at(at+Vector3(0.,.9,2.4))
	await shot("details")
	for i in range(1,9):
		var d:FortPlayer=w.players[i]
		d.position=at+Vector3(9.8,0.,0.)
		d.target_position=d.position
	p.position=at+Vector3(-.03,0.,1.5)
	p.target_position=p.position;outfit(p,4)
	cam.position=at+Vector3(2.32,2.1,5.13)
	cam.look_at(at+Vector3(0.,1.,.31))
	await shot("workshop")
	p.set_travel_mode(4)
	p.position=at+Vector3(0,6.,1.)
	for j in 18:p._animate(.033);await process_frame
	cam.position=p.position+Vector3(4.94,1.87,3.68)
	cam.look_at(p.position+Vector3.UP*1.37)
	await shot("ride")
	p.set_travel_mode(0)
	if "--bench" in OS.get_cmdline_user_args():
		for i in 8:
			var d:FortPlayer=w.players[i+1]
			d.position=at+Vector3((i-3.5)*1.39,0.,2.31)
			d.target_position=d.position;d.set_physics_process(true)
		w.set_process(true)
		await bench(at,"equipped")
		for d in w.players.values():
			FortSmith.Wear.clear(d.equipment.skeleton)
			d.boons.clear()
		await bench(at,"unequipped")
		for i in 8:outfit(w.players[i+1],i%6)
		await bench(at,"equipped_repeat")
	main.queue_free();await create_timer(.48).timeout
	quit()

func outfit(d:FortPlayer,f:int)->void:
	var b:={"rev":w.smith.book(d).rev+1,"wear":{},"owned":{}}
	for i in 9:
		var id:=f*9+i
		b.wear[i]=id;b.owned[id]=[3,0,0]
	w.smith.receive({d.class_id:b})

func bench(at:Vector3,mode:String)->void:
	var times:=PackedFloat32Array()
	var start:=Time.get_ticks_usec()
	while Time.get_ticks_usec()-start<5000000:
		var before:=Time.get_ticks_usec()
		var t:float=(before-start)*.000001
		cam.position=at+Vector3(sin(t*1.4)*3.,4.,12.)
		cam.look_at(at+Vector3.UP)
		await process_frame
		if t>.8:times.append(.001*(Time.get_ticks_usec()-before))
	times.sort()
	print("FORGE ",mode," samples=",times.size()," median_ms=",times[times.size()/2]," p95_ms=",times[int(times.size()*.95)]," p99_ms=",times[int(times.size()*.99)])
