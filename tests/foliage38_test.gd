extends SceneTree
## Move the observing camera while the world is paused. This keeps the art review,
## fast travel and respawn paths independent of player simulation and loading order.
var failures:=0
func _initialize()->void:run.call_deferred()

func check(ok:bool,message:String)->void:
	if not ok:failures+=1
	print(("PASS " if ok else "FAIL ")+message)

func observe(flora:FortFoliage,camera:Camera3D,at:Vector3)->PackedFloat32Array:
	camera.position=at
	# Drive the same main-thread work queue without requiring 100 rendered frames.
	for i in 142:flora._process(.016)
	var data:=PackedFloat32Array()
	for center:Vector3 in flora.live:
		var patch:Node3D=flora.live[center]
		if not patch:continue
		var mesh:=patch.get_node("GrassPatch") as MultiMeshInstance3D
		for i in mini(mesh.multimesh.instance_count,3):
			var p:=mesh.multimesh.get_instance_transform(i).origin+center
			data.append_array(PackedFloat32Array([p.x,p.y,p.z]))
	return data

func run()->void:
	var main:Node=load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main._solo()
	var w:FortWorld=main.world
	w.autosave_enabled=false
	w.expedition.configure(3434)
	w.set_hearth_level(3)
	w.set_process(false)
	w.local_player().set_physics_process(false)
	var camera:=Camera3D.new()
	w.add_child(camera)
	camera.current=true
	var band:=w.frontier.get_node("OuterMarchTier3")
	var flora:=band.get_node_or_null("LivingGroundcover") as FortFoliage
	if DisplayServer.get_name()=="headless":
		check(not flora,"dedicated hosts skip cosmetic tiles")
		FortFoliage.clump_mesh()
		flora=FortFoliage.new()
		flora.world=w
		flora.inner=154.
		flora.outer=240.
		flora.seed_value=1203
		flora.biome="frost"
		band.add_child(flora)
		flora._prepare()
	flora.set_process(false)
	var a:=Vector3(0,4,-199)
	var first:=observe(flora,camera,a)
	var count:=FortGround.grounded.size()
	check(not first.is_empty() and flora.pending.is_empty(),"near tiles load around the camera")
	check(flora.live.size()<140,"an entire ring never becomes resident")
	var south:=observe(flora,camera,Vector3(0,6,198))
	check(not south.is_empty() and south!=first,"moving to another sector refreshes the plants")
	var again:=observe(flora,camera,a)
	check(again==first,"evicted grass returns at identical coordinates")
	check(FortGround.grounded.size()==count,"eviction releases the terrain batch registrations")
	for i in 14:await process_frame
	main.queue_free()
	var done:=Time.get_ticks_msec()+550
	while Time.get_ticks_msec()<done:await process_frame
	print("FOLIAGE38_RESULT ", "PASS" if failures==0 else "FAIL")
	quit(1 if failures else 0)
