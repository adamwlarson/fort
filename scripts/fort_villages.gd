class_name FortVillages
extends Node3D

## Settlement art follows the host's rescue rank. Solid foundations are always
## present, so a quest turning in on another machine cannot trap a visitor.
const HOUSE:=["wick_house","cross_house","fall_house"]
const SUMMIT:=["wick_mill","cross_clock","fall_lens"]
const SEASONS:=[Color("#ffbf45"),Color("#fa7728"),Color("#6adffc")]
const POND:=Vector3(5.15,0,-.94)
const STALL:=Vector3(-8.53,0,-.73)
const TOWER:=Vector3(0,0,9.67)
const BOARD:=Vector3(-4.8,0,-1.8)
const PATH:=[Vector3(-3.56,.03,.65),Vector3(-1.95,.03,-2.34),Vector3(1.96,.03,-2.41),Vector3(3.23,.03,.31),Vector3(2.1,.03,2.2),Vector3(-1.93,.03,2.3)]

var rank:=-1
var tier:=1
var phase:=0.
var quiet:=0.
var near:=false
var machinery:Array[Node3D]=[]
var citizens:Array[Dictionary]=[]
var next_resident:=0
var plumes:Array[CPUParticles3D]=[]
var changes:Array[Dictionary]=[]
var shutters:Array[MeshInstance3D]=[]

static func coffer()->Node3D:
	var box:=FortArt.asset("kiln_hamlet_coffer")
	if not box:return FortArt.asset("treasure_chest")
	box.rotation.y=PI
	FortArt.box_collider(box,Vector3(1.37,.84,.86),Vector3(0,.42,0))
	return box

static func board_pos(_tier:int)->Vector3:
	return BOARD

static func build(parent:Node3D,region:int)->void:
	var quarter:=FortVillages.new()
	quarter.name="VillageQuarter"
	quarter.tier=clampi(region,1,3)
	parent.add_child(quarter)
	quarter._lay_out(parent)
	quarter._promote(0)

static func refresh(parent:Node3D,value:int)->void:
	var quarter:=parent.get_node_or_null("VillageQuarter") as FortVillages
	if quarter:quarter._promote(clampi(value,0,4))

func _model(parent:Node3D,title:String,key:String,place:Vector3,yaw:=0.,reach:=104.)->Node3D:
	var root:=FortArt.asset("kiln_hamlet_"+key)
	if not root:root=Node3D.new()
	root.name=title
	root.position=place;root.rotation.y=yaw
	parent.add_child(root)
	for part in root.find_children("*","MeshInstance3D",true,false):
		part.visibility_range_end=reach
		part.visibility_range_end_margin=5.
	return root

func _body(model:Node3D)->StaticBody3D:
	var body:=StaticBody3D.new()
	body.name="SolidGeometry"
	model.add_child(body)
	return body

func _box(body:StaticBody3D,pos:Vector3,size:Vector3,lean:=0.)->void:
	var shape:=BoxShape3D.new()
	shape.size=size
	var child:=CollisionShape3D.new()
	child.position=pos
	child.rotation.z=lean
	child.shape=shape
	body.add_child(child)

func _round(body:StaticBody3D,pos:Vector3,radius:float,height:float)->void:
	var shape:=CylinderShape3D.new()
	shape.radius=radius;shape.height=height
	var child:=CollisionShape3D.new()
	child.position=pos;child.shape=shape
	body.add_child(child)

