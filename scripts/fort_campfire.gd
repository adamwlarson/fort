class_name FortCampfire
extends Node3D

var fire_light: OmniLight3D
var elapsed := 0.0
var world:FortWorld
var signals:Array[Node3D]=[]
var ember:Node3D
var check_at:=0.0
var stores:Node3D
var floor_inlay:Node3D
var flame_material:ShaderMaterial
var sightline:=1.0
var rim:Array[MeshInstance3D]=[]
var faded_rim:StandardMaterial3D
var scar:MeshInstance3D
var heart:ShaderMaterial

static func flame_core(parent:Node3D)->ShaderMaterial:
	var core:=ShaderMaterial.new()
	core.shader=preload("res://assets/shaders/hearth_flame.gdshader")
	var mesh:=QuadMesh.new()
	mesh.size=Vector2(3.66,2.99)
	mesh.material=core
	var node:=MeshInstance3D.new()
	node.mesh=mesh
	node.position.y=2.33
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return core

func _ready() -> void:
	name = "Campfire"
	world=get_parent().get_parent() as FortWorld
	var kit:=FortArt.asset("kiln_hearth")
	add_child(kit)
	var bed_offset:=.52
	# The bowl can grow with the keep. These floor details must stay on the 20 m deck.
	floor_inlay=Node3D.new()
	floor_inlay.name="LaneCompass"
	add_child(floor_inlay)
	for component in ["Foundation","Fourkeystones"]:
		rim.append(kit.find_child(component,true,false))
	faded_rim=Visuals.material(Color(1,1,1,.14))
	faded_rim.vertex_color_use_as_albedo=true
	faded_rim.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	ember=kit.find_child("Boundember",true,false)
	for part in ["Inlaidcompass","Signal_S","Signal_E","Signal_N","Signal_W"]:
		var inlay:=kit.find_child(part,true,false) as Node3D
		FortArt.clear_scene_owner(inlay)
		inlay.reparent(floor_inlay,false)
		(inlay as MeshInstance3D).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if part.begins_with("Signal"):
			inlay.hide()
			signals.append(inlay)
	stores=FortArt.asset("beacon_stores")
	get_parent().get_node("Stockpile").add_child(stores)
	stores.position=Vector3(.0,.51,.12)
	heart=flame_core(self)
	var flames := FortParticles.emitter("Flames", 18, 0.95, FortParticles.quad(Vector2(.89,1.45), true))
	flame_material=flames.mesh.material
	flames.position.y = 0.65+bed_offset
	flames.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	flames.emission_sphere_radius = 0.4
	flames.spread = 12
	flames.initial_velocity_min = 1.1
	flames.initial_velocity_max = 1.74
	flames.gravity = Vector3(0,0.3,0)
	flames.color_ramp = FortParticles.ramp([Color("#fff5ad"),Color("#ffba33"),Color("#ed4d19"),Color(0.7,0.16,0.035,0)])
	flames.scale_amount_min = 0.65
	flames.scale_amount_max = 1.42
	flames.scale_amount_curve = FortParticles.curve([0.7,1.0,0.1])
	var embers := FortParticles.emitter("Embers", 50, 2.5, FortParticles.quad(Vector2(0.055,0.055)))
	embers.position.y = 0.84+bed_offset
	embers.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	embers.emission_sphere_radius = 0.5
	embers.spread = 25
	embers.initial_velocity_min = 0.8
	embers.initial_velocity_max = 2.2
	embers.gravity = Vector3(0.14,0.15,0.03)
	embers.tangential_accel_min = 0.15
	embers.tangential_accel_max = 0.35
	embers.color_ramp = FortParticles.ramp([Color("#ffe399"),Color("#f99542"),Color(0.8,0.18,0.03,0)])
	var smoke := FortParticles.emitter("Smoke", 14, 3.5, FortParticles.quad(Vector2(1.1,1.1)))
	smoke.position.y = 1.55+bed_offset
	smoke.spread = 15
	smoke.initial_velocity_min = 0.45
	smoke.initial_velocity_max = 0.7
	smoke.gravity = Vector3(0.08,0.05,0.03)
	smoke.scale_amount_curve = FortParticles.curve([0.25,0.9,1.6])
	smoke.color_ramp = FortParticles.ramp([Color(0.38,0.36,0.32,0),Color(0.38,0.36,0.32,0.17),Color(0.38,0.36,0.32,0.10),Color(0.38,0.36,0.32,0)])
	for particles in [flames, embers, smoke]:
		particles.preprocess = particles.lifetime
		add_child(particles)
		particles.emitting = true
	fire_light = OmniLight3D.new()
	fire_light.name = "HearthLight"
	fire_light.position.y = 1.71
	fire_light.light_color = Color("#ff994b")
	fire_light.omni_attenuation=.84
	fire_light.omni_range = 7.8
	add_child(fire_light)

