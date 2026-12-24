class_name FortFoliage
extends Node3D

static var blade_mesh:ArrayMesh
static var grass_material:ShaderMaterial

static func clump_mesh()->ArrayMesh:
	if blade_mesh:return blade_mesh
	var vertices:=PackedVector3Array();var uv:=PackedVector2Array();var normals:=PackedVector3Array()
	for i in 9:
		var a:=i*2.399;var side:=Vector3(cos(a),0,sin(a))*.054
		var base:=Vector3(sin(a),0,cos(a))*(.085+.049*(i%4));var lean:=Vector3(sin(a),0,cos(a))*.18
		var mid:=base+Vector3.UP*.173+lean*.22;var tip:=base+Vector3.UP*(.27+(i%5)*.046)+lean
		var points:=[base-side,mid-side*.6,base+side,base+side,mid-side*.6,mid+side*.6,mid-side*.6,tip,mid+side*.6]
		for j in points.size():
			vertices.append(points[j]);uv.append(Vector2(0,points[j].y/.435));normals.append(Vector3.UP)
	var arrays:=[];arrays.resize(Mesh.ARRAY_MAX);arrays[Mesh.ARRAY_VERTEX]=vertices;arrays[Mesh.ARRAY_TEX_UV]=uv;arrays[Mesh.ARRAY_NORMAL]=normals
	blade_mesh=ArrayMesh.new();blade_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	grass_material=ShaderMaterial.new();grass_material.shader=preload("res://assets/shaders/living_grass.gdshader")
	grass_material.set_shader_parameter("reach",float(FortGraphics.GRASS[FortGraphics.level("grass")].reach))
	return blade_mesh

static func clear(_world:FortWorld,p:Vector3,inner:float)->bool:
	if inner>=20 and _world.expedition and FortTerrain.reserved(p,_world.expedition.seed_value):return false
	if p.length()<12 or (absf(p.x)<10.4 and absf(p.z)<10.4):return false
	# The ground shader carries the four wheel tracks all the way to the keep.
	if inner<20 and (minf(absf(p.x),absf(p.z))<1.95 or FortLandscape.trail_distance(p)<2.1):return false
	if inner>=20 and (absf(p.x)<3.4 or absf(p.z)<3.4):return false
	return true

# The first two bands surround the keep and remain resident. Outer grass would
# otherwise allocate thousands of invisible tiles on the upgrade's main thread.
# Only cosmetic undergrowth streams. Resource nodes and terrain stay authoritative.
const TILE:=24.
const PREFETCH:=137.
const RETAIN:=176.
var world:FortWorld
var inner:float
var outer:float
var seed_value:int
var biome:String
var tint:=Color("#78a353")
var plant:="woodland_brush"
var flowers:="bluebell_patch"
var clearings:Array
var rng:=RandomNumberGenerator.new()
var last_view:=Vector3.INF
var pending:Array[Vector3]=[]
var live:Dictionary={}

static func populate(parent:Node3D,w:FortWorld,near_edge:float,far_edge:float,seed_number:int,district:String,staged:=false)->FortFoliage:
	if DisplayServer.get_name()=="headless":return null
	clump_mesh()
	var flora:=FortFoliage.new()
	flora.name="LivingGroundcover"
	flora.world=w
	flora.inner=near_edge
	flora.outer=far_edge
	flora.seed_value=seed_number
	flora.biome=district
	parent.add_child(flora)
	flora._prepare(staged)
	return flora

func _prepare(staged:=false)->void:
	rng.seed=seed_value
	if biome in ["AMBERWOOD","CINDER WASTES"]:tint=Color("#ac914d");plant="dry_sedge"
	elif biome in ["frost","GLACIER REACH"]:tint=Color("#9daeb0");plant="frost_shrub"
	elif biome=="MYCELIUM HOLLOW":tint=Color("#8e80a3");plant="frost_shrub"
	clearings=FortProgression.SITES.duplicate()
	clearings.append_array(FortEncounters.layout(world.expedition.seed_value if world.expedition else 0))
	if inner>=154.:return
	set_process(false)
	var extent:=ceili(outer/TILE)
	for x in range(-extent,extent):
		for z in range(-extent,extent):
			var center:=Vector3((x+.5)*TILE,0,(z+.5)*TILE)
			if center.length()>outer+17 or center.length()<inner-17:continue
			pending.push_front(center)
	if not staged:finish_band()

func plant_next()->bool:
	if pending.is_empty():return false
	_plant(pending.pop_back())
	return not pending.is_empty()

func finish_band()->void:
	while not pending.is_empty():_plant(pending.pop_back())

func _process(_delta:float)->void:
	var eye:=get_viewport().get_camera_3d()
	if not is_instance_valid(eye):return
	var view:=eye.global_position
	view.y=0.
	if last_view.distance_squared_to(view)>=100.:
		_recenter(view)
		last_view=view
	if not pending.is_empty():
		var center:Vector3=pending.pop_back()
		# Each patch must regrow identically after eviction regardless of approach.
		rng.seed=seed_value*8191+int(center.x)*197+int(center.z)
		live[center]=_plant(center)

