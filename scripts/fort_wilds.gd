extends RefCounted
## Seasonal signatures of the first two expansions. All geometry here is cosmetic.
## The existing mine, camps, ore and cache objects retain their collision and IDs.
const NAMES:=["forge","elder","storm","frost"]
const SITES:=[-1,3,4,5]
const TITLES:=["RustscarFoundry","LanternOak","StormglassOrrery","IceboundWyrm"]
const SHADE:=preload("res://assets/shaders/wilds_stone.gdshader")
static var strata_materials:Dictionary={}
const WEATHER:=preload("res://assets/shaders/wilds_air.gdshader")

static func settle(grove:Node3D,w:FortWorld,level:int,skip:=0,count:=2)->void:
	if DisplayServer.get_name()=="headless" or FortArt.exporting:return
	var first:=(level-2)*2
	for id in range(first+skip,first+mini(skip+count,2)):
		var anchor:Vector3=Vector3(141.85,4.,10.) if id==0 else FortProgression.SITES[SITES[id]].pos
		if id!=0:anchor.y=0.
		var hero:=FortLandscape.place(grove,"kiln_wild_"+NAMES[id],anchor,atan2(-anchor.x,-anchor.z) if id!=0 else -PI*.5)
		hero.name=TITLES[id]
		for mesh in hero.find_children("*","MeshInstance3D",true,false):
			mesh.visibility_range_end=293.
			mesh.visibility_range_end_margin=12.
			if mesh.name.begins_with("Gear"):
				# One large wheel at the centre meshes with two counter-rotating pinions.
				spin(mesh,Vector3.FORWARD,25. if mesh.name=="Gear0" else -12.5)
			if mesh.name.begins_with("Astrolabe"):
				var index:=int(mesh.name.right(1))
				mesh.rotation.z=[.37,-.66,1.12][index]
				mesh.rotation.x=[-.34,1.14,.78][index]
				spin(mesh,Vector3.UP,[31.,-27.,19.][index])
		weather(hero,id)
		carpet(grove,w,id,anchor)

static func spin(mesh:Node3D,axis:Vector3,seconds:float)->void:
	var turn:=mesh.create_tween().set_loops()
	turn.tween_property(mesh,"rotation",mesh.rotation+axis*TAU*signf(seconds),absf(seconds))

static func weather(hero:Node3D,id:int)->void:
	var spray:=MeshInstance3D.new()
	spray.name="Weather"
	var paint:=ShaderMaterial.new()
	paint.shader=WEATHER
	paint.set_shader_parameter("district",id)
	var rng:=RandomNumberGenerator.new()
	rng.seed=43000+id
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(paint)
	for j in [110,224,192,352][id]:
		var p:=Vector3.ZERO
		if id==0:
			p=Vector3(5.4 if j%2==0 else -5.4,15.,-.65)
		else:
			var radius:float=sqrt(rng.randf())*[0.,11.,2.,17.][id]
			p=Vector3.RIGHT.rotated(Vector3.UP,rng.randf()*TAU)*radius
		st.set_color(Color(rng.randf(),rng.randf(),rng.randf(),rng.randf()))
		for uv in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
			st.set_uv(uv)
			st.add_vertex(p)
	# Arcs from the suspended rocks to the centre stone share the star shower draw.
	if id==2:
		for i in 6:
			var dir:=Vector3.RIGHT.rotated(Vector3.UP,i*TAU/6.)
			st.set_color(Color(i/6.,0.,0.,1.))
			for k in 16:
				for uv in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
					var f:float=(k+uv.y)/16.
					st.set_uv(Vector2(uv.x,2.+f))
					st.add_vertex(Vector3.UP*(9.45+5.79*f)+dir*lerpf(4.36,1.37,f))
	spray.mesh=st.commit()
	spray.custom_aabb=AABB(Vector3(-24,-1,-24),Vector3(48,31,48))
	spray.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	spray.visibility_range_end=124.
	spray.visibility_range_end_margin=9.
	hero.add_child(spray)

static func carpet(grove:Node3D,w:FortWorld,id:int,anchor:Vector3)->void:
	# Each clump has a seeded centre and smaller satellite sprouts. No added scene
	# bodies, path blockers or save data. A local batch lets the renderer cull it.
	var rng:=RandomNumberGenerator.new()
	rng.seed=w.expedition.seed_value+407*id
	var radius:=112. if id<2 else 198.
	var bearing:float=[PI*.5,-PI*.5,PI,0.][id]
	var cells:Dictionary={}
	for j in (238 if id<2 else 354):
		var a:=rng.randf_range(-1.52,1.52)+bearing
		var p:=Vector3(sin(a),0,cos(a))*(radius+rng.randf_range(-35,35))
		if j<28:
			p=anchor+Vector3(cos(a*3.),0,sin(a*3.))*rng.randf_range(5.3,15.)
			p.y=0.
		if j>=28 and j<58:
			var target:=anchor.normalized()
			target.y=0.
			p=target*((76. if id<2 else 157.)+float(j-28)*1.03)
			p+=target.rotated(Vector3.UP,PI/2.)*rng.randf_range(3.4,7.6)*(1. if j%2==1 else -1.)
		if absf(p.x)<4. or absf(p.z)<4. or FortTerrain.reserved(p,w.expedition.seed_value):continue
		if FortProgression.SITES.any(func(site):return site.get("village",false) and FortGround.flat(site.pos,p)<14.):continue
		if id==0 and p.x>117 and p.x<151 and p.z>-15 and p.z<32:continue
		var tile:=Vector2i(floori(p.x/48.),floori(p.z/48.))
		if not cells.has(tile):
			var group:Array[Transform3D]=[]
			cells[tile]=group
		var center:=Vector3(tile.x*48.+24.,0,tile.y*48.+24.)
		for k in rng.randi_range(2,5):
			var yaw:=rng.randf()*TAU
			var q:=p+Vector3.RIGHT.rotated(Vector3.UP,yaw)*rng.randf_range(.46,1.94)
			var size:=rng.randf_range(.99,1.63) if k==0 else rng.randf_range(.57,1.14)
			cells[tile].append(Transform3D(Basis(Vector3.UP,yaw).scaled(Vector3.ONE*size),q-center))
	for tile in cells:
		var cell:=Node3D.new()
		cell.name="Patch_"+NAMES[id]
		cell.position=Vector3(tile.x*48.+24.,0,tile.y*48.+24.)
		grove.add_child(cell,true)
		for batch in FortLandscape.instance_asset(cell,"kiln_sprig_"+NAMES[id],cells[tile],38.):
			batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			batch.material_override=FortArt.kiln_paint
			batch.visibility_range_end=89.
			batch.visibility_range_end_margin=6.

static func strata(node:Node3D,id:int,tile:=false)->void:
	if DisplayServer.get_name()=="headless":return
	var key:=id+4 if tile else id
	if not strata_materials.has(key):
		var paint:=ShaderMaterial.new()
		paint.shader=SHADE
		paint.set_shader_parameter("tile",tile)
		paint.set_shader_parameter("low",Color(["#3b222b","#203441","#322452","#273b65","#432e32"][key]))
		paint.set_shader_parameter("high",Color(["#d88342","#909e61","#8593e0","#98d8ea","#b47550"][key]))
		strata_materials[key]=paint
	if node is MeshInstance3D:
		node.material_override=strata_materials[key]
	for mesh in node.find_children("*","MeshInstance3D",true,false):
		mesh.material_override=strata_materials[key]
