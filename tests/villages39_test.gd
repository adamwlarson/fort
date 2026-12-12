extends SceneTree
var w:FortWorld
var fails:=0
var camera:Camera3D
var out:=""
var frame:=0
const NAMES:=["Bramblewick","Coppercross","Starfall"]

func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->void:
	if not ok:fails+=1
	print(("PASS " if ok else "FAIL ")+label)

func clear(a:Vector3,b:Vector3)->bool:
	var query:=PhysicsRayQueryParameters3D.create(a,b,1)
	return w.get_world_3d().direct_space_state.intersect_ray(query).is_empty()

func can_walk(a:Vector3,b:Vector3)->bool:
	var player:=w.local_player()
	var query:=PhysicsShapeQueryParameters3D.new()
	query.shape=player.body_shape.shape
	query.exclude=[player.get_rid()]
	query.collision_mask=1
	query.transform=Transform3D(Basis.IDENTITY,a+Vector3.UP*.841)
	query.motion=b-a
	var space:=w.get_world_3d().direct_space_state
	var fraction:=space.cast_motion(query)
	return fraction.size()==2 and is_equal_approx(fraction[0],1.)

func shot(root_node:Node3D,tag:String,at:Vector3,look:Vector3)->void:
	camera.global_position=root_node.global_position+at
	camera.look_at(root_node.global_position+look)
	FortGround.ensure(w)
	for i in 18:await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out+tag+".png")
	print("SHOT ",tag)

func lighting(dark:bool)->void:
	w.is_night=dark
	for i in 32:FortVista.update_light(w,.36,.42 if dark else .36)

# Cinematic pass through actual settlement ranks. A scripted camera and
# artificial rank changes let the four village upgrades fit in a short clip.
func tour(site:Node3D,tier:int)->void:
	var dest:=out+"frames/"
	DirAccess.make_dir_recursive_absolute(dest)
	var dark:=tier==3
	lighting(dark)
	FortVillages.refresh(site,0 if tier==1 else 4)
	var coffer:Node3D=w.progression.sites[5+tier].chest.find_child("Lid*",true,false)
	coffer.rotation.x=0. if tier==1 else -1.2
	for j in 360:
		var t:=float(j)/359.
		var u:=smoothstep(0.,1.,t)
		var focus:=Vector3(0,3.22,2.9)
		var eye:=Vector3(3.7-u*5.,5.4-u*3.21,-15.+u*4.62)
		if tier==1:
			if j in [36,112,186,257]:FortVillages.refresh(site,1+[36,112,186,257].find(j))
			coffer.rotation.x=-smoothstep(34.,56.,float(j))*1.2
		elif tier==2:
			eye=Vector3(-6.4+u*13.46,7.72-u*.96,-13.58-1.45*sin(PI*u))
			focus=Vector3(0,3.26,2.35)
		else:
			eye=Vector3(-2.81+u*5.64,2.0+u*.43,-11.37+u*1.28)
			focus=Vector3(0,3.37,2.5)
		camera.global_position=site.global_position+eye;camera.look_at(site.global_position+focus)
		await process_frame
		if j%2:continue
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg(dest+"%04d.jpg"%frame,.956)
		frame+=1
	print("TOUR ",tier," frames=",frame)

func capture(site:Node3D,home:FortVillages,tier:int)->void:
	var label:String=NAMES[tier-1]
	w.local_player().position=site.global_position+Vector3(0,.29,-3.)
	lighting(false)
	FortVillages.refresh(site,0)
	await shot(site,label+"Start",Vector3(-8,7,-19),Vector3(0,3,1.5))
	FortVillages.refresh(site,4)
	var start:Vector3=home.machinery[0].rotation
	await shot(site,label+"Day",Vector3(-8,7,-19),Vector3(0,3,1.5))
	check(home.machinery[0].rotation!=start,label+" mechanism rotates")
	await shot(site,label+"Square",Vector3(.8,2.23,-10.12),Vector3(0,3.11,2.68))
	await shot(site,label+"Festival",Vector3(-2.91,3.73,-12.97),Vector3(.08,3.66,3.61))
	await shot(site,label+"Vista",Vector3(2.36,7.42,-13.54),Vector3(0,3.39,2.13))
	await shot(site,label+"Roof",Vector3(8.5,7.,-16.46),Vector3(0,3.,1.86))
	if tier==1:
		await shot(site,label+"Board",Vector3(-1.4,1.86,-4.59),FortVillages.BOARD+Vector3.UP*1.38)
		await shot(site,label+"House",Vector3(.09,1.56,3.29),Vector3(.07,1.35,6.59))
	check(home.citizens.size()==3,label+" returns three residents")
	if not home.citizens.is_empty():
		var courier:Node3D=home.citizens.back().actor
		var old:=courier.position
		for i in 24:await process_frame
		check(courier.position!=old,label+" courier walks through the square")
	lighting(true)
	await shot(site,label+"Dusk",Vector3(1.2,2.19,-10.21),Vector3(.03,3.53,3.22))
	await shot(site,label+"Night",Vector3(-1.74,3.42,-12.),Vector3(0,3.44,3.65))
	await shot(site,label+"High",Vector3(-8.2,6.25,-17.73),Vector3(.01,3.41,1.22))
	if "--film" in OS.get_cmdline_user_args():await tour(site,tier)

