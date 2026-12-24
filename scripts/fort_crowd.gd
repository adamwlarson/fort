extends RefCounted
## Share a draw for repeated walk and idle cycles. The original scene and
## skeleton remain attached to the body for close play, attacks and reactions.
const CLAY=preload("res://assets/shaders/crowd_clay.gdshader")
const PAINTED=preload("res://assets/shaders/crowd_painted.gdshader")
const MODELS:={
	"Raider":preload("res://assets/crowd/Raider.res"),
	"Brute":preload("res://assets/crowd/Brute.res"),
	"EmberRunner":preload("res://assets/crowd/EmberRunner.res"),
	"Sapper":preload("res://assets/crowd/Sapper.res"),
	"Prowler":preload("res://assets/crowd/Prowler.res"),
	"Shieldguard":preload("res://assets/crowd/Shieldguard.res"),
	"Ashwing":preload("res://assets/crowd/Ashwing.res"),
	"FireArcher":preload("res://assets/crowd/FireArcher.res"),
	"Bombwing":preload("res://assets/crowd/Bombwing.res"),
	"Cinderlobber":preload("res://assets/crowd/Cinderlobber.res"),
	"Hexer":preload("res://assets/crowd/Hexer.res")
}
class Batch:
	var mesh:=MultiMesh.new()
	var times:=PackedFloat32Array()
	var base:=PackedFloat32Array()
	var step:=PackedFloat32Array()
	var used:=0
	var paint:ShaderMaterial
	func _init(parent:Node3D,kind:String,surface:MeshInstance3D,anim:AnimationPlayer)->void:
		var source:ArrayMesh=MODELS[kind]
		var texture:Texture2D=source.get_meta("poses")
		var spans:PackedInt32Array=source.get_meta("steps")
		var mat:=ShaderMaterial.new()
		var clay:=FortArt.KILN_CAST.has(kind)
		mat.shader=CLAY if clay else PAINTED
		paint=mat
		if clay and FortArt.kiln_foe:mat.set_shader_parameter("menace",FortArt.kiln_foe.get_shader_parameter("menace"))
		mat.set_shader_parameter("poses",texture)
		mat.set_shader_parameter("texel_width",1./texture.get_width())
		if not clay:mat.set_shader_parameter("pigment",surface.mesh.surface_get_material(0).albedo_texture)
		var row:=0
		for i in 2:
			var seconds:=anim.get_animation("Walk" if i else "Idle").length
			times.append(seconds)
			base.append((row+.5)/texture.get_height())
			step.append(spans[i]/(seconds*texture.get_height()))
			row+=spans[i]+1
		mesh.transform_format=MultiMesh.TRANSFORM_3D
		mesh.use_custom_data=true;mesh.use_colors=clay
		mesh.mesh=source
		mesh.instance_count=FortBalance.SURGE_LIMIT
		mesh.visible_instance_count=0
		if clay:
			for i in mesh.instance_count:mesh.set_instance_color(i,Color.WHITE)
		var node:=MultiMeshInstance3D.new()
		node.name="Formation"+kind
		node.multimesh=mesh;node.material_override=mat
		node.extra_cull_margin=2.
		parent.add_child(node)

class Actor:
	var group:Batch
	var surface:MeshInstance3D
	var body:Node3D
	var anim:AnimationPlayer
	var cycle:=-1
	var phase:=0.
	var hold:=0.
	var active:=false
	var close_sq:=196.

	func resume()->void:
		if not active:return
		active=false
		surface.show()
		anim.seek(phase,true)

var groups:Dictionary={}
var active:Array[Actor]=[]
var enabled:=DisplayServer.get_name()!="headless"

## Build a kind's shared draw before its first raider arrives, and show one so it compiles.
func prepare(parent:Node3D,kind:String,surface:MeshInstance3D,anim:AnimationPlayer,at:Transform3D)->void:
	if not groups.has(kind):groups[kind]=Batch.new(parent,kind,surface,anim)
	var g:Batch=groups[kind]
	g.mesh.set_instance_transform(0,at)
	g.mesh.set_instance_custom_data(0,Color(g.base[0],0.,0.,0.))
	g.mesh.visible_instance_count=1

func bind(parent:Node3D,e:Dictionary)->void:
	if not enabled or e.camp!=-1 or e.has("elite") or not e.rigged or not MODELS.has(e.kind):return
	var actor:=Actor.new()
	actor.body=e.node
	actor.surface=e.visual.find_children("*","MeshInstance3D",true,false)[0]
	actor.anim=e.anim
	if e.kind=="Brute":actor.close_sq=900. # Keep individual bone-mounted smoke.
	if not groups.has(e.kind):groups[e.kind]=Batch.new(parent,e.kind,actor.surface,actor.anim)
	actor.group=groups[e.kind]
	e.batch_actor=actor

func take(actor:Actor,pose:int,away:float,clock:float,delta:float,eligible:bool)->bool:
	if actor.cycle!=pose:
		actor.resume()
		actor.cycle=pose;actor.hold=maxf(actor.hold,clock+.14)
		return false
	if not eligible or pose==2 or away<actor.close_sq or clock<actor.hold:
		actor.resume()
		return false
	if not actor.active:
		if away<actor.close_sq+60.:return false
		if actor.anim.current_animation!=("Walk" if pose else "Idle"):return false
		actor.active=true
		actor.phase=actor.anim.current_animation_position
		actor.surface.hide()
	actor.phase=fposmod(actor.phase+delta,actor.group.times[pose])
	active.append(actor)
	return true

func release(e:Dictionary,clock:float)->void:
	var actor:Actor=e.get("batch_actor")
	if not actor:return
	actor.resume()
	actor.hold=clock+.65

func draw()->void:
	if groups.is_empty():return
	for g:Batch in groups.values():g.used=0
	for actor in active:
		if not actor.active:continue
		var g:=actor.group
		var row:=g.base[actor.cycle]+actor.phase*g.step[actor.cycle]
		g.mesh.set_instance_transform(g.used,actor.body.transform)
		g.mesh.set_instance_custom_data(g.used,Color(row,0.,0.,0.))
		g.used+=1
	for g:Batch in groups.values():g.mesh.visible_instance_count=g.used
	active.clear()
