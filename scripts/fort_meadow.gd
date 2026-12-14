extends RefCounted

# Use the same placement stream for the synchronous and staged paths. Each
# blade retains its flat coordinates so a later foundation can reseat it.
var start_state:int
var level:int
var seed_value:int
var inner:float
var outer:float
var spec:Dictionary
var rng:=RandomNumberGenerator.new()
var ferns:Array[Transform3D]=[]
var flowers:Array[Transform3D]=[]
var rubble:Array[Transform3D]=[]
var vertices:=PackedVector3Array()
var colors:=PackedColorArray()
var seated:=PackedVector3Array()
var cursor:=0
var total:int
var mesh:ArrayMesh

func _init(world:FortWorld,tier:int,stream:int=0)->void:
	level=tier;seed_value=world.expedition.seed_value
	total=9000 if level<=3 else 14000
	if level<=3:rng.seed=4100+level
	else:
		spec=world.expedition.biome(level)
		outer=243.0+(level-3)*80;inner=outer-80
		rng.seed=seed_value+level*91
		start_state=stream if stream!=0 else world.expedition.ring_plan(level).state
		rng.state=start_state

func advance(count:int)->bool:
	if mesh:return true
	var stop:=mini(total,cursor+count)
	if level<=3:_march(stop)
	else:_biome(stop)
	cursor=stop
	# The previous ward cannot have foundations this far out.
	for i in range(seated.size(),vertices.size(),3):
		var at:=vertices[i]
		var land:=FortGround.height(at.x,at.z)
		var lift:=land-(6. if land<FortGround.WATER+.05 or FortGround._paved(at) else 0.)
		for j in 3:seated.append(vertices[i+j]+Vector3.UP*lift)
	if cursor<total:return false
	var arrays:=[];arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=seated;arrays[Mesh.ARRAY_COLOR]=colors
	mesh=ArrayMesh.new();mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return true

func _march(stop:int)->void:
	for i in range(cursor,stop):
		var angle:=rng.randf()*TAU
		var p:=Vector3(sin(angle),0,cos(angle))*sqrt(rng.randf_range(pow(74 if level==2 else 154,2),pow(152 if level==2 else 240,2)))
		if FortTerrain.reserved(p,seed_value):continue
		# Leave broad cardinal travel lanes between the new resource camps.
		if absf(p.x)<3 or absf(p.z)<3:continue
		var lush:bool=level==2 and p.x<0
		if i%13==0:
			var transform:=Transform3D(Basis(Vector3.UP,angle).scaled(Vector3.ONE*rng.randf_range(0.8,1.4)),p)
			if lush:ferns.append(transform)
			elif i%2==0:flowers.append(transform)
			else:rubble.append(Transform3D(transform.basis.scaled(Vector3.ONE*.3),p))
		var height:=rng.randf_range(0.18,0.45)
		for blade in 2:
			var side:=Vector3(cos(angle+blade*PI/2),0,sin(angle+blade*PI/2))*0.05
			var color:=Color("#718657") if lush else (Color("#ad9166") if level==2 else Color("#9caebb"))
			for v in [p-side,p+Vector3(0.07,height,0.03),p+side]:vertices.append(v);colors.append(color)

func _biome(stop:int)->void:
	for i in range(cursor,stop):
		var angle:=rng.randf()*TAU;var point:=Vector3(sin(angle),0,cos(angle))*sqrt(rng.randf_range(inner*inner,outer*outer))
		if absf(point.x)<3.5 or absf(point.z)<3.5:continue
		if i%45==0:rubble.append(Transform3D(Basis(Vector3.UP,angle).scaled(Vector3.ONE*rng.randf_range(.18,.65)),point))
		var side:=Vector3(cos(angle),0,sin(angle))*.09;var color:Color=spec.color.lightened(rng.randf_range(.05,.25))
		for vertex in [point-side+Vector3.UP*.03,point+Vector3.UP*rng.randf_range(.25,.65),point+side+Vector3.UP*.03]:vertices.append(vertex);colors.append(color)

func install(grove:Node3D)->void:
	advance(total)
	FortLandscape.instance_asset(grove,"fern",ferns)
	FortLandscape.instance_asset(grove,"wildflowers",flowers)
	FortLandscape.instance_asset(grove,"moss_rock",rubble)
	var grass:=MeshInstance3D.new()
	var material:=ShaderMaterial.new();material.shader=preload("res://assets/shaders/meadow_grass.gdshader")
	grass.mesh=mesh;grass.material_override=material;grove.add_child(grass)
	FortGround.grounded.append([grass,2,vertices,colors,3])
