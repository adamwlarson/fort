class_name FortWarmup
extends RefCounted

## Fort 54: the first raider of each kind used to stop the game for up to half a second while its
## model was read from disk and its shaders were compiled. Models now load on a spare thread from
## the title screen on, and everything a raid draws is drawn once behind the loading curtain.
const RAID:=["Raider","EmberRunner","Brute","Ashwing","Briarhart","Sapper","Cinderlobber","FireArcher","Gloamwing","Bombwing","Prowler","Shieldguard","Hexer","Colossus"]
static var queue:PackedStringArray=[]
static var warmed:=false

static func model_path(kind:String)->String:
	return "res://assets/models/fort/%s.glb"%("kiln_"+FortArt.KILN_CAST[kind] if FortArt.KILN_CAST.has(kind) else kind.to_lower())

## Title screen: ask for the raid's models, and let collect() hand over each one when it is ready.
static func request()->void:
	if DisplayServer.get_name()=="headless" or not queue.is_empty():return
	for kind in RAID:
		var path:=model_path(kind)
		if FortArt.scene_cache.has(path) or not ResourceLoader.exists(path):continue
		if ResourceLoader.load_threaded_request(path)==OK:queue.append(path)

static func collect()->void:
	for i in range(queue.size()-1,-1,-1):
		if ResourceLoader.load_threaded_get_status(queue[i])==ResourceLoader.THREAD_LOAD_IN_PROGRESS:continue
		var scene:=ResourceLoader.load_threaded_get(queue[i]) as PackedScene
		if scene and not FortArt.scene_cache.has(queue[i]):FortArt.scene_cache[queue[i]]=scene
		queue.remove_at(i)

## Draw one of everything beside the hearth, a kind a frame so the curtain keeps moving.
static func run(world:FortWorld)->void:
	if DisplayServer.get_name()=="headless" or not world.is_inside_tree():return
	collect()
	var stage:=Node3D.new();stage.name="Warmup";world.add_child(stage)
	stage.position=Vector3(0,FortCastle.BASE,9)
	var camera:=Camera3D.new();camera.position=Vector3(0,1.6,5.5);camera.fov=70;stage.add_child(camera)
	var before:=world.get_viewport().get_camera_3d()
	camera.make_current()
	_effects(stage,world)
	await RenderingServer.frame_post_draw
	for kind in RAID:
		if not is_instance_valid(world) or not is_instance_valid(stage):return
		var model:=FortArt.make_enemy(kind)
		stage.add_child(model)
		var meshes:=model.find_children("*","MeshInstance3D",true,false)
		var anim:=FortPlayer.find_animation(model)
		if anim and world.crowd.enabled and world.crowd.MODELS.has(kind) and not meshes.is_empty():
			world.crowd.prepare(world.enemy_root,kind,meshes[0],anim,Transform3D(Basis.IDENTITY,stage.position+Vector3.RIGHT))
		# The same body again as it looks when it is struck, and when it draws back to strike.
		var struck:=FortArt.make_enemy(kind);struck.position.x=-1.
		stage.add_child(struck)
		for part in struck.find_children("*","MeshInstance3D",true,false):
			part.material_overlay=FortFire.flash()
			if FortArt.KILN_CAST.has(kind):part.material_override=FortArt.kiln_windup
		await RenderingServer.frame_post_draw
		if is_instance_valid(model):model.queue_free()
		if is_instance_valid(struck):struck.queue_free()
	if not is_instance_valid(stage):return
	stage.queue_free()
	if is_instance_valid(before) and before.is_inside_tree():before.make_current()
	warmed=true

static func _effects(stage:Node3D,world:FortWorld)->void:
	var number:=Visuals.label_3d("0123456789",Color("#f5d3a0"),0);number.font_size=28;stage.add_child(number)
	var spots:=[world.kiln.plume_mesh(),FortParticles.quad(Vector2(.4,.4)),FortParticles.quad(Vector2(.4,.4),true)]
	for i in spots.size():
		var node:=MeshInstance3D.new();node.mesh=spots[i];node.position=Vector3(i-1,1.,0);stage.add_child(node)
	var chip:=MeshInstance3D.new();chip.mesh=BoxMesh.new();chip.material_override=Visuals.material(Color("#f5d3a0"));chip.position.y=.4;stage.add_child(chip)
	var ring:=MeshInstance3D.new();var torus:=TorusMesh.new();torus.rings=24;torus.ring_segments=6;ring.mesh=torus
	var glow:=Visuals.material(Color(1,.8,.5,.7));glow.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;glow.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;ring.material_override=glow;stage.add_child(ring)
	if world.kiln.chips:
		var porcelain:=MeshInstance3D.new();porcelain.mesh=world.kiln.chips;porcelain.position=Vector3(1,.6,1);stage.add_child(porcelain)
	for kind in FortShell.ARC:
		var shell:=FortShell.make(kind);shell.position=Vector3(FortShell.ARC.keys().find(kind)-1,1.5,0);stage.add_child(shell)
	var bolt:=FortArt.asset("bolt")
	if bolt:stage.add_child(bolt)