func _house(index:int)->void:
	var side:=index-1
	var pos:=Vector3(side*6.45,0,5.74-absf(side)*1.15)
	var home:=_model(self,"Cottage"+str(index),HOUSE[tier-1],pos,PI+side*.48,177.)
	home.scale=Vector3.ONE*[.913,1.026,.874][index]
	var body:=_body(home)
	# One body per cottage. Nothing crosses the threshold below the lintel.
	for hand in [-1.,1.]:
		_box(body,Vector3(hand*2.04,1.51,0),Vector3(.21,3.22,3.87))
		_box(body,Vector3(hand*1.47,1.51,1.82),Vector3(1.29,3.22,.24))
		_box(body,Vector3(hand*1.482,.97,2.11),Vector3(.89,.41,.46))
		_box(body,Vector3(hand*1.73,.29,-.65),Vector3(.47,.6,1.8))
		_box(body,Vector3(hand*1.26,4.038,0),Vector3(3.47,.21,4.76),-hand*.746)
	_box(body,Vector3(0,1.5,-1.82),Vector3(4.18,3.22,.21))
	_box(body,Vector3(0,1.44,-1.55),Vector3(1.77,2.93,.6))
	_box(body,Vector3(0,2.84,1.82),Vector3(1.75,.57,.35))
	_box(body,Vector3(0,3.09,0),Vector3(4.22,.27,3.92))
	_box(body,Vector3(0,-.042,0),Vector3(4.24,.11,3.89))
	var windows:=home.find_child("HearthWindows*",true,false) as MeshInstance3D
	if windows:shutters.append(windows)
	if DisplayServer.get_name()=="headless":return
	var smoke:=FortParticles.emitter("HearthSmoke",10,3.1,FortParticles.quad(Vector2(.97,.97)))
	smoke.color_ramp=FortParticles.ramp([Color(.89,.83,.74,.05),Color(.72,.67,.68,.42),Color(.76,.76,.81,0.)])
	smoke.scale_amount_curve=FortParticles.curve([.24,.72,1.25,1.6])
	smoke.gravity=Vector3(.52,.27,.16)
	smoke.initial_velocity_min=.8;smoke.initial_velocity_max=1.05
	smoke.position=Vector3(1.41,5.58,-1.02)
	smoke.local_coords=true
	home.add_child(smoke)
	plumes.append(smoke)
	var flame:=FortParticles.emitter("HearthCinders",9,.76,FortParticles.quad(Vector2(.141,.283),true))
	flame.position=Vector3(.0,.353,-1.075)
	flame.local_coords=true
	flame.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
	flame.emission_box_extents=Vector3(.235,.036,.061)
	flame.gravity=Vector3(.06,.86,0.)
	flame.initial_velocity_min=.26;flame.initial_velocity_max=.65
	flame.scale_amount_curve=FortParticles.curve([.4,.95,.72,.02])
	flame.color_ramp=FortParticles.ramp([Color("#ffdf52"),Color("#ff982c"),Color(1.,.24,.027,0.)])
	home.add_child(flame);plumes.append(flame)

func _light(pos:Vector3,c:Color,r:float,power:float,when:int)->void:
	if DisplayServer.get_name()=="headless":return
	var glow:=OmniLight3D.new()
	glow.position=pos;glow.light_color=c;glow.light_energy=power
	glow.omni_range=r;glow.distance_fade_enabled=true
	glow.distance_fade_begin=23;glow.distance_fade_length=12
	add_child(glow)
	changes.append({"node":glow,"at":when})

func _stage(node:Node3D,part:String,value:int)->void:
	var added:=node.find_child(part+"*",true,false)
	if added:changes.append({"node":added,"at":value})

func _lay_out(parent:Node3D)->void:
	for i in 3:_house(i)
	if DisplayServer.get_name()!="headless":_model(self,"FlowerBeds","gardens",Vector3.ZERO,0.,57.)
	var tower:=_model(self,"Landmark",SUMMIT[tier-1],TOWER,PI,266.)
	var support:=_body(tower)
	_round(support,Vector3(0,.38,0),2.05,1.04)
	_round(support,Vector3(0,3.11,0),1.77,4.43)
	_round(support,Vector3(0,6.8,0),1.87,2.96 if tier<3 else 1.3)
	for part in tower.find_children("*","MeshInstance3D",true,false):
		if not part.name.begins_with("Crown_"):machinery.append(part)
	var board:=_model(parent,"QuestBoard","board",board_pos(tier),PI*.5)
	var pin:=_body(board)
	_box(pin,Vector3(0,1.41,0),Vector3(2.12,1.55,.26))
	for x in [-.98,.98]:_box(pin,Vector3(x,1.1,0),Vector3(.3,2.41,.34))
	_box(pin,Vector3(0,2.41,0),Vector3(2.56,.29,1.16))
	var court:=_model(self,"VillageSquare","square",Vector3.ZERO,0,85.)
	for tile in court.find_children("*","MeshInstance3D",true,false):
		tile.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var well:=_model(self,"Fountain","fountain",POND)
	_round(_body(well),Vector3(0,.24,0),1.36,.61)
	_stage(well,"Crown_fountain",2)
	var shop:=_model(self,"Bakery","market",STALL,PI*.5)
	var counter:=_body(shop)
	_box(counter,Vector3(0,.472,.474),Vector3(3.68,.961,1.))
	for x in [-1.76,1.76]:
		for z in [-.66,.69]:_box(counter,Vector3(x,1.24,z),Vector3(.15,2.48,.15))
	_stage(shop,"Crown_market",3)
	var gate:=_model(self,"FairGate","fair",Vector3.ZERO)
	var posts:=_body(gate)
	for side in [-1.,1.]:
		_round(posts,Vector3(side*5.8,2.58,-6.55),.21,5.24)
		_box(posts,Vector3(side*7.568,.46,-6.55),Vector3(3.6,.98,.24))
		var light:=_model(self,"Lamp"+str(int(side)),"lamp",Vector3(side*3.19,0,2.75))
		_round(_body(light),Vector3(0,1.35,0),.17,2.8)
	_stage(gate,"Crown_fair",4)
	var ribbon:=_model(self,"FairLights","festoon",Vector3(0,4.78,-6.55))
	changes.append({"node":ribbon,"at":4})
	_light(BOARD+Vector3(1.,2.4,0),Color("#ffc06c"),5.,1.52,1)
	_light(Vector3(0,2.,3.51),SEASONS[tier-1],5.9,1.04,1)
	_light(POND+Vector3.UP*1.92,Color("#68edff"),4.55,1.53,2)
	_light(STALL+Vector3(.64,2.,0),Color("#ffb359"),4.4,1.92,3)
	_light(Vector3(0,3.6,-6.55),Color("#ffe488"),6.15,1.32,4)