func _recenter(view:Vector3)->void:
	pending.clear()
	if live.is_empty() and (view.length()<inner-PREFETCH-17. or view.length()>outer+PREFETCH+17.):return
	var released:=false
	for center:Vector3 in live.keys():
		if center.distance_squared_to(view)<=RETAIN*RETAIN:continue
		var patch:Node3D=live[center]
		if patch:
			patch.queue_free()
			released=true
		live.erase(center)
	if released:FortGround.prune_batches()
	var cx:=floori(view.x/TILE)
	var cz:=floori(view.z/TILE)
	for x in range(cx-6,cx+7):
		for z in range(cz-6,cz+7):
			var center:=Vector3((x+.5)*TILE,0,(z+.5)*TILE)
			if center.distance_squared_to(view)>PREFETCH*PREFETCH or live.has(center):continue
			if center.length()>outer+17 or center.length()<inner-17:continue
			pending.append(center)
	pending.sort_custom(func(a:Vector3,b:Vector3)->bool:return a.distance_squared_to(view)>b.distance_squared_to(view))

func _plant(center:Vector3)->Node3D:
	var nearby:Array=[]
	for site in clearings:
		if FortGround.flat(center,site.pos)<float(site.get("radius",12))+20:nearby.append(site)
	var poses:Array[Transform3D]=[];var shades:PackedColorArray=[]
	var bushes:Array[Transform3D]=[];var blooms:Array[Transform3D]=[];var litter:Array[Transform3D]=[]
	# Patch density varies smoothly, forming clearings and taller meadow islands.
	for i in (2650 if inner<20 else 1000):
		var p:=center+Vector3(rng.randf_range(-12,12),0,rng.randf_range(-12,12))
		if p.length()<inner or p.length()>outer or not clear(world,p,inner):continue
		var blocked:=false
		for site in nearby:
			if FortGround.flat(p,site.pos)<float(site.get("radius",12)):blocked=true;break
		if blocked:continue
		var patch:=sin(p.x*.14+sin(p.z*.09)*2)*cos(p.z*.12)
		if patch<-.45 and i%3!=0:continue
		var color:=tint.lightened(rng.randf_range(0,.13)).darkened(rng.randf_range(0,.18))
		if biome=="frontier" and p.x>0:color=Color("#ab925c")
		if biome=="meadow":
			var light:=.5+.31*sin(p.x*.47+p.z*.12)+.19*cos(p.z*.6-p.x*.38)
			color=Color("#38784c").lerp(Color("#b7bf51"),light).lightened(color.r*.09)
		var h:=rng.randf_range(.59,1.32)*(1+maxf(0,patch)*.61)
		# Stood on the terrain here, in one pass; FortGround only re-seats it if the land changes.
		var land:=FortGround.height(p.x,p.z)
		# No meadow under the lakes; sedge crowds the wet margin instead.
		if land<FortGround.WATER+.04:continue
		var base_land:=land
		if inner>=154. and FortGround._paved(p):land-=6.
		if base_land<FortGround.WATER+.6 and i%4==0:bushes.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*rng.randf_range(.9,1.5)),p-center+Vector3(0,base_land,0)))
		poses.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3(1.28,h,1.28)),p-center+Vector3(0,.025+land,0)));shades.append(color)
		if i%47==0:
			var pose:=Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*rng.randf_range(.7,1.2)),p-center+Vector3(0,base_land,0))
			if i%3==0:blooms.append(pose)
			elif i%3==1:bushes.append(pose)
			else:litter.append(pose)
	if poses.is_empty():return null
	var patch_root:=Node3D.new();patch_root.position=center;add_child(patch_root)
	var batch:=MultiMeshInstance3D.new();batch.name="GrassPatch"
	var multi:=MultiMesh.new();multi.transform_format=MultiMesh.TRANSFORM_3D;multi.use_colors=true;multi.mesh=blade_mesh;multi.instance_count=poses.size()
	for i in poses.size():multi.set_instance_transform(i,poses[i]);multi.set_instance_color(i,shades[i])
	batch.multimesh=multi;batch.material_override=grass_material;batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;patch_root.add_child(batch)
	batch.set_meta("blades",true);batch.add_to_group("groundcover");FortGraphics.trim(batch)
	FortGround.ground_batch(batch,18.0,.025)
	FortLandscape.instance_asset(patch_root,plant,bushes,18.0,true)
	FortLandscape.instance_asset(patch_root,flowers,blooms,18.0,true)
	FortLandscape.instance_asset(patch_root,"forest_floor",litter,18.0,true)
	for child in patch_root.get_children():
		if child is GeometryInstance3D and child!=batch:
			child.add_to_group("groundcover");FortGraphics.trim(child)
			child.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if inner>=154. and child is MultiMeshInstance3D:
				var parts:MultiMesh=child.multimesh
				for i in parts.instance_count:
					var pose:=parts.get_instance_transform(i)
					if FortGround._paved(pose.origin+center):
						pose.origin.y-=6.
						parts.set_instance_transform(i,pose)
	return patch_root
