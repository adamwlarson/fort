extends RefCounted
## All extra raid effects are local. No gameplay RNG, network fields or lights per actor.
const LIMIT:=96
const MASK_HEIGHT:={"Brute":1.52,"Raider":1.15,"EmberRunner":.67,"Sapper":.97,"Briarhart":1.65,"Gloamwing":1.53,
	"Prowler":1.36,"Shieldguard":1.33,"Hexer":1.5,"Cinderlobber":1.17,"FireArcher":1.38,"Ashwing":1.07,"Bombwing":1.04,"Kilnmaw":2.7}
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
	# Chimneys as [x, height, z] on the model. The mantle bone runs Y along Blender +Z.
	var chimneys:Array=[]
	if e.kind=="Brute":
		for side in [-1.,1.]:chimneys.append(Vector3(.359*side,1.78+side*.067,-.25)*1.32)
	elif e.kind=="Kilnmaw":chimneys=[Vector3(-.22,1.80,-.13)*1.92,Vector3(.20,1.91,-.17)*1.92,Vector3(0,1.70,-.32)*1.92]
	if chimneys.is_empty():return
	var rig:Skeleton3D=e.visual.find_children("*","Skeleton3D",true,false)[0]
	var mantle:=BoneAttachment3D.new()
	mantle.bone_name="mantle"
	rig.add_child(mantle)
	var home:=rig.get_bone_global_rest(rig.find_bone("mantle")).affine_inverse()
	e.smoke=[]
	for chimney:Vector3 in chimneys:
		var smoke:=MeshInstance3D.new()
		smoke.name="KilnSmoke"
		smoke.mesh=plume_mesh()
		smoke.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		smoke.position=home*chimney
		if e.kind=="Kilnmaw":smoke.scale=Vector3.ONE*1.7
		mantle.add_child(smoke)
		smoke.visible=false
		e.smoke.append(smoke)
	if e.kind=="Kilnmaw":
		# One lamp for the furnace. There is never more than one Kilnmaw.
		var lamp:=OmniLight3D.new()
		lamp.name="Furnace";lamp.light_color=Color(1.,.52,.20);lamp.light_energy=1.7;lamp.omni_range=7.5;lamp.shadow_enabled=false
		lamp.position=home*(Vector3(0,.90,.86)*1.92)
		mantle.add_child(lamp)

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
	var fragments:=FortParticles.emitter("Porcelain",(24 if e.kind=="Kilnmaw" else 10) if e.kind in ["Brute","Kilnmaw"] else 6,.54,chips)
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
