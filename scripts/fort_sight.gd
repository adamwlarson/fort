class_name FortSight
extends RefCounted
## Fort 57: the local dwarf stays in view. Raiders between the lens and the dwarf, or right against
## the lens, turn into a screen of dots until they are out of the way. Only their own copy of the
## paint changes; a raider drawn as part of a formation is taken out of it first.
const REACH:=9.
const OFTEN:=.14
const THIN:=.30
const THIN_BOSS:=.62
const SPEED:=5.5
class Veil:
	var amount:=1.
	var goal:=1.
	var meshes:Array=[]
	var before:Array=[] # what each mesh wore: its override, then one entry a surface for plain models
	var paint:ShaderMaterial
	var plain:Array=[]
	var smoke:Array=[]
	var clay:MeshInstance3D
static var veils:Dictionary={} # enemy id -> Veil
static var hushed:Dictionary={} # enemy id -> name and crest put away while it stands at the lens
static var spare:Array[ShaderMaterial]=[]
static var next_look:=0.
static var owner_world:=0

static func paint()->ShaderMaterial:
	if not spare.is_empty():return spare.pop_back()
	var made:=ShaderMaterial.new();made.shader=preload("res://assets/shaders/kiln_veil.gdshader")
	made.set_shader_parameter("veil",1.)
	return made

## How much of this raider may be drawn: 1 when it hides nothing.
static func wanted(eye:Vector3,dwarf:Vector3,foot:Vector3,wide:float,tall:float,boss:bool)->float:
	var line:=dwarf-eye;var length:=line.length()
	if length<.3:return 1.
	var thin:=THIN_BOSS if boss else THIN
	# Right against the lens, wherever it is looking. Only one well behind the lens may stay.
	var near:=Vector3(eye.x,clampf(eye.y,foot.y,foot.y+tall),eye.z).distance_to(Vector3(foot.x,clampf(eye.y,foot.y,foot.y+tall),foot.z))
	if near<wide+.75 and eye.y>foot.y-.8 and eye.y<foot.y+tall+.8 and (foot-eye).dot(line)>-(.5+wide)*length:return thin
	# Closest approach of the view line, seen from above, then whether it passes at body height.
	var flat:=Vector2(line.x,line.z);var gap:=flat.length_squared()
	if gap<.01:return 1.
	var t:=Vector2(foot.x-eye.x,foot.z-eye.z).dot(flat)/gap
	if t<=0. or t>1.-.45/length:return 1.
	var at:=eye+line*t
	if Vector2(at.x-foot.x,at.z-foot.z).length()>wide+.34:return 1.
	return thin if at.y>foot.y-.45 and at.y<foot.y+tall+.35 else 1.

static func tick(w:FortWorld,delta:float)->void:
	if owner_world!=w.get_instance_id():
		owner_world=w.get_instance_id();veils.clear();hushed.clear();next_look=0.
	if w.clock>=next_look:
		next_look=w.clock+OFTEN;_look(w)
	if veils.is_empty():return
	for id in veils.keys():
		var v:Veil=veils[id]
		if not w.enemies.has(id):v.goal=1.
		v.amount=move_toward(v.amount,v.goal,delta*SPEED*(1. if v.goal<v.amount else .7))
		if v.amount>=1. and v.goal>=1.:
			_restore(v,w.enemies.has(id));veils.erase(id);continue
		_wear(v)

## Beside the lens a champion's name and crest are as large as a house.
static func _hush(id:int,e:Dictionary,near:bool)->void:
	if near==hushed.has(id):return
	if near:
		var tags:Array=[]
		for tag:Node3D in [e.get("label"),e.node.get_node_or_null("EliteCrest")]:
			if tag and tag.visible:tags.append(tag);tag.hide()
		hushed[id]=tags;return
	for tag in hushed[id]:
		if is_instance_valid(tag):tag.show()
	hushed.erase(id)

