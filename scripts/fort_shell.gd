class_name FortShell
extends RefCounted
## Fort 54: what the raid throws. A burning arrow, a tumbling pot of coals and a dropped iron pot,
## each with a tail of fire, so a shot can be told from its shape before it lands. Purely visual:
## FortRaidcraft decides where and when it hits.
const ARC:={"enemy_arrow":1.7,"enemy_shell":3.5,"bomb_drop":0.0}
const TAIL:={"enemy_arrow":Vector2(.17,1.5),"enemy_shell":Vector2(.42,1.7),"bomb_drop":Vector2(.36,1.1)}
static var meshes:Dictionary={}
static var fire:ShaderMaterial

## Rings along +Z: [distance, radius, colour, glowing].
static func turned(rows:Array,sides:int)->ArrayMesh:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);st.set_smooth_group(-1)
	for i in rows.size()-1:
		for j in sides:
			var quad:=[[rows[i],j],[rows[i],j+1],[rows[i+1],j+1],[rows[i+1],j]]
			for k in [0,2,1,0,3,2]:
				var row:Array=quad[k][0];var a:float=TAU*quad[k][1]/sides
				st.set_color((row[2] as Color).srgb_to_linear());st.set_uv(Vector2(1. if row[3] else 0.,.5))
				st.add_vertex(Vector3(cos(a)*row[1],sin(a)*row[1],row[0]))
	st.generate_normals()
	return st.commit()

static func body(kind:String)->ArrayMesh:
	if meshes.has(kind):return meshes[kind]
	var clay:=Color("#b47453");var ivory:=Color("#f8dfba");var brass:=Color("#cf8840");var iron:=Color("#354154")
	var wood:=Color("#512e27");var hot:=Color("#ff6015");var core:=Color("#ffcd54")
	var rows:Array
	match kind:
		"enemy_arrow":rows=[[-.42,.0,wood,false],[-.42,.055,Color("#d54539"),false],[-.26,.02,Color("#d54539"),false],[-.25,.017,wood,false],[.2,.017,wood,false],[.2,.05,hot,true],[.27,.065,hot,true],[.47,.0,core,true]]
		"enemy_shell":rows=[[-.2,.0,clay,false],[-.2,.12,clay,false],[-.09,.215,ivory,false],[.04,.225,ivory,false],[.05,.235,brass,false],[.09,.235,brass,false],[.1,.215,ivory,false],[.19,.16,clay,false],[.19,.13,hot,true],[.24,.0,core,true]]
		_:rows=[[-.21,.0,iron,false],[-.19,.1,iron,false],[-.09,.2,iron,false],[-.03,.215,brass,false],[.03,.215,brass,false],[.09,.2,iron,false],[.18,.1,brass,false],[.24,.09,brass,false],[.24,.05,hot,true],[.32,.0,core,true]]
	var mesh:=turned(rows,8)
	mesh.surface_set_material(0,_paint())
	meshes[kind]=mesh
	return mesh

static func _paint()->Material:
	if FortArt.kiln_paint:return FortArt.kiln_paint
	var plain:=ShaderMaterial.new();plain.shader=preload("res://assets/shaders/kiln.gdshader")
	return plain

## Two crossed leaves of flame, a unit long, trailing toward -Z.
static func tail()->ArrayMesh:
	if meshes.has("tail"):return meshes.tail
	if not fire:fire=ShaderMaterial.new();fire.shader=preload("res://assets/shaders/shell_fire.gdshader")
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in [Vector3.RIGHT,Vector3.UP]:
		for uv in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,0),Vector2(1,1),Vector2(0,1)]:
			st.set_uv(uv);st.add_vertex(side*(uv.x-.5)+Vector3.BACK*-uv.y)
	var mesh:=st.commit();mesh.surface_set_material(0,fire)
	meshes["tail"]=mesh
	return mesh

static func make(kind:String)->Node3D:
	var node:=Node3D.new();node.name="RaidShell"
	var head:=MeshInstance3D.new();head.name="Head";head.mesh=body(kind);head.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;node.add_child(head)
	var flame:=MeshInstance3D.new();flame.name="Tail";flame.mesh=tail();flame.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var size:Vector2=TAIL[kind];flame.scale=Vector3(size.x*2.,size.x*2.,size.y);flame.position.z=.3 if kind=="enemy_arrow" else 0.;node.add_child(flame)
	return node

static func at(kind:String,start:Vector3,end:Vector3,t:float)->Vector3:
	return start.lerp(end,t)+Vector3.UP*sin(t*PI)*float(ARC[kind])

static func launch(world:Node3D,kind:String,start:Vector3,end:Vector3,duration:float)->Node3D:
	var node:=make(kind);world.add_child(node);node.position=start
	var head:Node3D=node.get_node("Head")
	var spin:=0. if kind=="enemy_arrow" else 13.
	var fly:=func(t:float)->void:
		var here:=at(kind,start,end,t)
		var ahead:=at(kind,start,end,t+.02)-here
		node.position=here
		if ahead.length_squared()>.000001:
			node.basis=Basis.looking_at(-ahead.normalized(),Vector3.RIGHT if absf(ahead.normalized().y)>.97 else Vector3.UP)
		if spin>0.:head.rotation.x=t*duration*spin
	fly.call(0.)
	var motion:=node.create_tween()
	motion.tween_method(fly,0.,1.,duration)
	motion.tween_callback(node.queue_free)
	return node