func run()->void:
	var main:Node=load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main._solo()
	w=main.world
	w.autosave_enabled=false
	w.expedition.configure(8402)
	w.encounters.unlock(1)
	w.set_process(false)
	w.local_player().set_physics_process(false)
	w.set_hearth_level(2);w.set_hearth_level(3)
	w.hud.hide();w.readability.hide();w.local_player().hide()
	out=ProjectSettings.globalize_path("res://build/village39/")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):out=a.trim_prefix("--out=").trim_suffix("/")+"/"
	var shoot:=DisplayServer.get_name()!="headless" and "--shoot" in OS.get_cmdline_user_args()
	if shoot:
		DirAccess.make_dir_recursive_absolute(out)
		camera=Camera3D.new();camera.far=2350;camera.fov=54;w.add_child(camera);camera.current=true
	for step in 5:await physics_frame
	for i in 3:
		var site:Node3D=w.progression.sites[6+i].node
		var home:=site.get_node("VillageQuarter") as FortVillages
		var label:String=NAMES[i]
		var spot:=site.global_position+Vector3.UP
		check(home.tier==i+1 and home.machinery.size()>0,label+" has its own clockwork")
		check(site.get_node("QuestBoard").position==FortVillages.board_pos(i+1),label+" board matches quest location")
		var walkable:=true
		var solid:=true
		var open_for_dwarves:=true
		for j in 3:
			var pose:Transform3D=home.get_node("Cottage"+str(j)).global_transform
			for x in [-.42,.0,.42]:
				walkable=walkable and clear(pose*Vector3(x,.93,2.76),pose*Vector3(x,.93,-.03))
			open_for_dwarves=open_for_dwarves and can_walk(pose*Vector3(0,0,2.97),pose*Vector3(0,0,-.4))
			solid=solid and not clear(pose*Vector3(1.3,1.38,2.91),pose*Vector3(1.3,1.38,1.))
		check(open_for_dwarves,label+" player capsule can cross each threshold")
		check(walkable and solid,label+" entrances clear and walls solid")
		check(clear(spot+Vector3(0,0,-7.),spot+Vector3(0,0,-1.5)),label+" open lane from roadside to chest")
		check(clear(spot+Vector3(-1.,0,-1.2),spot+FortVillages.BOARD+Vector3.RIGHT*.86),label+" can walk to the board")
		check(not clear(spot+FortVillages.BOARD+Vector3.RIGHT,spot+FortVillages.BOARD-Vector3.RIGHT),label+" noticeboard stops a ray")
		var box:Node3D=w.progression.sites[6+i].chest
		check(box.find_child("Lid*",true,false)!=null and not clear(spot+Vector3.DOWN*.41+Vector3.FORWARD,spot+Vector3.DOWN*.41),label+" coffer has a working hinge and solid front")
		var count:=home.get_child_count()-home.citizens.size()
		var stages:=true
		for level in [0,1,2,3,4,4,9,1,0]:
			FortVillages.refresh(site,level)
			for change in home.changes:
				if change.node.visible!=(level>=change.at):stages=false
			if home.shutters.size()!=3 or home.shutters[0].visible!=(level>0):stages=false
		check(stages and count==home.get_child_count()-home.citizens.size(),label+" rank updates and reloads are reversible")
		if shoot and not home.machinery.is_empty():await capture(site,home,i+1)
	main.queue_free()
	var end:=Time.get_ticks_msec()+540
	while Time.get_ticks_msec()<end:await process_frame
	print("VILLAGES39_RESULT ","PASS" if fails==0 else "FAIL"," failures=",fails)
	quit(1 if fails else 0)
