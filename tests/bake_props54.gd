extends SceneTree
## Fort 54: weld the many loose pieces of each mineral model into one mesh, with simpler versions
## for distance. There is one mesh for each stage of mining, 0 to 6 chunks left. The file holds the
## untouched deposit; the other stages are in its "stages" metadata.
## Run after changing any of these models:
##   Godot --headless --path . --script res://tests/bake_props54.gd
const Deposits:=preload("res://scripts/fort_deposits.gd")
func _initialize()->void:run.call_deferred()

func run()->void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/props"))
	for key in FortArt.WELDED:
		var model:Node3D=(load("res://assets/models/fort/%s.glb"%key) as PackedScene).instantiate()
		root.add_child(model)
		var parts:=model.find_children("*","MeshInstance3D",true,false)
		var stages:=Deposits.bake(model,parts)
		if stages.size()!=7:printerr("Cannot weld ",key);quit(1);return
		var welded:Array=[]
		for stage:ArrayMesh in stages:
			var tool:=SurfaceTool.new();tool.create_from(stage,0)
			tool.index();tool.optimize_indices_for_cache()
			var weld:=ImporterMesh.new()
			weld.add_surface(Mesh.PRIMITIVE_TRIANGLES,tool.commit_to_arrays(),[],{},stage.surface_get_material(0))
			weld.generate_lods(60.,25.,[])
			welded.append(weld.get_mesh())
		var whole:ArrayMesh=welded.pop_back()
		whole.set_meta("stages",welded)
		if ResourceSaver.save(whole,"res://assets/props/%s.res"%key,ResourceSaver.FLAG_COMPRESS)!=OK:quit(1);return
		print("WELDED ",key," pieces=",parts.size()," triangles=",whole.surface_get_array_index_len(0)/3)
		model.free()
	quit()
