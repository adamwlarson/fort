extends SceneTree
## Verify all painted modules against the same models used for placement preview.
## --fort-test --shoot builds a stocked two-storey hall through the host piece ledger.
const P:=preload("res://scripts/fort_pieces.gd")
const ART:=preload("res://scripts/fort_piece_art.gd")
var failures:=0
var checked:=0
var main:Node
var w:FortWorld
var b:FortPieces
var camera:Camera3D
var actor:FortPlayer
var out:=""
var anchor:=Vector2i(-7,0)
var film:=false
var frame:=0

func _initialize()->void:run.call_deferred()

func check(condition:bool,why:String)->void:
	if not condition:
		failures+=1
		print("FAIL ",why)

func inspect(kind:String,variant:String,spec:Dictionary)->void:
	var loaded:=ART.make(kind,variant,false,true)
	var label:=kind+variant
	check(loaded!=null,label+" model")
	if not loaded:return
	var body:=loaded.find_child("Crown_*",true,false) as MeshInstance3D
	check(body!=null,label+" painted body")
	if body:
		check(body.mesh.get_surface_count()==1 and body.material_override==FortArt.kiln_buildings,label+" single painted surface")
		var box:=body.transform*body.get_aabb()
		match str(spec.slot):
			"edge":
				check(box.size.x>=3.94 and box.size.x<4.12,label+" width")
				if spec.get("full",false):check(absf(box.end.y-5.)<.12,label+" upper sill")
				if not variant.is_empty():check(absf(box.end.y-float(P.GABLE_HEIGHT[variant]))<.14,label+" peak")
			"deck":
				check(absf(box.end.y)<.03 and box.size.x>=3.99,label+" walking plane")
			"fill":
				if spec.get("shape","")=="stairs":
					check(absf(box.position.z+6.)<.14 and absf(box.end.z-2.)<.14,label+" two tiles")
				if spec.get("roof",false):
					check(box.size.x>=3.98 and box.size.z>=3.98,label+" roof span")
		if spec.get("door",false):
			var leaf:=loaded.find_child("Door",true,false) as MeshInstance3D
			check(leaf!=null,label+" moving leaf")
			if leaf:
				var closed:=leaf.transform*leaf.get_aabb()
				check(absf(closed.get_center().x)<.03 and absf(closed.size.x-2.4)<.08,label+" fitted opening")
				leaf.rotation.y=-1.85
				var opened:=leaf.transform*leaf.get_aabb()
				check(opened.end.x<-.88,label+" swings clear of the opening")
		if kind=="Brazier":check(loaded.has_node("CoalLight"),"animated fire")
		if kind=="BannerPole":check(loaded.has_node("Pennon"),"animated silk")
	loaded.free()
	checked+=1

func run()->void:
	for kind in P.KINDS:
		var spec:Dictionary=P.KINDS[kind]
		if spec.has("station"):continue
		if spec.get("shape","")=="gable":
			for variant in P.GABLE_HEIGHT:inspect(kind,variant,spec)
		else:inspect(kind,"",spec)
	check(checked==35,"all 35 variants")
	if "--shoot" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless":
		await shoot()
	print("WRIGHT38_RESULT ", "PASS" if failures==0 else "FAIL", " variants=",checked)
	quit(0 if failures==0 else 1)

func pk(s:int,x:int,z:int,f:int)->int:
	return P.key(s,anchor.x+x,anchor.y+z,f)

func place(kind:String,s:int,x:int,z:int,f:=0,t:=0)->void:
	var k:=pk(s,x,z,f)
	actor.position=P.place(k)+Vector3(3,4,3)
	w.clock+=.17
	var why:=b.reason(kind,k,t)
	b.request_place(1,{"kind":kind,"key":k,"turn":t})
	check(b.pieces.has(k),"%s [%d,%d] L%d %s"%[kind,x,z,f,why])
	if film:
		if s==P.DECK and f==0:FortGround.ensure(w)
		await arc(3)

func target()->Vector3:return Vector3(anchor.x*4,0,anchor.y*4)

func record(eye:Vector3,focus:Vector3)->void:
	camera.position=target()+eye
	camera.look_at(target()+focus)
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(out+"film/%04d.jpg"%frame,.958)
	frame+=1

func arc(count:int)->void:
	for i in count:
		var t:=clampf(frame/414.,0.,1.)
		var a:=lerpf(-.397,.51,smoothstep(0.,1.,t))
		var eye:=Vector3(sin(a)*33.,13.3-4.7*t,cos(a)*33.)
		await record(eye,Vector3(0,lerpf(1.2,7.25,smoothstep(.03,.81,t)),0))

func enter_hall()->void:
	actor.position=target()+Vector3(0,.6,7)
	for i in 112:
		b.tick(1./30.)
		var t:=smoothstep(.08,.99,i/111.)
		var eye:=Vector3(.76-4.4*smoothstep(.42,1.,t),2.25+.38*t,11.7-8.9*t)
		await record(eye,Vector3(-4.0*smoothstep(.12,.91,t),2.19,-4))
	for i in 38:
		await record(Vector3(-3.64-.62*i/37.,2.63,2.8),Vector3(-4.,2.19,-4))

func capture(key:String,eye:Vector3,centre:Vector3,frames:=14)->void:
	if film and key in ["base","lower"]:return
	camera.position=target()+eye
	camera.look_at(target()+centre)
	for i in frames:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out+key+".png")
	print("SHOT ",key)

