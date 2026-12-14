extends SceneTree
## Run after changing a hull model. Reuses the runtime fallback, including asset aliases.
func _initialize()->void:
	FortSolids.bake_hulls=true
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/collision"))
	for key in FortSolids.HULLS:
		var model:=FortArt.asset(key)
		var path:="res://assets/collision/%s.res"%key
		if not model or ResourceSaver.save(FortSolids.shapes[key],path)!=OK:
			push_error("Cannot bake "+key)
			quit(1);return
		model.free()
	quit()