static func _look(w:FortWorld)->void:
	for v:Veil in veils.values():v.goal=1.
	for id in hushed.keys():
		if not w.enemies.has(id):hushed.erase(id)
	var p:=w.local_player()
	var camera:=w.get_viewport().get_camera_3d()
	if not p or camera!=p.camera or p.health<=0:
		for id in hushed.keys():_hush(id,w.enemies[id],false)
		return
	var eye:=camera.global_transform.origin+camera.global_basis.x*camera.h_offset+camera.global_basis.y*camera.v_offset
	var dwarf:=p.global_position+Vector3.UP*(1. if not FortMounts.riding(p.travel_mode) else 1.8)
	for id in hushed.keys():
		if w.enemies[id].node.global_position.distance_to(eye)>REACH:_hush(id,w.enemies[id],false)
	for id in w.enemies_near(eye,REACH):
		var e:Dictionary=w.enemies.get(id,{})
		if e.is_empty() or not is_instance_valid(e.visual):continue
		var big:bool=e.big
		var wide:=1.25 if big else (.82 if e.kind in ["Brute","Stonebear"] else .48)
		var tall:=4.2 if big else (2.5 if e.kind in ["Brute","Stonebear"] else 1.75)
		var want:=wanted(eye,dwarf,e.node.global_position+Vector3.UP*FortReel.lift(e),wide*(1.2 if e.has("elite") else 1.),tall,big)
		if e.has("elite") or hushed.has(id):_hush(id,e,Vector2(e.node.global_position.x-eye.x,e.node.global_position.z-eye.z).length()<(3.4 if hushed.has(id) else 3.))
		if veils.has(id):veils[id].goal=want
		elif want<1.:
			if e.has("batch_actor") and e.batch_actor.active:w.crowd.release(e,w.clock)
			veils[id]=_take(e,want)

static func _take(e:Dictionary,goal:float)->Veil:
	var v:=Veil.new();v.goal=goal
	v.clay=e.get("clay");v.smoke=e.get("smoke",[])
	if v.clay:
		v.paint=paint();v.meshes=[v.clay];v.before=[v.clay.material_override]
		return v
	# Wild animals wear ordinary materials: thin a copy of each.
	if not e.has("meshes"):e.meshes=e.visual.find_children("*","MeshInstance3D",true,false)
	for mesh:MeshInstance3D in e.meshes:
		if not mesh.mesh:continue
		for i in mesh.mesh.get_surface_count():
			var worn:=mesh.get_active_material(i) as BaseMaterial3D
			if not worn:continue
			var copy:BaseMaterial3D=worn.duplicate();copy.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
			v.plain.append([mesh,i,mesh.get_surface_override_material(i),mesh.material_override,copy])
	return v

static func _wear(v:Veil)->void:
	if v.clay:
		if not is_instance_valid(v.clay):return
		var worn:=v.clay.material_override as ShaderMaterial
		if worn!=v.paint:
			# The raider drew back to strike or calmed down: keep the glow, keep the dots.
			v.before[0]=worn
			for key in ["windup","menace","fill"]:v.paint.set_shader_parameter(key,worn.get_shader_parameter(key) if worn and worn.get_shader_parameter(key)!=null else {"windup":0.,"menace":0.,"fill":.1}[key])
			v.clay.material_override=v.paint
		v.paint.set_shader_parameter("veil",v.amount)
		for puffs in v.smoke:
			if is_instance_valid(puffs):puffs.visible=false
		return
	for part in v.plain:
		if not is_instance_valid(part[0]):continue
		part[4].albedo_color.a=v.amount
		if part[3]:part[0].material_override=part[4]
		else:part[0].set_surface_override_material(part[1],part[4])

static func _restore(v:Veil,alive:=true)->void:
	if v.clay:
		if is_instance_valid(v.clay) and v.clay.material_override==v.paint:v.clay.material_override=v.before[0]
		for puffs in v.smoke:
			if is_instance_valid(puffs):puffs.visible=alive
		if spare.size()<16:spare.append(v.paint)
		return
	for part in v.plain:
		if not is_instance_valid(part[0]):continue
		if part[3]:part[0].material_override=part[3]
		else:part[0].set_surface_override_material(part[1],part[2])
