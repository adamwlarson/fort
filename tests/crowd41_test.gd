extends SceneTree
## Compare the baked binding data against live skeletons. With the renderer
## active also compare silhouettes and paint at fixed times with identical lights.
const Crowd=preload("res://scripts/fort_crowd.gd")
var failures:=0
var out:=""
var rendered:=false
func _initialize()->void:run.call_deferred()

func check(ok:bool,msg:String)->void:
	if not ok:failures+=1
	print("PASS " if ok else "FAIL ",msg)

func capture(label:String)->Image:
	for i in 3:await process_frame
	await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	if out!="":img.save_png(out+"/"+label+".png")
	return img

func run()->void:
	rendered=DisplayServer.get_name()!="headless"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):out=arg.trim_prefix("--out=")
	if out!="":DirAccess.make_dir_recursive_absolute(out)
	var stage:=Node3D.new();root.add_child(stage)
	var cam:=Camera3D.new();cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.size=9.;cam.position=Vector3(0,3.,12.)
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("#152340")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color.WHITE
	env.ambient_light_energy=.62
	cam.environment=env;stage.add_child(cam)
	var light:=DirectionalLight3D.new();stage.add_child(light)
	light.rotation_degrees=Vector3(-35,-52,0)
	var crowd:=Crowd.new()
	var actors:=[]
	var index:=0
	for kind in Crowd.MODELS:
		var body:=Node3D.new();stage.add_child(body)
		body.position=Vector3((index%6-2.5)*2.6,4. if index<6 else 0.,0)
		body.rotation.y=.4
		index+=1
		var model:=FortArt.make_enemy(kind);body.add_child(model)
		var anim:=FortPlayer.find_animation(model)
		anim.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		var rig:Skeleton3D=model.find_children("*","Skeleton3D",true,false)[0]
		var surface:MeshInstance3D=model.find_children("*","MeshInstance3D",true,false)[0]
		var mesh:ArrayMesh=Crowd.MODELS[kind]
		var spans:PackedInt32Array=mesh.get_meta("steps")
		var data:Image=mesh.get_meta("poses").get_image()
		var valid:bool=surface.mesh.surface_get_array_len(0)==mesh.surface_get_array_len(0)
		for i in 2:
			var clip:String=["Idle","Walk"][i]
			anim.play(clip,0.)
			for j in [0,spans[i]/3,spans[i]-1]:
				anim.seek(anim.current_animation_length*j/spans[i],true)
				rig.force_update_all_bone_transforms()
				var row:int=j+(spans[0]+1 if i else 0)
				for b in surface.skin.get_bind_count():
					var bone:=rig.find_bone(surface.skin.get_bind_name(b))
					var x:=rig.get_bone_global_pose(bone)*surface.skin.get_bind_pose(b)
					for k in 3:
						var actual:=data.get_pixel(3*b+k,row)
						var expected:=Color(x.basis.x[k],x.basis.y[k],x.basis.z[k],x.origin[k])
						if not actual.is_equal_approx(expected):valid=false
		check(valid,kind+" matches original geometry and sampled bindings")
		var e:={"camp":-1,"kind":kind,"node":body,"anim":anim,"visual":model,"rigged":true}
		crowd.bind(stage,e)
		actors.append(e)
	if rendered:
		for pose in 2:
			var clip:String=["Idle","Walk"][pose]
			for e in actors:
				e.anim.play(clip,0.)
				e.anim.seek(e.anim.current_animation_length*.36,true)
				crowd.take(e.batch_actor,pose,1600.,pose*2.,0.,true)
			crowd.draw()
			var original:=await capture(clip+"_original")
			for e in actors:check(crowd.take(e.batch_actor,pose,1600.,pose*2.+1.,0.,true),e.kind+" joins "+clip)
			crowd.draw()
			var batched:=await capture(clip+"_batch")
			var mismatch:=0;var shown:=0
			var bg:=original.get_pixel(0,0)
			for y in range(0,original.get_height(),2):
				for x in range(0,original.get_width(),2):
					var a:=original.get_pixel(x,y);var b:=batched.get_pixel(x,y)
					if a==bg and b==bg:continue
					shown+=1
					if absf(a.r-b.r)+absf(a.g-b.g)+absf(a.b-b.b)>.125:mismatch+=1
			print("DIFF ",clip," changed=",mismatch," shown=",shown)
			check(shown>9000 and mismatch<shown*.065,clip+" silhouette and shading")
			for e in actors:
				crowd.release(e,pose*2.+1.)
				check(e.batch_actor.surface.visible and absf(e.anim.current_animation_position/e.anim.current_animation_length-.36)<.002,e.kind+" restores animation phase")
			crowd.draw()
		for e in actors:
			var actor:Crowd.Actor=e.batch_actor
			var valid:=true
			for i in 4:
				var clock:=float(i+4)
				valid=valid and crowd.take(actor,1,1600.,clock,.01,true) and not actor.surface.visible
				crowd.draw()
				valid=valid and not crowd.take(actor,1,100.,clock+.1,.01,true) and actor.surface.visible
				crowd.draw()
				valid=valid and actor.group.mesh.visible_instance_count==0
			valid=valid and crowd.take(actor,1,1600.,9.,.01,true)
			valid=valid and not crowd.take(actor,2,1600.,9.1,.01,true) and actor.surface.visible
			crowd.draw()
			check(valid,e.kind+" crosses the camera threshold and attacks with no duplicate")
	stage.queue_free()
	await process_frame
	print("CROWD41_RESULT ","PASS" if not failures else "FAIL")
	quit(failures)
