extends RefCounted

## Each mineral glTF consists of a rock bed and six independently depleted chunks.
## They are static, untextured meshes with the same finish. Bake all their facets into
## one shared surface per visible harvest state, retaining the original convex hull
## and six logical chunk markers used for gathering, replication and regrowth.
static var variants:Dictionary={}

static func prepare(resource:Dictionary)->void:
	var node:Node3D=resource.node
	if node.get_child_count()==0:return
	var model:=node.get_child(0) as Node3D
	if not model or not model.has_meta("solid_asset"):return
	var chunks:=model.find_children("HarvestChunk_*","Node3D",true,false)
	if chunks.size()!=6:return
	# Include the resource kind so differently painted variants never share a bake.
	var key:=str(model.get_meta("solid_asset"))+"/"+str(resource.kind)
	var parts:=model.find_children("*","MeshInstance3D",true,false)
	var merged:MeshInstance3D
	if parts.size()==1 and parts[0].mesh.has_meta("stages"):
		# Welded ahead of time by tests/bake_props54.gd.
		merged=parts[0]
		if not variants.has(key):variants[key]=(merged.mesh.get_meta("stages") as Array)+[merged.mesh]
		parts.clear()
	else:
		if not variants.has(key):variants[key]=bake(model,parts)
		if variants[key].is_empty():return
		merged=MeshInstance3D.new()
		merged.name="Mineral"
		model.add_child(merged)
	# Beyond two full terrain chunks the deposit is only a few pixels across.
	merged.visibility_range_end=192.
	merged.visibility_range_end_margin=12.
	for part in parts:part.free()
	resource.deposit=merged
	resource.deposit_key=key
	show_chunks(resource,ceili(6.*resource.amount/FortForestry.capacity(resource)))

static func show_chunks(resource:Dictionary,count:int)->void:
	var merged:MeshInstance3D=resource.deposit
	var mesh:Mesh=variants[resource.deposit_key][clampi(count,0,6)]
	if merged.mesh!=mesh:merged.mesh=mesh

static func bake(model:Node3D,parts:Array[Node])->Array:
	var layers:Array=[[],[],[],[],[],[],[]]
	for part in parts:
		var parent:=part.get_parent()
		while parent!=model and not parent.name.begins_with("HarvestChunk_"):
			parent=parent.get_parent()
		var layer:=0 if parent==model else str(parent.name).get_slice("_",1).to_int()+1
		layers[layer].append(part)
	var positions:=PackedVector3Array()
	var normals:=PackedVector3Array()
	var indices:=PackedInt32Array()
	var colors:=PackedColorArray()
	var material:StandardMaterial3D
	var meshes:Array=[]
	var inverse:=model.global_transform.affine_inverse()
	for layer in layers:
		for part:MeshInstance3D in layer:
			var pose:=inverse*part.global_transform
			var normal_basis:=pose.basis.inverse().transposed()
			for surface in part.mesh.get_surface_count():
				var source:=part.get_active_material(surface) as StandardMaterial3D
				if not source or source.albedo_texture or source.vertex_color_use_as_albedo:return []
				if not material:
					material=source.duplicate()
					material.albedo_color=Color.WHITE
					material.vertex_color_use_as_albedo=true
					material.vertex_color_is_srgb=true
				elif source.roughness!=material.roughness or source.metallic!=material.metallic or source.emission!=material.emission:
					return []
				var arrays:=part.mesh.surface_get_arrays(surface)
				var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
				var directions:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
				var start:=positions.size()
				positions.append_array(pose*vertices)
				for normal in directions:
					normals.append((normal_basis*normal).normalized())
					colors.append(source.albedo_color)
				if arrays[Mesh.ARRAY_INDEX]!=null:
					for index in arrays[Mesh.ARRAY_INDEX]:indices.append(start+index)
				else:
					for index in vertices.size():indices.append(start+index)
		if positions.is_empty():return []
		var combined:Array=[]
		combined.resize(Mesh.ARRAY_MAX)
		combined[Mesh.ARRAY_VERTEX]=positions
		combined[Mesh.ARRAY_NORMAL]=normals
		combined[Mesh.ARRAY_COLOR]=colors
		combined[Mesh.ARRAY_INDEX]=indices
		var mesh:=ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,combined)
		mesh.surface_set_material(0,material)
		meshes.append(mesh)
	return meshes
