extends SceneTree
## Rebuild a transparent atlas directly from the shipped piece models.
const P:=preload("res://scripts/fort_pieces.gd")
func _initialize()->void:run.call_deferred()
func run()->void:
	var main:Node=load("res://scenes/main.tscn").instantiate();root.add_child(main);main._solo()
	var w:FortWorld=main.world
	w.autosave_enabled=false;w.set_process(false)
	var b:=w.pieces
	var vp:=SubViewport.new();vp.world_3d=World3D.new();vp.transparent_bg=true
	vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS;vp.size=Vector2i(384,320);vp.msaa_3d=Viewport.MSAA_4X;root.add_child(vp)
	var env:=Environment.new();env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("#fff1dc");env.ambient_light_energy=.81;vp.world_3d.environment=env
	var light:=DirectionalLight3D.new();light.rotation_degrees=Vector3(-42,-21,0);light.light_energy=1.14;vp.add_child(light)
	var camera:=Camera3D.new();camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect=Camera3D.KEEP_HEIGHT;vp.add_child(camera);camera.current=true
	var atlas:=Image.create(8*144,6*120,false,Image.FORMAT_RGBA8)
	var designs:Array=[]
	for i in 8:designs.append(b.plans.recipe(i,P.key(P.DECK,0,0,0),0))
	for tab in P.TABS:
		for kind in tab.items:
			var spec:Dictionary=P.KINDS[kind]
			var slot:int={"edge":P.EZ,"deck":P.DECK,"corner":P.CORNER,"fill":P.FILL}[spec.slot]
			designs.append([{"kind":kind,"t":0,"k":P.key(slot,0,0,0)}])
	var i:=0
	for items in designs:
		var holder:=Node3D.new();vp.add_child(holder)
		var trial:=b.plans.shadow()
		for it in items:trial.pieces[it.k]={"kind":it.kind,"turn":it.t}
		for it in items:
			var model:=trial.make(it.kind,it.k,it.t,false)
			holder.add_child(model);model.position=P.place(it.k)
		var bounds:=AABB();var first:=true
		for mesh in holder.find_children("*","MeshInstance3D",true,false):
			var box:AABB=mesh.global_transform*mesh.get_aabb()
			if first:bounds=box;first=false
			else:bounds=bounds.merge(box)
		var at:=bounds.get_center()
		camera.position=at+Vector3(21,21,43);camera.look_at(at)
		var projected:=camera.global_transform.affine_inverse()*bounds
		camera.size=maxf(projected.size.x*.85,projected.size.y)*1.045
		await process_frame;await RenderingServer.frame_post_draw
		var icon:=vp.get_texture().get_image()
		icon.convert(Image.FORMAT_RGBA8);icon.resize(144,120,Image.INTERPOLATE_LANCZOS)
		atlas.blit_rect(icon,Rect2i(0,0,144,120),Vector2i((i%8)*144,(i/8)*120))
		i+=1;holder.free()
	print("ICONS ",i," result ",atlas.save_png("res://assets/patterns38.png"))
	main.queue_free();vp.queue_free()
	for j in 4:await process_frame
	quit()
