extends RefCounted
## All extra raid effects are local. No gameplay RNG, network fields or lights per actor.
const LIMIT:=96
const MASK_HEIGHT:={"Brute":1.52,"Raider":1.15,"EmberRunner":.67,"Sapper":.97,"Briarhart":1.65,"Gloamwing":1.53,
	"Prowler":1.36,"Shieldguard":1.33,"Hexer":1.5,"Cinderlobber":1.17,"FireArcher":1.38,"Ashwing":1.07,"Bombwing":1.04}
## These let fly on the first frame of the clip, so they glow while they get ready instead of after.
const SHOOTERS:=["Cinderlobber","FireArcher","Bombwing","Ashwing"]
const READY:=.7
var shadows:MultiMesh
var used:=0
var running:=false
var bursts:=0
var chips:PrismMesh
var menace:=-1.

func prepare(world:Node3D)->void:
	if DisplayServer.get_name()=="headless":return
	running=true
	var plane:=PlaneMesh.new()
	plane.size=Vector2(1.65,1.32)
	var shade:=ShaderMaterial.new()
	shade.shader=preload("res://assets/shaders/kiln_contact.gdshader")
	plane.material=shade
	shadows=MultiMesh.new()
	shadows.transform_format=MultiMesh.TRANSFORM_3D
	shadows.mesh=plane
	shadows.instance_count=LIMIT
	shadows.visible_instance_count=0
	var instance:=MultiMeshInstance3D.new()
	instance.name="FootShadows"
	instance.multimesh=shadows
	instance.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(instance)
	chips=PrismMesh.new()
	chips.size=Vector3(.11,.145,.034)
	var clay:=StandardMaterial3D.new()
	clay.vertex_color_use_as_albedo=true
	clay.cull_mode=BaseMaterial3D.CULL_DISABLED
	clay.roughness=.82
	chips.material=clay

## How dark it is, 0 to 1. Shared by every raider's paint and by the formation draws.
func nightfall(amount:float,groups:Dictionary)->void:
	if not FortArt.kiln_foe or absf(amount-menace)<.004:return
	menace=amount
	FortArt.kiln_foe.set_shader_parameter("menace",amount)
	FortArt.kiln_windup.set_shader_parameter("menace",amount)
	for group in groups.values():group.paint.set_shader_parameter("menace",amount)

func contact(pos:Vector3,size:float)->void:
	if used>=LIMIT:return
	shadows.set_instance_transform(used,Transform3D(Basis.IDENTITY.scaled(Vector3(size,1,size)),pos+Vector3.UP*.045))
	used+=1

## Six quads, animated by kiln_smoke.gdshader. Every Brute shares this mesh.
static var plume:ArrayMesh
static func plume_mesh()->ArrayMesh:
	if plume:return plume
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 6:
		for uv in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,0),Vector2(1,1),Vector2(0,1)]:
			st.set_uv(uv)
			st.set_uv2(Vector2(i/6.,fposmod(i*.618,1.)))
			st.add_vertex(Vector3.ZERO)
	plume=st.commit()
	var smoke:=ShaderMaterial.new()
	smoke.shader=preload("res://assets/shaders/kiln_smoke.gdshader")
	plume.surface_set_material(0,smoke)
	plume.custom_aabb=AABB(Vector3(-1.,-2.4,-1.),Vector3(2.,4.8,2.))
	return plume

func bind(e:Dictionary)->void:
	if not running or not FortArt.KILN_CAST.has(e.kind):return
	var surface:MeshInstance3D=e.visual.find_child("FiredClay*",true,false)
	if not surface:return
	e.clay=surface
	surface.material_override=FortArt.kiln_foe
	if e.kind=="Brute":
		var rig:Skeleton3D=e.visual.find_children("*","Skeleton3D",true,false)[0]
		var mantle:=BoneAttachment3D.new()
		mantle.bone_name="mantle"
		rig.add_child(mantle)
		for side in [-1.,1.]:
			var smoke:=MeshInstance3D.new()
			smoke.name="KilnSmoke"
			smoke.mesh=plume_mesh()
			smoke.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			# The mantle bone starts .84 m up, Y along Blender +Z and Z toward the back.
			var chimney:=Vector3(.359*side,1.78+side*.067,-.25)*1.32
			smoke.position=rig.get_bone_global_rest(rig.find_bone("mantle")).affine_inverse()*chimney
			mantle.add_child(smoke)
			smoke.visible=false
			if not e.has("smoke"):e.smoke=[]
			e.smoke.append(smoke)

func pose(e:Dictionary,attacking:bool,close:bool)->void:
	if not e.has("clay"):return
	if e.kind in SHOOTERS:attacking=e.attack>0. and e.attack<READY
	var hot:=attacking or float(e.get("fuse_at",0))>0 or bool(e.get("warning_armed",false))
	e.clay.material_override=FortArt.kiln_windup if hot else FortArt.kiln_foe
	if e.has("smoke"):
		for puffs in e.smoke:puffs.visible=close

func break_mask(world:Node3D,e:Dictionary)->void:
	if not running or bursts>=12 or not e.has("clay"):return
	var camera:=world.get_viewport().get_camera_3d()
	var pos:Vector3=e.node.position
	if not camera or camera.global_position.distance_squared_to(pos)>576 or not camera.is_position_in_frustum(pos+Vector3.UP):return
	var h:float=MASK_HEIGHT.get(e.kind,e.get("aim_height",1.15))
	var fragments:=FortParticles.emitter("Porcelain",10 if e.kind=="Brute" else 6,.54,chips)
	fragments.one_shot=true
	fragments.explosiveness=.99
	fragments.position=pos+Vector3.UP*h+e.node.transform.basis.z*.43
	fragments.spread=106.
	fragments.gravity=Vector3(0,-13,0)
	fragments.initial_velocity_min=1.24
	fragments.initial_velocity_max=2.89
	fragments.angular_velocity_min=-320
	fragments.angular_velocity_max=420
	fragments.scale_amount_curve=FortParticles.curve([.88,1.06,.84,0.])
	fragments.color_ramp=FortParticles.ramp([Color("#fff4bc"),Color("#e09753"),Color("#793a2c")])
	fragments.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(fragments)
	bursts+=1
	fragments.finished.connect(func():
		bursts-=1
		fragments.queue_free(),CONNECT_ONE_SHOT)
	fragments.emitting=true
