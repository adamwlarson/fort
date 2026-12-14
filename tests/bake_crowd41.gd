extends SceneTree
## Bake the imported walk and idle bindings into a texture. Indexing by
## binding (rather than bone) preserves the inverse bind of each mesh.
func _initialize()->void:run.call_deferred()

func run()->void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/crowd"))
	for kind in ["Raider","Brute","EmberRunner","Sapper","Prowler","Ashwing","Shieldguard","FireArcher","Cinderlobber","Bombwing","Hexer"]:
		var model:=FortArt.make_enemy(kind)
		root.add_child(model)
		var anim:=FortPlayer.find_animation(model)
		var rig:Skeleton3D=model.find_children("*","Skeleton3D",true,false)[0]
		var body:MeshInstance3D=model.find_children("*","MeshInstance3D",true,false)[0]
		var mesh:=body.mesh
		if not body.transform.is_equal_approx(Transform3D.IDENTITY) or not rig.global_transform.is_equal_approx(Transform3D.IDENTITY) or mesh.get_surface_count()!=1:
			printerr("Check mesh space ",kind);quit(1);return
		var skin:=body.skin
		var bones:=PackedInt32Array()
		for i in skin.get_bind_count():
			var bind:=skin.get_bind_bone(i)
			if bind<0:bind=rig.find_bone(skin.get_bind_name(i))
			if bind<0:quit(1);return
			bones.append(bind)
		var spans:=PackedInt32Array()
		var rows:=0
		for clip in ["Idle","Walk"]:
			var samples:=ceili(anim.get_animation(clip).length*60.)
			spans.append(samples);rows+=samples+1
		var data:=Image.create_empty(3*bones.size(),rows,false,Image.FORMAT_RGBAF)
		var row:=0
		for index in 2:
			var clip:String=["Idle","Walk"][index]
			var length:=anim.get_animation(clip).length
			anim.play(clip,0.)
			for j in spans[index]+1:
				anim.seek(j*length/spans[index],true)
				rig.force_update_all_bone_transforms()
				for i in bones.size():
					var b:=rig.get_bone_global_pose(bones[i])*skin.get_bind_pose(i)
					for k in 3:
						data.set_pixel(i*3+k,row,Color(b.basis.x[k],b.basis.y[k],b.basis.z[k],b.origin[k]))
				row+=1
		var a:=mesh.surface_get_arrays(0)
		var ids:PackedInt32Array=a[Mesh.ARRAY_BONES]
		var weights:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS]
		var count:int=a[Mesh.ARRAY_VERTEX].size()
		if ids.size()!=count*4:quit(1);return
		a[Mesh.ARRAY_BONES]=null;a[Mesh.ARRAY_WEIGHTS]=null
		var flags:=0
		var kiln:=FortArt.KILN_CAST.has(kind)
		if kiln:
			var uv:=PackedVector2Array();uv.resize(count)
			for i in count:
				var ix:=i*4
				while ix<i*4+4 and weights[ix]<.9999:ix+=1
				if ix==i*4+4:quit(1);return
				uv[i]=Vector2(ids[ix],0.)
			a[Mesh.ARRAY_TEX_UV2]=uv
		else:
			a[Mesh.ARRAY_CUSTOM0]=PackedFloat32Array(Array(ids))
			a[Mesh.ARRAY_CUSTOM1]=weights
			flags=(Mesh.ARRAY_CUSTOM_RGBA_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)|(Mesh.ARRAY_CUSTOM_RGBA_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
		var batch:=ArrayMesh.new()
		batch.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],{},flags)
		batch.set_meta("poses",ImageTexture.create_from_image(data))
		batch.set_meta("steps",spans)
		if not kiln:
			var mat:=mesh.surface_get_material(0) as StandardMaterial3D
			print("SURFACE ",kind," rough=",mat.roughness," spec=",mat.metallic_specular," cull=",mat.cull_mode," normal=",mat.normal_enabled," emitting=",mat.emission_enabled)
		var path:String="res://assets/crowd/"+kind+".res"
		if ResourceSaver.save(batch,path,ResourceSaver.FLAG_COMPRESS)!=OK:quit(1);return
		print("BAKED ",kind," vertices=",count," rows=",row)
		model.free()
	quit()
