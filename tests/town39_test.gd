extends SceneTree
## Use the normal host ledger and a cleared, funded site to exhibit the six plans.
const P:=preload("res://scripts/fort_pieces.gd")
var fails:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,why:String)->void:
	if not ok:fails+=1
	print("PASS " if ok else "FAIL ",why)

func run()->void:
	var out:="res://build/roads/outpost/"
	var film:=false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):out=a.trim_prefix("--out=").trim_suffix("/")+"/"
		if a=="--film":film=true
	var main:Node=load("res://scenes/main.tscn").instantiate()
	root.add_child(main);main._solo()
	var w:FortWorld=main.world;var p:=w.local_player();var b:=w.pieces
	w.set_process(false);w.autosave_enabled=false;p.set_physics_process(false)
	w.set_hearth_level(3);w.hud.hide();w.readability.hide();p.hide()
	for key in GameData.RESOURCES:w.shared[key]=900
	# Clear harvest nodes in the showcase area. Search with the actual plan
	# rules so no protected landmark is displaced, even on a different seed.
	for id in w.resource_nodes:
		if w.resource_nodes[id].node.position.length()<62.:w.recv_resource(id,0,false)
	var anchor:=-1
	var center:=Vector3.ZERO
	for z in range(-10,10):
		for x in range(-10,11):
			var k:=P.key(P.DECK,x,z,0)
			var at:=P.place(k)
			if at.length()<24. or at.length()>44.:continue
			p.position=at+Vector3.BACK*8.
			if b.plans.inspect(b.plans.recipe(0,k,0),1).why=="":anchor=k;center=at;break
		if anchor>=0:break
	check(anchor>=0,"cleared plot fits")
	if anchor<0:quit(1);return
	var tile:=P.unpack(anchor)
	w.clock+=1.;w.request_action("piece_plan",{"anchor":anchor,"plan":0})
	w.clock+=1.;w.request_action("piece_undo")
	check(b.pieces.is_empty() and p.xp==0,"refunded build earns no XP")
	w.clock+=1.;w.request_action("piece_plan",{"anchor":anchor,"plan":0})
	# An unlocked plan cannot be placed by a different settlement.
	var first:=P.key(P.FILL,tile[1]-1,tile[2]-1,0)
	w.clock+=1.;w.request_action("piece_place",{"key":first,"kind":"HarvestMill"})
	check(b.stations.is_empty(),"a locked model is rejected")
	for id in w.roads.VILLAGES:
		w.roads.rescue(id)
		w.roads.ranks[id]=4
	w.roads.changed()
	for i in 6:
		var kind:String=["HarvestMill","ClockTower","StarOrrery","RoadMarket","SpringWell","StarLantern"][i]
		var k:=P.key(P.FILL,tile[1]-1+(i%3),tile[2]-1+2*(i/3),0)
		w.clock+=1.
		var why:=b.reason(kind,k,0)
		b.request_place(1,{"kind":kind,"key":k,"turn":0})
		check(b.pieces.has(k),"placed "+kind+" "+why)
	w.clock+=36.;w.roads.tick()
	check(p.xp==15,"nine court pieces and six buildings grant 15 XP")
	w.roads.tick();check(p.xp==15,"settled building XP is only paid once")
	var baseline:=w.shared.duplicate()
	w.roads.dawn()
	for key in ["wood","stone","crystal","iron","aether","gold"]:
		check(w.shared.get(key,0)>baseline.get(key,0),key+" delivery")
	var save:=FortSave.capture(w)
	check(FortSave.validate(save)=="","six village plans survive checkpoint validation")
	if DisplayServer.get_name()!="headless":
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
		var cam:=Camera3D.new();cam.fov=47.;w.add_child(cam);cam.current=true
		for n in 2:
			w.is_night=n==1
			for j in 36:FortVista.update_light(w,.28,.4)
			var count:=180 if film else 1
			for j in count:
				var yaw:float=(-.46+.91*float(j)/count) if film else -.32
				cam.position=center+Vector3(0,7.2,14.8).rotated(Vector3.UP,yaw)
				cam.look_at(center+Vector3.UP*1.97)
				for frame in (48 if j==0 else 2):await process_frame
				await RenderingServer.frame_post_draw
				if j==count/2:root.get_texture().get_image().save_png(out+["day","night"][n]+".png")
				if film:root.get_texture().get_image().save_jpg(out+"frame%04d.jpg"%(j+count*n),.96)
	main.queue_free()
	var until:=Time.get_ticks_msec()+500
	while Time.get_ticks_msec()<until:await process_frame
	print("TOWN39_RESULT ","PASS" if not fails else "FAIL")
	quit(1 if fails else 0)
