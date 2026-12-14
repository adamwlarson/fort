extends RefCounted
## Shared transparent, isolated turntable. Its owner disables rendering when closed.
static func create(stage:Control)->SubViewport:
	var viewport:=SubViewport.new()
	viewport.size=Vector2i(stage.size*1.5)
	viewport.transparent_bg=true;viewport.own_world_3d=true
	viewport.msaa_3d=Viewport.MSAA_2X
	stage.add_child(viewport)
	var frame:=TextureRect.new();frame.size=stage.size
	frame.texture=viewport.get_texture();frame.mouse_filter=Control.MOUSE_FILTER_IGNORE
	frame.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;stage.add_child(frame)
	var env:=WorldEnvironment.new()
	env.environment=Environment.new()
	env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color=Color("#c3d5ff");env.environment.ambient_light_energy=.58
	viewport.add_child(env)
	for rear in [false,true]:
		var light:=DirectionalLight3D.new()
		light.rotation_degrees=Vector3(-37,147,0) if rear else Vector3(-42,-39,0)
		light.light_color=Color("#9aceff") if rear else Color("#ffe3be")
		light.light_energy=1.16 if rear else 1.42
		viewport.add_child(light)
	var cam:=Camera3D.new()
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL;cam.size=3.65
	cam.position=Vector3(0,2.42,6.3)
	viewport.add_child(cam);cam.look_at(Vector3(0,1.25,0));cam.current=true
	return viewport
