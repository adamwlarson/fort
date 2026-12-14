extends RefCounted
## Socket the same library on the living dwarf and the dressing-room rig.
const C:=preload("res://scripts/fort_patterns.gd")
const BASE:=["b04823","dd7c29","7137b9","328ad0","ac1d2d","21845f"]
const STONES:=["ffdf6e","57ffeb","d48bff","a8fbff","ff662b","a2ff8a"]
const RUNES:=["ffffff","5fe5ff","ff6451","a1ff70","e291ff"]
const FINISH:=["b03e20","326f9b","268361"]
static var materials:Dictionary={}
static var ice_mesh:CylinderMesh

static func paint(model:Node3D,tone:String,stone:String,rank:int,hover:=false)->void:
	var key:=tone+stone+str(rank)+str(hover)
	if not materials.has(key):
		var mat:=ShaderMaterial.new()
		mat.shader=preload("res://assets/shaders/forge_wear.gdshader")
		mat.set_shader_parameter("enamel",Color(tone))
		mat.set_shader_parameter("stone_tint",Color(stone))
		mat.set_shader_parameter("temper",float(rank-1))
		mat.set_shader_parameter("suspended",1. if hover else 0.)
		materials[key]=mat
	for mesh in model.find_children("*","MeshInstance3D",true,false):
		mesh.material_override=materials[key]

static func station(kind:String,style:int,rank:int)->Node3D:
	var i:=C.station_index(kind)
	var base:=FortArt.asset("kiln_forge_"+kind.to_lower())
	if base==null:return Node3D.new()
	var glow:String=["ffc568","ff6747","ff8144","7affd7","ca8aff","85ffc2","74dbff","ffbb69"][i]
	paint(base,FINISH[style%3],glow,rank)
	var y:float=[2.08,1.668,2.605,2.168,1.91,2.194,1.465,2.074][i]
	for n in rank:
		var mark:=FortArt.asset("kiln_forge_mark")
		var x:float=(n-(rank-1)*.5)*.268
		mark.position=Vector3(x+(.448 if i==6 else 0.),y-absf(x)*.21,.025)
		mark.scale=Vector3.ONE*(1.08 if i in [4,6] else .62)
		paint(mark,FINISH[style%3],glow,rank,true)
		base.add_child(mark)
	return base

static func make(key:String,id:int,item:Array)->Node3D:
	var part:=FortArt.asset("kiln_forge_"+key)
	if part==null:return Node3D.new()
	if key=="coat":part.set_meta("coat",true)
	var f:=C.family(id)
	paint(part,BASE[f] if not item[2] else C.TONES[item[2]],STONES[f] if not item[1] else RUNES[item[1]],item[0])
	return part

static func clear(node:Node)->void:
	for child in node.get_children():
		if child.has_meta("forged"):
			node.remove_child(child);child.queue_free()

static func socket(rig:Skeleton3D,bone:String,model:Node3D,mirror:=false)->void:
	var index:=rig.find_bone(bone)
	if index<0:model.free();return
	var pin:=BoneAttachment3D.new()
	pin.set_meta("forged",true)
	rig.add_child(pin);pin.bone_name=bone
	var rest:=rig.get_bone_global_rest(index)
	var scale:=Vector3(-1. if mirror else 1.,1.,1.)
	var offset:=Vector3.ZERO
	if bone=="head":
		offset=Vector3(0.,.089 if rest.origin.y<1.055 else .034,-.052)
		scale=Vector3(.923,.87,.929)
	if bone=="chest" and model.has_meta("coat"):
		offset=Vector3(0.,-.036,-.016)
		scale=Vector3(.99,.90,.935)
	model.transform=Transform3D(rest.basis.inverse()*Basis.from_scale(scale),rest.basis.inverse()*offset)
	pin.add_child(model)

static func attach(rig:Skeleton3D,b:Dictionary)->void:
	clear(rig)
	for slot in b.wear:
		var id:int=b.wear[slot]
		var item:Array=b.owned[id]
		var key:String=C.PART[slot]
		if slot==8:continue
		if slot in [1,2,3]:
			for side in [".L",".R"]:
				var name:String=["","upper_arm","foot","hand"][slot]+side
				socket(rig,name,make("mantle"+str(C.family(id)) if slot==1 else key,id,item),side==".L")
			if slot!=1:continue
		if slot==0:key+=str(C.family(id))
		socket(rig,["head","chest","","","chest","pelvis","hand.R","chest"][slot],make(key,id,item))

static func mount(model:Node3D,b:Dictionary)->void:
	clear(model)
	if not b.wear.has(8):return
	var id:int=b.wear[8]
	var part:=make("tack",id,b.owned[id])
	var rigs:=model.find_children("*","Skeleton3D",true,false)
	if not rigs.is_empty() and rigs[0].find_bone("saddle")>=0:
		clear(rigs[0]);socket(rigs[0],"saddle",part)
	else:
		part.set_meta("forged",true);part.position.y=1.43;model.add_child(part)

static func tack(p:FortPlayer,b:Dictionary)->void:
	if not is_instance_valid(p.mount_visual) or not FortMounts.riding(p.travel_mode):return
	if p.mount_rig:clear(p.mount_rig)
	mount(p.mount_visual,b)

static func dress(p:FortPlayer,b:Dictionary)->void:
	if not p.equipment.is_empty():attach(p.equipment.skeleton,b)
	tack(p,b)

static func on_ice(p:FortPlayer)->bool:
	return p.boons.has("ice") and p.travel_mode==0 and p.health>0 and p.position.y<FortGround.WATER+.125 and FortGround.wet(p.position.x,p.position.z)

static func motion(p:FortPlayer,dt:float)->void:
	p.ice_delay-=dt
	if p.ice_delay>0 or not on_ice(p) or DisplayServer.get_name()=="headless":return
	p.ice_delay=.112 if p.velocity.length_squared()>1 else .58
	if not ice_mesh:
		ice_mesh=CylinderMesh.new()
		ice_mesh.radial_segments=6;ice_mesh.top_radius=.81;ice_mesh.bottom_radius=.88;ice_mesh.height=.073
		var frost:=StandardMaterial3D.new()
		frost.albedo_color=Color("#82e5fa");frost.emission_enabled=true;frost.emission=Color("#20547d")
		ice_mesh.material=frost
	var floe:=MeshInstance3D.new()
	floe.mesh=ice_mesh;floe.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	floe.position=Vector3(p.position.x,FortGround.WATER+.008,p.position.z)
	floe.rotation.y=p.position.x*3.
	p.world.add_child(floe)
	var fade:=floe.create_tween()
	fade.tween_interval(.69)
	fade.tween_property(floe,"scale",Vector3.ONE*.01,.57)
	fade.tween_callback(floe.queue_free)