func _process(delta: float) -> void:
	elapsed += delta
	fire_light.light_energy = 4.25 + sin(elapsed*6.1)*.15 + sin(elapsed*10.7)*.12
	ember.position.y=sin(elapsed*1.8)*.09
	ember.rotation.y=elapsed*.45
	if not world or not world.director:return
	# Keep the dwarf visible when the orbit camera moves behind the fire.
	var player:=world.local_player()
	if player and player.camera.current:
		var eye:=to_local(player.camera.global_position)
		var hero:=to_local(player.global_position)
		var nearest:=Geometry2D.get_closest_point_to_segment(Vector2.ZERO,Vector2(eye.x,eye.z),Vector2(hero.x,hero.z))
		var target:=smoothstep(.65,1.85,nearest.length()) if hero.y<4.3 else 1.0
		var dim_rim:=target<.52
		if dim_rim!=(rim[0].material_override==faded_rim):
			for part in rim:part.material_override=faded_rim if dim_rim else FortArt.kiln_buildings
		if world.construction and world.construction.suggested.is_finite():
			var site:=to_local(world.construction.suggested)
			var path:=Geometry2D.get_closest_point_to_segment(Vector2.ZERO,Vector2(eye.x,eye.z),Vector2(site.x,site.z))
			target=minf(target,smoothstep(.55,1.55,path.length()))
		sightline=move_toward(sightline,target,delta*7)
		flame_material.set_shader_parameter("opacity",lerpf(.006,.52,sightline*sightline))
		heart.set_shader_parameter("opacity",sightline*sightline)
		ember.visible=sightline>.52
	if elapsed<check_at:return
	check_at=elapsed+.10
	floor_inlay.scale=Vector3.ONE/scale
	# Keep the ember clear of an added upper storey.
	ember.scale.y=1.0/scale.y
	stores.visible=world.shared.wood>=18
	var lanes:=world.director.announced()
	for i in 4:signals[i].visible=i in lanes
	if not scar and world.expedition.bell!=FortExpedition.Bell.DORMANT:
		mark_first_approach(world.expedition.bell_side)

# A pair of dark, branching fractures on the sill remembers the original approach.
# Keep these on the deck, clear of the illuminated lane down the middle.
func mark_first_approach(side:int)->void:
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for hand in [-1,1]:
		for points in [
			[Vector2(.31,8.21),Vector2(.78,8.14),Vector2(1.03,8.54),Vector2(1.47,8.49),Vector2(1.78,8.86),Vector2(2.56,9.11)],
			[Vector2(1.03,8.54),Vector2(.89,9),Vector2(1.19,9.2),Vector2(1.21,9.7)],
			[Vector2(1.47,8.49),Vector2(1.73,8.26),Vector2(2.14,8.21)]]:
			for i in range(1,points.size()):
				var a:=Vector3(hand*points[i-1].x,.022,points[i-1].y)
				var b:=Vector3(hand*points[i].x,.022,points[i].y)
				var edge:=Vector3.UP.cross(b-a).normalized()*.056/float(i)
				for corner in [a-edge,a+edge,b+edge,a-edge,b+edge,b-edge]:surface.add_vertex(corner)
	var charcoal:=StandardMaterial3D.new()
	charcoal.albedo_color=Color("#261e1d")
	charcoal.cull_mode=BaseMaterial3D.CULL_DISABLED
	charcoal.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	scar=MeshInstance3D.new()
	scar.mesh=surface.commit()
	scar.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scar.material_override=charcoal
	scar.rotation.y=side*PI*.5
	floor_inlay.add_child(scar)