func _promote(value:int)->void:
	if rank==value:return
	rank=value
	for change in changes:change.node.visible=rank>=change.at
	for glass in shutters:glass.visible=rank>0
	if DisplayServer.get_name()=="headless":
		set_process(false)
		return
	# Actors load on approach. An expedition with several unlocked towns
	# should not animate hidden dwarves at the opposite end of the map.
	_wake(rank>0 and _close())
	set_process(rank>0)

func _local(name_id:String,job:int,pos:Vector3,yaw:float,step:int,route:=false)->void:
	var body:=FortArt.dwarf(job)
	if not body:return
	body.name=name_id;body.position=pos;body.rotation.y=yaw
	add_child(body)
	var player:=FortPlayer.find_animation(body)
	if player:
		FortEquipment.pose_clips(player)
		player.play("Idle")
		player.seek(.34*step)
	for piece in body.find_children("*","MeshInstance3D",true,false):
		piece.visibility_range_end=47.
		piece.visibility_range_end_margin=4.
	citizens.append({"actor":body,"player":player,"at":step,"route":route,"next":1,"pause":0.})

func _close()->bool:
	var camera:=get_viewport().get_camera_3d()
	return camera!=null and camera.global_position.distance_squared_to(global_position)<60.*60.

func _wake(awake:bool)->void:
	near=awake
	for person in citizens:
		person.actor.visible=awake and rank>=person.at
		person.actor.process_mode=Node.PROCESS_MODE_INHERIT if person.actor.visible else Node.PROCESS_MODE_DISABLED
	# In Compatibility, a freshly allocated CPU emitter may still submit
	# its particle buffer before it has emitted its first particle.
	for smoke in plumes:
		smoke.visible=awake
		smoke.emitting=awake

func _process(delta:float)->void:
	quiet-=delta
	if quiet<=0.:
		quiet=.4
		var active:=_close()
		if active!=near:_wake(active)
	phase+=delta
	for part in machinery:
		match part.name:
			"Sails":part.rotation.z=phase*.72
			"Hours":part.rotation.z=-phase*.044
			"Minutes":part.rotation.z=-phase*.53
			"Meridian":part.rotation.y=phase*.59
			"Equator":part.rotation.y=-phase*.46
	if not near:return
	# Rig and texture loading can stall a first visit. Bring in one villager
	# per frame, and wait for the bakery and festival to unlock their actors.
	if next_resident==0:
		_local("Steward",[3,2,1][tier-1],BOARD+Vector3(.68,.03,1.46),1.96,1)
		next_resident=1
	elif next_resident==1 and rank>=3:
		_local("Baker",[4,7,6][tier-1],STALL+Vector3(-.39,0,0),PI*.5,3)
		next_resident=2
	elif next_resident==2 and rank>=4:
		_local("Courier",[5,4,7][tier-1],PATH[0],0.,4,true)
		next_resident=3
	for person in citizens:
		if person.route and person.actor.visible:_stroll(person,delta)

func _stroll(data:Dictionary,delta:float)->void:
	if data.pause>0.:
		data.pause-=delta
		return
	var actor:Node3D=data.actor
	var clip:AnimationPlayer=data.player
	var stop:Vector3=PATH[data.next]
	var d:=stop-actor.position
	var speed:=1.47
	actor.rotation.y=lerp_angle(actor.rotation.y,atan2(d.x,d.z),1.-exp(-10.*delta))
	if clip and clip.current_animation!="Walk":
		clip.play("Walk",.18,speed*clip.get_animation("Walk").length/2.56)
	actor.position=actor.position.move_toward(stop,speed*delta)
	if actor.position.is_equal_approx(stop):
		data.next=(data.next+1)%PATH.size()
		if data.next in [0,2,5]:
			data.pause=1.64
			if clip:clip.play("Idle",.16)
