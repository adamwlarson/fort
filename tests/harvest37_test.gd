extends SceneTree
## Check the same staged mineral geometry and raised floors with and without OpenGL.

var failed:=0
func _initialize()->void:run.call_deferred()

func check(ok:bool,label:String)->void:
	if not ok:failed+=1
	print("PASS " if ok else "FAIL ",label)

func run()->void:
	var main:Node=load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main._solo()
	var w:FortWorld=main.world
	w.autosave_enabled=false
	w.set_process(false)
	w.local_player().set_physics_process(false)
	w.set_hearth_level(3)
	# Allow deferred HUD and terrain setup to finish before forcing state changes.
	for frame in 4:await process_frame
	var mineral_kinds:Dictionary={}
	var rendered:=DisplayServer.get_name()!="headless"
	for id in w.resource_nodes:
		var r:Dictionary=w.resource_nodes[id]
		if FortForestry.is_tree(r) or mineral_kinds.has(r.kind) or id>=29000:continue
		mineral_kinds[r.kind]=id
		var capacity:=FortForestry.capacity(r)
		var chunks:Array=r.node.find_children("HarvestChunk_*","Node3D",true,false)
		var solid:=r.node.find_child("SolidGeometry",true,false) as StaticBody3D
		var complete:=true
		if rendered:
			check(r.has("deposit") and r.node.find_children("*","MeshInstance3D",true,false).size()==1,r.kind+" single mesh")
			if not r.has("deposit"):continue
		var previous:=0
		for stage in 7:
			w.recv_resource(id,stage*capacity/6,false)
			var count:=0
			for chunk in chunks:
				if chunk.visible:count+=1
			complete=complete and count==stage and r.node.visible==(stage>0) and solid!=null and (solid.collision_layer!=0)==(stage>0)
			if rendered:
				var triangles:int=r.deposit.mesh.surface_get_array_index_len(0)/3
				complete=complete and triangles>previous
				previous=triangles
		check(complete,r.kind+" depletion through regrowth retains chunk visibility, geometry and collision")
		w.recv_resource(id,capacity/2,false)
	var state:=w.full_state()
	for id in mineral_kinds.values():w.recv_resource(id,0,false)
	w.recv_full(state)
	for id in mineral_kinds.values():
		var r:Dictionary=w.resource_nodes[id]
		var valid:bool=r.amount==FortForestry.capacity(r)/2 and r.node.visible
		if rendered:valid=valid and r.has("deposit") and r.deposit.mesh==FortGround.Deposits.variants[r.deposit_key][3]
		check(valid,r.kind+" restores partial depletion from full state")
	check(mineral_kinds.size()>=4,"stone, iron, crystal and aether covered")

	# Use explicit positions to avoid depending on a particular scattering seed.
	var plant:=MultiMeshInstance3D.new()
	plant.multimesh=MultiMesh.new()
	plant.multimesh.mesh=BoxMesh.new()
	plant.multimesh.transform_format=MultiMesh.TRANSFORM_3D
	plant.multimesh.instance_count=2
	plant.multimesh.set_instance_transform(0,Transform3D(Basis.IDENTITY,Vector3(18,0,5)))
	plant.multimesh.set_instance_transform(1,Transform3D(Basis.IDENTITY,Vector3(32,0,5)))
	w.add_child(plant)
	FortGround.ground_batch(plant,42.,.025)
	var r:Dictionary=w.castle.rooms["0:0:0"].duplicate(true)
	r.x=1
	r.kind="Courtyard"
	w.castle.rooms["1:0:0"]=r
	w.castle.revision+=1
	FortGround.ensure(w)
	# The dummy rendering server has no MultiMesh storage. Check the exclusion
	# footprint there, then verify the actual per-instance transforms in OpenGL.
	check(FortGround._paved(Vector3(18,0,5)) and not FortGround._paved(Vector3(32,0,5)),"room reserves only its own footprint")
	if rendered:
		check(plant.multimesh.get_instance_transform(0).origin.y< -1 and plant.multimesh.get_instance_transform(1).origin.y> -1,"room hides only the plants under the floor")
	w.castle.rooms.erase("1:0:0")
	w.castle.revision+=1
	FortGround.ensure(w)
	check(not FortGround._paved(Vector3(18,0,5)),"dismantling clears the exclusion")
	if rendered:
		check(is_equal_approx(plant.multimesh.get_instance_transform(0).origin.y,FortGround.height(18.,5.)+.025),"dismantling restores the meadow")
	main.queue_free()
	if rendered:
		var shutdown:=Time.get_ticks_msec()
		while Time.get_ticks_msec()-shutdown<550:await process_frame
	else:await process_frame
	print("HARVEST37_RESULT ","PASS" if failed==0 else "FAIL")
	quit(1 if failed else 0)
