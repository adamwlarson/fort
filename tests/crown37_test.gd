extends SceneTree
## Plan, supply, work, level, rebuild and cancel through the real room ledger.
var fails:=0
var w:FortWorld
var c:FortCastle
var p:FortPlayer
var camera:Camera3D
var video:=false
var frame:=0
var out:=""
func _initialize()->void:run.call_deferred()
func check(ok:bool,what:String)->void:
	print(("PASS " if ok else "FAIL ")+what)
	if not ok:fails+=1
func pulse(k:String,dt:=.77)->void:
	w.clock+=dt
	c.work(1,k)
func draw(n:int,tag:="")->void:
	if DisplayServer.get_name()=="headless":return
	for i in n:
		if video:
			var centre:=Vector3(0,2,0) if frame<123 else Vector3(18,1.83,1.) if frame<400 else Vector3(16,2.61,0)
			var spin:=.00064 if frame<123 or frame>=400 else -.00048
			camera.position=centre+(camera.position-centre).rotated(Vector3.UP,spin)
			camera.look_at(centre)
		await process_frame
		if video and i%2==0:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg(out+"frame%04d.jpg"%frame,.963)
			frame+=1
	if not tag.is_empty():
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out+tag+".png")

func run()->void:
	video="--film" in OS.get_cmdline_user_args()
	out=ProjectSettings.globalize_path("res://build/vale/raise/")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture="):out=arg.trim_prefix("--capture=").trim_suffix("/")+"/"
	if DisplayServer.get_name()!="headless":DirAccess.make_dir_recursive_absolute(out)
	var main:Node=load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main._solo()
	w=main.world
	w.autosave_enabled=false
	p=w.local_player()
	c=w.castle
	w.set_process(false)
	p.set_physics_process(false)
	w.hud.hide()
	w.readability.hide()
	w.expedition.configure(8402)
	w.encounters.unlock(1)
	if w.pieces.pieces.is_empty():w.pieces.starter()
	for i in 18:FortVista.update_light(w,.42,.34)
	await process_frame
	for res in GameData.RESOURCES:w.shared[res]=6000
	camera=Camera3D.new()
	camera.position=Vector3(9,10.3,22.5)
	camera.far=2400
	camera.fov=63
	w.add_child(camera)
	camera.current=true
	camera.look_at(Vector3(0,2,0))
	p.position=Vector3(0,.6,2)
	await draw(42,"arrival")
	for level in range(1,4):
		w.clock+=2
		w._upgrade_hearth(1,level)
		check(w.hearth_level==level+1,"paid hearth rank %d"%(level+1))
		await draw(68,"tier%d"%(level+1))
	check(w.get_node("Hearthhold/HearthGrowth").find_children("CrownTower*","Node3D",true,false).size()==4,"four intact corner towers")
	check(w.get_node("Hearthhold/HearthGrowth").find_children("Gallery*","Node3D",true,false).size()==1,"first gallery built over the approach")
	var k:="1:0:0"
	var start:="0:0:0"
	var target:={"x":1,"z":0,"floor":0}
	p.position=c.rooms[start].sign
	c.plan(1,start,target,"Merchant",c.revision)
	check(c.rooms.has(k),"merchant wing starts at real sign")
	if not c.rooms.has(k):
		print("BLOCKED ",c.plan_reason(start,target,"Merchant"))
		quit(1)
		return
	var r:Dictionary=c.rooms[k]
	p.position=r.sign+Vector3(1.,.05,-.87)
	camera.position=Vector3(14,5.27,-13.2)
	camera.look_at(Vector3(18,1.83,1.))
	FortGround.ensure(w)
	await draw(40,"site")
	var wood:int=w.shared.wood
	pulse(k)
	check(w.shared.wood==wood-65 and r.work==0 and not c.needs_supplies(r),"one exact charge before labor")
	await draw(46,"footings")
	var stages:Dictionary={}
	for i in 39:
		if r.complete:break
		var prev:float=r.work
		pulse(k)
		if i==3:
			check(is_equal_approx(r.work-prev,2.5),"fourth hit earns twice the solo work")
			c.work(1,k)
			check(is_equal_approx(r.work-prev,2.5),"duplicate request cannot trigger extra work")
		if i==4:
			pulse(k,2.)
			check(c.strokes[k].count==1,"a pause restarts the build rhythm")
		var st:=FortCastleArt.Crown.stage(c,r)
		if not stages.has(st):
			stages[st]=true
			await draw(50,"stage%d"%st)
		else:await draw(12)
	check(r.complete and w.shared.wood==wood-65,"finished once with no repeat charge")
	check(stages.has(1) and stages.has(2) and stages.has(3) and stages.has(4),"all four construction stages reached")
	await draw(61,"guild")
	check(c.visuals[k].has_node("Guildwork/Bazaar") and not c.visuals[k].has_node("Scaffolding"),"finished structure replaces temporary framework")
	p.position=r.sign+Vector3(.65,.02,1.)
	camera.position=Vector3(30,12.5,-22.1)
	camera.look_at(Vector3(16,2.61,0))
	for rank in [2,3,4]:
		c.begin_task(1,k,"upgrade_room",c.revision)
		for i in 31:
			if r.task=="":break
			pulse(k)
		check(FortCastleFeatures.level(r)==rank and FortCastleFeatures.healthy(r),"merchant wing reaches rank %d"%rank)
		await draw(64,"wing%d"%rank)
	var n:=c.visuals[k] as Node3D
	check(n.find_children("Turret*","Node3D",true,false).size()>=2 and n.find_children("Belfry*","Node3D",true,false).size()>=2,"upper lanterns and gilded spires reach mastery")
	# A lower-level neighbour cannot leave an unsupported arch at a shared corner.
	var low:=r.duplicate(true)
	low.x=2
	low.level=1
	c.rooms["2:0:0"]=low
	var high_mask:=FortCastleArt.Crown.plan(c,r)
	var low_mask:=FortCastleArt.Crown.plan(c,low)
	check((high_mask&9)==9 and (low_mask&6)==0,"the taller wing supports both shared corners")
	c.rooms.erase("2:0:0")
	var count:=n.get_child_count()
	c.rebuild()
	check(c.visuals[k]==n and count==n.get_child_count(),"same revision keeps stable room geometry")
	c.begin_task(1,k,"walls",c.revision)
	pulse(k)
	c.cancel(1,k,c.revision)
	check(not c.visuals[k].has_node("Scaffolding") and not c.strokes.has(k),"cancelling clears scaffold and streak")
	await draw(100,"complete")
	check(not w.has_node("Crowning"),"completion wave releases")
	w.expedition.bell=FortExpedition.Bell.BROKEN
	w.expedition.update_bell()
	var meshes:=w.expedition.bell_visual.find_children("*","MeshInstance3D",true,false)
	var clear:=not meshes.is_empty()
	for mesh in meshes:
		if mesh.visibility_range_begin<3.:clear=false
	check(clear,"first dawn bell and its supports clear the chase camera")
	main.queue_free()
	await process_frame
	await process_frame
	print("CROWN37_RESULT ", "PASS" if fails==0 else "FAIL", " frames=",frame)
	quit(1 if fails else 0)
