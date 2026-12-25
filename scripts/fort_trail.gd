class_name FortTrail
extends MeshInstance3D
## Fort 54: the arc a weapon cuts through the air. The blade is sampled when the skeleton has its
## final pose, and the gaps between frames are filled along a curve, so it stays round at 30 FPS.
## Fort 57: broad, bright and tapered. Points are kept relative to the dwarf, so a step or a turn of
## the camera carries the arc along instead of smearing it.
const FILL:=6
const TINTS:={"Axe":Color("#ffb45e"),"Runeblade":Color("#8ba4ff"),"Greatmaul":Color("#ffa04a"),"Hammer":Color("#ff9440"),"Warpick":Color("#9fc9ff"),"Pike":Color("#bfe4ff"),"Cleaver":Color("#ffc070")}
## By power: how long the arc hangs, how far past the tip it reaches, how strong it is drawn.
const LIFE:=[.2,.21,.27,.34,.44]
const STRETCH:=[1.,1.42,1.58,1.62,1.8]
const STRENGTH:=[0.,.86,1.05,1.12,1.3]
## The arc is kept as round as the arm that swings it: distances are taken from the shoulders.
const PIVOT:=Vector3(0,1.05,0)
static var base:ShaderMaterial
static var spans:Dictionary={}
var player:FortPlayer
var paint:ShaderMaterial
var ribbon:=ImmediateMesh.new()
var ages:=PackedFloat32Array()
var roots:=PackedVector3Array()
var tips:=PackedVector3Array()
var from:=0.
var until:=0.
var held:=Vector2.ZERO
var life:=.2
var stretch:=1.4

static func attach(p:FortPlayer)->FortTrail:
	if not base:
		base=ShaderMaterial.new();base.shader=preload("res://assets/shaders/swing_trail.gdshader")
	var trail:=FortTrail.new()
	trail.name="SwingTrail";trail.player=p;trail.top_level=true
	trail.mesh=trail.ribbon
	trail.paint=base.duplicate();trail.material_override=trail.paint
	trail.cast_shadow=SHADOW_CASTING_SETTING_OFF
	trail.extra_cull_margin=2.
	trail.visible=false
	p.add_child(trail)
	trail.global_transform=Transform3D(Basis.IDENTITY,p.presentation.global_position)
	(p.equipment.skeleton as Skeleton3D).skeleton_updated.connect(trail._sample)
	return trail

## Where the business end of a weapon starts and stops along its haft.
static func span(socket:Node3D,model:Node3D,key:String)->Vector2:
	if spans.has(key):return spans[key]
	var top:=.3
	var inverse:=socket.global_transform.affine_inverse()
	for part in model.find_children("*","MeshInstance3D",true,false):
		top=maxf(top,(inverse*part.global_transform*part.get_aabb()).end.y)
	spans[key]=Vector2(top*.46,top*.99)
	return spans[key]

## Draw from `start` to `stop` seconds from now. `power` runs 1 light, 2 strong, 3 heavy, 4 signature.
func begin(start:float,stop:float,power:int)->void:
	power=clampi(power,1,4)
	var tool:bool=player.weapon=="Axe"
	var model:Node3D=player.equipment.axe if tool else player.weapon_visual
	if not is_instance_valid(model):return
	held=span(player.equipment.socket,model,player.weapon_asset_key if not tool else "axe")
	from=start;until=stop
	life=LIFE[power];stretch=STRETCH[power]
	ages.clear();roots.clear();tips.clear()
	tint(TINTS.get(player.weapon,Color("#ffb45e")),STRENGTH[power])
	visible=true

func tint(color:Color,strength:float)->void:
	paint.set_shader_parameter("tint",color)
	paint.set_shader_parameter("strength",strength*(.55 if player.world.reduced_flash else 1.))

## The swing was given up: what is already in the air fades, nothing new is drawn.
func stop()->void:
	until=0.

func _sample()->void:
	if not visible or from>0. or until<=0.:return
	var grip:Transform3D=player.equipment.socket.global_transform
	var skeleton:Skeleton3D=player.equipment.skeleton
	var hand:BoneAttachment3D=player.equipment.hand
	var bone:=skeleton.find_bone(hand.bone_name)
	if bone>=0:grip=skeleton.global_transform*skeleton.get_bone_global_pose(bone)*(player.equipment.socket as Node3D).transform
	var a:Vector3=grip*Vector3(0,held.x,0)
	var b:Vector3=grip*Vector3(0,held.y*stretch,0)
	if player.weapon=="Pike" and is_instance_valid(player.weapon_visual):
		# A thrust travels along its own haft: draw a streak round the point instead of an arc.
		var up:=Vector3.UP*.085*stretch
		var point:Vector3=player.weapon_visual.global_transform*Vector3(0,held.y/.82,0)
		a=point-up;b=point+up
	var anchor:=player.presentation.global_position
	a-=anchor;b-=anchor
	if not tips.is_empty() and tips[tips.size()-1].distance_squared_to(b)<.0004:return
	ages.append(0.);roots.append(a);tips.append(b)

## Between two samples, on the curve and at the arm's own length.
static func round_off(points:PackedVector3Array,i:int,z:int,n:int,t:float)->Vector3:
	var at:=points[i].cubic_interpolate(points[i+1],points[z],points[n],t)-PIVOT
	var arm:=lerpf(points[i].distance_to(PIVOT),points[i+1].distance_to(PIVOT),t)
	return PIVOT+at*lerpf(1.,arm/maxf(.05,at.length()),.8)

func _process(delta:float)->void:
	if not visible:return
	global_position=player.presentation.global_position
	if player.hold>0.:return
	from-=delta;until-=delta
	for i in ages.size():ages[i]+=delta
	while not ages.is_empty() and ages[0]>life:
		ages.remove_at(0);roots.remove_at(0);tips.remove_at(0)
	ribbon.clear_surfaces()
	if ages.size()<2:
		if until<=0.:visible=false
		return
	var pike:=player.weapon=="Pike"
	ribbon.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var last:=ages.size()-1
	for i in last:
		var z:=maxi(i-1,0)
		var n:=mini(i+2,last)
		for k in FILL+(1 if i==last-1 else 0):
			var t:=float(k)/FILL
			var age:=clampf(lerpf(ages[i],ages[i+1],t)/life,0.,1.)
			var tip:=tips[i].cubic_interpolate(tips[i+1],tips[z],tips[n],t) if pike else round_off(tips,i,z,n,t)
			# The tail narrows toward its bright edge.
			var root:=roots[i].cubic_interpolate(roots[i+1],roots[z],roots[n],t).lerp(tip,age*age*.8)
			ribbon.surface_set_uv(Vector2(age,0.));ribbon.surface_add_vertex(root)
			ribbon.surface_set_uv(Vector2(age,1.));ribbon.surface_add_vertex(tip)
	ribbon.surface_end()