func shoot()->void:
	out=ProjectSettings.globalize_path("res://build/wright38/")
	film="--film" in OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(out+"film/")
	main=load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main._solo()
	w=main.world
	w.autosave_enabled=false
	w.expedition.configure(8402)
	actor=w.local_player()
	actor.set_physics_process(false)
	w.set_process(false)
	actor.hide()
	w.hud.hide()
	w.readability.hide()
	w.set_hearth_level(2)
	b=w.pieces
	for item in GameData.RESOURCES:w.shared[item]=10000
	for i in 18:FortVista.update_light(w,.41,.32)
	await process_frame
	camera=Camera3D.new()
	camera.far=2400
	camera.fov=56
	w.add_child(camera)
	camera.current=true
	# The sample lot is cleared first. The building itself goes through request_place.
	for id in w.resource_nodes:
		var r:Dictionary=w.resource_nodes[id]
		var local:Vector3=r.node.position-target()
		if (absf(local.x)<13 and local.z>-9 and local.z<16) or (local.z>=16 and local.z<31 and absf(local.x)<14 and FortForestry.is_tree(r)):
			w.recv_resource(id,0,false)
	for site in w.scenery_keepouts.duplicate():
		var local:Vector3=site.pos-target()
		if absf(local.x)<14 and local.z>-10 and local.z<16:
			if is_instance_valid(site.get("node")):site.node.hide()
			w.scenery_keepouts.erase(site)
	if film:await arc(18)
	for z in range(-1,3):
		for x in range(-2,3):
			await place("Foundation",P.DECK,x,z)
	FortGround.ensure(w)
	await capture("base",Vector3(13,9,23),Vector3(0,1,0))
	for x in range(-2,3):
		await place("StoneGate" if x==0 else "StoneSlit",P.EZ,x,1)
		await place("StoneWall" if x%2==0 else "StoneSlit",P.EZ,x,-2)
	for x in [-3,2]:
		for z in range(-1,2):await place("StoneSlit" if z==0 else "StoneWall",P.EX,x,z)
		await place("StoneColumn",P.CORNER,x,2)
	for x in [-2,1]:await place("WoodPost",P.CORNER,x,2)
	for x in [-1,1]:await place("Brazier",P.FILL,x,2)
	await place("WoodStairs",P.FILL,1,1)
	await place("TradeStall",P.FILL,-1,-1)
	await place("ForestryDesk",P.FILL,0,-1)
	await place("QuarryDesk",P.FILL,-2,-1)
	await place("FieldChest",P.FILL,2,-1)
	for x in [-2,2]:await place("Brazier",P.FILL,x,0)
	for z in [-1,1,2,0]:
		for x in [-2,2,-1,1,0]:
			if x==1 and z==0:continue
			await place("StoneFloor" if z==2 else "WoodFloor",P.DECK,x,z,1)
	await capture("lower",Vector3(15,9,28),Vector3(0,4,0),80)
	for x in range(-2,3):
		await place("WoodDoor" if x==0 else "WoodWindow",P.EZ,x,1,1)
		await place("WoodWall" if x%2==0 else "WoodWindow",P.EZ,x,-2,1)
		await place("Battlement" if abs(x)==2 else "WoodRailing",P.EZ,x,2,1)
	for x in [-3,2]:
		for z in range(-1,2):await place("WoodWindow" if z!=0 else "WoodWall",P.EX,x,z,1)
		await place("Battlement",P.EX,x,2,1)
		await place("BannerPole",P.CORNER,x,2,1)
	for z in [-2,1]:
		for x in range(-1,2):await place("WoodGable",P.EZ,x,z,2)
	for z in range(-1,2):
		for x in [-1,1]:
			await place("ThatchSlope",P.FILL,x,z,2,3 if x<0 else 1)
			await place("SlateSpire" if z!=0 else "SlateRidge",P.FILL,x*2,z,2,1)
		await place("ThatchPeak",P.FILL,0,z,2,1)
	actor.position=target()+Vector3(0,.6,11)
	print("HOUSE ",b.pieces.size()," modules")
	check(b.unsupported().is_empty(),"sample structure fully supported")
	if film:await arc(54)
	await capture("house",Vector3(15,9,32),Vector3(0,6,0),90)
	await capture("front",Vector3(-6,5,29),Vector3(0,6.8,0))
	await capture("back",Vector3(17,14,-29),Vector3(0,6,0))
	await capture("gate",Vector3(3.5,2.6,13),Vector3(0,2.9,6))
	if film:await enter_hall()
	actor.position=target()+Vector3(0,.6,7)
	for j in 6:b.tick(.1)
	await capture("opening",Vector3(1.1,2.18,10),Vector3(0,2.86,5))
	actor.position=target()+Vector3(0,.6,11)
	for j in 6:b.tick(.1)
	await capture("balcony",Vector3(5,8,13),Vector3(-1,8,7))
	await capture("interior",Vector3(-6,2.2,1),Vector3(4,2.6,2))
	await capture("market",Vector3(-3.42,2.78,3.32),Vector3(-4,2.13,-4))
	await capture("stairs",Vector3(-2,2.55,1.94),Vector3(4,2.25,1.84))
	w.is_night=true
	for i in 30:FortVista.update_light(w,.48,.54)
	await capture("night",Vector3(-11,8,31),Vector3(0,6.5,0))
	if film:
		for j in 87:
			var a:=lerpf(-.396,-.058,smoothstep(0.,1.,j/86.))
			await record(Vector3(32.*sin(a),8.+j*.029,32.*cos(a)),Vector3(0,6.5,0))
		print("MOVIE frames=",frame)
	main.queue_free()
	b=null
	await create_timer(.76).timeout
