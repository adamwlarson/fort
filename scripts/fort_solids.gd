class_name FortSolids
extends RefCounted

# Small plants/litter and living actors deliberately do not use scenery collision.
# Mesh-shaped static collision preserves arches, doorways and irregular rock edges.
const KEYS := ["kiln_tent", "treasure_chest", "supply_crate", "barrel", "quarry_cart", "ruin_arch", "mine_portal", "cliff_chunk", "moss_rock", "camp_tent", "waystone", "trail_sign", "wrecked_caravan", "beast_den", "bandit_totem", "forgotten_shrine", "ruined_observatory", "dragon_nest", "quarry_crane", "quarry_retaining", "quarry_bridge", "stone_outcrop_a", "stone_outcrop_b", "stone_outcrop_c", "crystal_vein", "iron_ore", "aether_geode", "village_house", "village_well"]
static var shapes:Dictionary = {}
# These are the original simplified hulls, cooked once from the imported meshes.
# Keep the dynamic fallback for new props and for the asset baking tool.
static var bake_hulls:=false
const HULLS := ["treasure_chest", "supply_crate", "barrel", "quarry_cart", "cliff_chunk", "moss_rock", "camp_tent", "waystone", "trail_sign", "stone_outcrop_a", "stone_outcrop_b", "stone_outcrop_c", "crystal_vein", "iron_ore", "aether_geode"]

# Radius and clear trunk height in the model's own metres. Wind-blown
# branches and roots must never snag a dwarf walking round the tree.
const STEMS:={
	"pine_tree":Vector2(.24,4.3), "birch_tree":Vector2(.18,3.45),
	"elder_oak":Vector2(.38,3.6), "kiln_resin_grove":Vector2(.42,4.15),
	"kiln_spore_grove":Vector2(.45,4.1)
}

static func trunk(node:Node3D,model:Node3D,species:String)->void:
	var stem:Vector2=STEMS[species]
	var scale:=model.basis.get_scale()
	var cylinder:=CylinderShape3D.new()
	cylinder.radius=stem.x*scale.x
	cylinder.height=stem.y*scale.y
	var body:=Visuals.add_static_collision(node,cylinder,Vector3.UP*cylinder.height*.5)
	body.name="TreeTrunk"

static func outcrop(node:Node3D,kind:String)->void:
	# The frost and cinder groves are tall tapered columns. A short square
	# block snagged riders at empty corners and let them walk on invisible tops.
	if not shapes.has(kind):
		var profile:=[Vector2(-.5,2.34),Vector2(1.9,2.4),Vector2(6.,1.78),Vector2(8.45,.68)]
		if kind=="cinder":profile=[Vector2(-.5,2.5),Vector2(2.2,2.38),Vector2(6.1,2.23),Vector2(8.1,1.25)]
		var points:=PackedVector3Array()
		for ring in profile:
			for i in 12:
				var angle:=i*TAU/12.
				points.append(Vector3(cos(angle)*ring.y,ring.x,sin(angle)*ring.y))
		var hull:=ConvexPolygonShape3D.new()
		hull.points=points
		shapes[kind]=hull
	Visuals.add_static_collision(node,shapes[kind])

static func vertices(node:Node3D,pose:=Transform3D.IDENTITY)->PackedVector3Array:
	var points:=PackedVector3Array()
	if node is MeshInstance3D and node.mesh:
		for point in node.mesh.get_faces():points.append(pose*point)
	for child in node.get_children():
		if child is Node3D:points.append_array(vertices(child,pose*child.transform))
	return points

static func attach(model:Node3D,key:String)->void:
	if key not in KEYS:return
	if key=="quarry_retaining":
		# One solid course per row of five stones. Follow the stagger and
		# both iron braces without catching a capsule on every bevel or seam.
		for row in 3:
			FortArt.box_collider(model,Vector3(5.9,.56,.75),Vector3(.2 if row==1 else 0.,.3+row*.6,0))
		for x in [-2.8,2.8]:
			FortArt.box_collider(model,Vector3(.2,1.9,.15),Vector3(x,.9,.45))
		model.set_meta("solid_asset",key)
		return
	if not shapes.has(key):
		var points:=PackedVector3Array()
		if key=="kiln_tent":
			# Match the triangular canvas, leaving the thin guide ropes passable.
			for side in [-1.32,1.32]:
				for x in [-1.,1.]:
					points.append(Vector3(x*1.27,-.03,side))
					points.append(Vector3(x*.06,1.8,side))
			var canvas:=ConvexPolygonShape3D.new()
			canvas.points=points
			shapes[key]=canvas
		elif key in HULLS and not bake_hulls and ResourceLoader.exists("res://assets/collision/"+key+".res"):
			shapes[key]=load("res://assets/collision/"+key+".res")
		elif key in HULLS:
			points=vertices(model)
			# A single simplified hull keeps hundreds of deposits inexpensive for
			# swarm steering. Only hollow architecture needs triangle collision.
			var mesh:=ArrayMesh.new();var arrays:=[];arrays.resize(Mesh.ARRAY_MAX);arrays[Mesh.ARRAY_VERTEX]=points
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
			shapes[key]=mesh.create_convex_shape(true,true)
		else:
			var shape:=ConcavePolygonShape3D.new();shape.set_faces(vertices(model));shape.backface_collision=true
			shapes[key]=shape
	var body:=Visuals.add_static_collision(model,shapes[key]);body.name="SolidGeometry"
	model.set_meta("solid_asset",key)

static func harvest_collision(node:Node3D,active:bool)->void:
	for body in node.find_children("*","StaticBody3D",true,false):
		body.collision_layer=1 if active else 0
		body.collision_mask=1 if active else 0

static func harvest_reachable(world:Node3D,from:Vector3,resource:Node3D)->bool:
	# Seeing the deposit itself is not an obstruction; walls in front of it are.
	var excluded:Array[RID]=[]
	for body in resource.find_children("*","StaticBody3D",true,false):excluded.append(body.get_rid())
	var query:=PhysicsRayQueryParameters3D.create(from+Vector3.UP*.7,resource.global_position+Vector3.UP*.7,1,excluded)
	return world.get_world_3d().direct_space_state.intersect_ray(query).is_empty()
