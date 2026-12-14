extends Node3D
## Local kingdom models. Paint, lighting, construction rigs and street life are
## derived from the common charter. One surface per authored landmark.
const B:=preload("res://scripts/fort_kingdom_book.gd")
const Population:=preload("res://scripts/fort_kingdom_people.gd")
const Mountain:=preload("res://scripts/fort_kingdom_mine.gd")
const ShaderPaint:=preload("res://assets/shaders/reign.gdshader")
const WATER:=preload("res://assets/shaders/reign_water.gdshader")
const HEIGHT:=[11.,8.,8.,3.8,21.,6.,7.5,2.,21.,9.5,8.,21.]
var king
var mine:=Mountain.new()
var population:=Population.new()
var lots:Dictionary={}
var paint:Dictionary={}
var clock:=0.
var next_light:=0.
var light_level:=0.

func _ready()->void:
	population.king=king;mine.king=king
	add_child(population);add_child(mine)

func nearby(p:FortPlayer)->int:return population.nearby(p)
func pigment(style:int,stage:int,kind:int,preview:bool)->ShaderMaterial:
	var key:=Vector3i(style,kind if stage!=3 else 0,stage+4*int(preview))
	if not paint.has(key):
		var m:=ShaderMaterial.new();m.shader=ShaderPaint
		m.set_shader_parameter("dye",Color(B.DYE[style]));m.set_shader_parameter("lamp",Color(B.LIGHT[style]))
		if stage<3:m.set_shader_parameter("ceiling",HEIGHT[kind]*[.127,.398,.743][stage])
		paint[key]=m
	return paint[key]

func model(key:String,style:=0,stage:=3,kind:=0,preview:=false)->Node3D:
	var node:=FortArt.asset("kiln_reign_"+key)
	if not node:return Node3D.new()
	var material:=pigment(style,stage,kind,preview)
	for part in node.find_children("*","MeshInstance3D",true,false):
		part.material_override=material
	return node

func building(k:int,style:int,step:=3,preview:=false)->Node3D:
	var a:=model(["forge","spire"][k-10] if k>=10 else B.KINDS[k],style,step,k,preview)
	if k==0:
		var count:=0
		for i in 5:
			if king.s.honors&(1<<i):
				var crest:=trophy(i)
				if i==4:crest.position=Vector3(0,3.967,-3.94);crest.scale=Vector3.ONE*1.283
				else:crest.position=Vector3((-1 if i<2 else 1)*2.55,1.58+2.36*(i%2),-4.48);crest.scale=Vector3.ONE*.252
				a.add_child(crest);count+=1
		if count>0:
			var plinth:=Visuals.box(Vector3(6.7,.87,1.21),Color("674333"),Vector3(0,.44,-4.45));a.add_child(plinth)
	if style>1 and step==3 and k not in [0,7] and not (k==2 and king.lava()):
		var herald:=trophy(style-2)
		herald.position=Vector3(-5.35,1.94,5.78)
		herald.scale=Vector3.ONE*(.44 if style==6 else .146)
		herald.rotation.y=.46
		var stone:=Visuals.box(Vector3(1.49,1.63,1.36),Color("604864"),Vector3(-5.35,.805,5.78))
		a.add_child(stone);a.add_child(herald)
	if k==2 and king.lava() and step==3:
		var crest:=model("skull",6);crest.position=Vector3(0,5.32,3.78);a.add_child(crest)
	return a

func trophy(i:int)->Node3D:
	if i==4:return model("skull",6)
	var path:String=["oath_bell","oath_thorn","oath_star","deep_ivara"][i]
	var crest:=FortArt.asset("kiln_"+path)
	return crest if crest else Node3D.new()

func collide(root:Node3D,k:int)->void:
	match k:
		0:
			for d in [-1,1]:
				for z in [-4,0,4]:FortArt.box_collider(root,Vector3(1.33,6.5,1.33),Vector3(5*d,3.25,z))
				FortArt.box_collider(root,Vector3(.81,1.,8.),Vector3(5*d,.45,0))
				FortArt.box_collider(root,Vector3(1.42,1.,5.94),Vector3(2.55*d,.5,0))
			FortArt.box_collider(root,Vector3(10.5,6.66,2.55),Vector3(0,3.25,-5.36))
		1:
			for q in [Vector4(-3.37,-.3,5.11,5.1),Vector4(2.16,-2.02,5.61,5.73),Vector4(3.21,1.94,3.92,3.91)]:
				FortArt.box_collider(root,Vector3(q.z,4.4,q.w),Vector3(q.x,2.2,q.y))
		2,10:
			FortArt.box_collider(root,Vector3(8.16,4.37,2.92),Vector3(0,2.1,-2.63))
			FortArt.box_collider(root,Vector3(2.24,1.55,.99),Vector3(0,.74,1.12))
			for d in [-1,1]:FortArt.box_collider(root,Vector3(1.,4.11,1.),Vector3(3.71*d,2.,2.41))
		3:
			for q in [Vector3(-3.23,1.64,2.047),Vector3(2.863,-.87,2.328),Vector3(-2.827,-3.047,1.606)]:
				FortArt.box_collider(root,Vector3(q.z*1.89,1.52,1.04),Vector3(q.x,.76,q.y+.64*q.z))
		4,11:FortArt.box_collider(root,Vector3(7.25,13.55,7.25),Vector3.UP*6.75)
		5:FortArt.box_collider(root,Vector3(9.3,4.86,7.61),Vector3(0,2.43,-.46))
		6:
			for i in 4:FortArt.box_collider(root,Vector3(1.42,6.,1.42),Vector3((i-1.5)*5.53,3.,0))
			for d in [-1,1]:FortArt.box_collider(root,Vector3(3.,.57,3.),Vector3(d*5.53,.25,1.91))
		7:
			FortArt.box_collider(root,Vector3(20,.41,5.12),Vector3.DOWN*.177)
			for d in [-1,1]:FortArt.box_collider(root,Vector3(20,.91,.35),Vector3(0,.46,2.38*d))
		8:
			var base:=CylinderShape3D.new();base.height=3.35;base.radius=4.856
			Visuals.add_static_collision(root,base,Vector3.UP*1.64)
			FortArt.box_collider(root,Vector3(5.51,10.,4.8),Vector3.UP*7.45)
		9:
			FortArt.box_collider(root,Vector3(10.6,4.46,3.54),Vector3(0,2.17,-2.71))
			for d in [-1,1]:FortArt.box_collider(root,Vector3(1.15,5.6,1.15),Vector3(d*3.78,2.72,3.43))

func lamp(parent:Node3D,q:Vector3,color:Color,reach:=6.)->OmniLight3D:
	var light:=OmniLight3D.new();light.position=q;light.light_color=color;light.omni_range=reach
	light.light_energy=1.27;light.distance_fade_enabled=true;light.distance_fade_begin=43.;light.distance_fade_length=17.
	parent.add_child(light);return light

func plume(node:Node3D,q:Vector3,mist:=false)->void:
	if DisplayServer.get_name()=="headless":return
	var vapour:=CPUParticles3D.new();vapour.position=q;vapour.amount=24 if mist else 13
	vapour.lifetime=1.24 if mist else 4.15;vapour.preprocess=1.2
	vapour.direction=Vector3.UP;vapour.spread=67. if mist else 21.
	vapour.gravity=Vector3(.26,.31,.04);vapour.initial_velocity_min=.76;vapour.initial_velocity_max=1.52
	vapour.scale_amount_min=.25;vapour.scale_amount_max=.67 if mist else 1.36
	var size:=Curve.new();size.add_point(Vector2(0,.23));size.add_point(Vector2(.61,1.));size.add_point(Vector2(1.,.16))
	vapour.scale_amount_curve=size
	var fade:=Gradient.new()
	fade.colors=PackedColorArray([Color("baffffc5") if mist else Color("786a79b0"),Color("ddd8ee00")])
	vapour.color_ramp=fade
	var ball:=SphereMesh.new();ball.rings=3;ball.radial_segments=7
	var m:=StandardMaterial3D.new();m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;m.vertex_color_use_as_albedo=true
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;ball.material=m;vapour.mesh=ball
	vapour.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(vapour)

func engine(parent:Node3D,pos:Vector3,style:int)->Node3D:
	var casing:=model("engine",style)
	casing.position=pos;parent.add_child(casing)
	var wheel:=model("wheel",style)
	wheel.position=Vector3(0,2.62,1.15);casing.add_child(wheel)
	plume(casing,Vector3(1.86,3.63,-1.41))
	lamp(casing,Vector3(0,2.61,1.64),Color("ffb946"),5.)
	FortArt.box_collider(casing,Vector3(4.82,3.72,3.97),Vector3.UP*1.84)
	return wheel

func decorate(node:Node3D,k:int,style:int)->Node3D:
	var wheel:Node3D
	if k in [0,1,3,4,5,8,9]:
		node.add_child(model("court",style))
		for x in [-6.64,6.64]:
			for z in [-5.014,5.014]:FortArt.box_collider(node,Vector3(1.64,.92,3.15),Vector3(x,.46,z))
	if k==6:
		wheel=model("wheel",style);wheel.position=Vector3(5.53,2.76,2.08);node.add_child(wheel)
		FortArt.box_collider(node,Vector3(4.08,3.8,1.4),Vector3(5.53,2.,2.08))
	if style>1 and k not in [0,7] and not (k==2 and king.lava()):FortArt.box_collider(node,Vector3(1.49,1.91,1.36),Vector3(-5.35,.93,5.78))
	var hue:=Color(B.LIGHT[style])
	if k==6:
		for d in [-1,1]:
			var stream:=QuadMesh.new();stream.size=Vector2(.95,6.01)
			var shader:=ShaderMaterial.new();shader.shader=WATER
			king.w.vaults.theatre.surface(node,stream,Vector3(d*5.53,3.52,2.18),shader)
			plume(node,Vector3(d*5.53,.61,2.),true)
	if k in [2,10]:
		wheel=engine(node,Vector3(-5.91,0,-.54),style)
		wheel.get_parent().scale=Vector3.ONE*.47
	if k==1:
		plume(node,Vector3(-1.79,5.93,-1.03))
		plume(node,Vector3(4.,7.2,-2.75))
	if k in [2,10]:
		for d in [-1,1]:plume(node,Vector3(d*3.56,8.12,-2.27))
		king.w.vaults.theatre.motes(node,Color("ffc049"),Vector3(0,1.06,-1.),Vector3(1.,.36,.47),38)
		if king.lava() and k==2:
			for d in [-1,1]:
				lamp(node,Vector3(d*2.41,.53,.5),Color("ff4f12"),4.)
				var pool:=Visuals.box(Vector3(.63,.1,4.41),Color("ff5a17"),Vector3(2.412*d,.096,.98))
				node.add_child(pool)
				pool.material_override=Visuals.material(Color("ff4c13"),.32,Color("ff5b11"))
	if k==0:
		for d in [-1,1]:lamp(node,Vector3(d*2.,3.52,-.36),Color("ffbb56"),7.65)
		if king.s.honors:lamp(node,Vector3(0,3.6,-2.6),hue,5.)
	if k==9:
		var cart:=model("tram",style);node.add_child(cart);cart.position.z=-.19;cart.scale=Vector3.ONE*.84
		FortArt.box_collider(node,Vector3(2.56,1.73,3.04),Vector3(0,.88,-.19))
	if k!=7:
		var post:=model("post",style);node.add_child(post);post.position=Vector3(6.87,0.,6.77)
		lamp(post,Vector3.UP*3.44,hue,8.)
	return wheel

func refresh()->void:
	mine.refresh()
	for i in lots.keys():
		if i>=king.s.plots.size() or (king.s.plots[i].k>=10 and not king.local()):
			lots[i].node.queue_free();lots.erase(i)
	for i in king.s.plots.size():
		var site:Dictionary=king.s.plots[i]
		if site.k>=10 and not king.local():continue
		var stamp:=str([site.cell,site.k,site.style,site.face,site.step,king.s.honors if site.k in [0,2] else 0])
		if not lots.has(i) or lots[i].stamp!=stamp:
			if lots.has(i):
				var old:Node3D=lots[i].node;old.hide();old.queue_free()
			lots[i]=create(site,stamp)
		var label:Label3D=lots[i].label
		if site.k>=10:lots[i].node.visible=not king.underway(multiplayer.get_unique_id())
		label.text=B.NAME[site.k] if site.step==3 else B.PHASE[site.step]+"   ·   %d/%d"%[site.labor,B.need(site.k)]
	population.refresh()

func create(site:Dictionary,stamp:String)->Dictionary:
	var root:=Node3D.new();root.position=B.at(site);root.rotation.y=site.face*PI*.5;add_child(root)
	var k:int=site.k
	var style:int=6 if k==2 and king.lava() else site.style
	var structure:=building(k,style,site.step);root.add_child(structure)
	var crane:Node3D
	var wheel:Node3D
	if k!=7:
		var floor_:=Visuals.box(Vector3(16.36,.17,16.36),Color("514657"),Vector3.DOWN*.054)
		root.add_child(floor_)
		var mat:=ShaderMaterial.new();mat.shader=preload("res://assets/shaders/reign_floor.gdshader")
		mat.set_shader_parameter("accent",Color(B.DYE[style]));floor_.material_override=mat
	if site.step==3:
		collide(root,k);wheel=decorate(root,k,style)
	else:
		var frame:=model("scaffold");root.add_child(frame);crane=frame.find_child("Hoist",true,false)
		var builder:=FortArt.dwarf(6)
		if builder:
			builder.position=Vector3(3.45,.07,5.06);builder.rotation.y=PI;root.add_child(builder)
			var anim:=FortPlayer.find_animation(builder)
			if anim:
				FortEquipment.pose_clips(anim)
				var tools:=FortEquipment.prepare(builder)
				var hammer:=FortArt.asset("weapon_hammer")
				if hammer:tools.axe.hide();tools.socket.add_child(hammer)
				anim.play("Build" if anim.has_animation("Build") else "Idle")
	var sign:=model("sign",style);root.add_child(sign);sign.position=B.sign_offset(k)
	var label:=Visuals.label_3d("",Color("ffe4a3"),2.68)
	label.visibility_range_end=22.;label.pixel_size=.009;sign.add_child(label)
	return {"node":root,"stamp":stamp,"label":label,"crane":crane,"wheel":wheel,"lights":root.find_children("*","OmniLight3D",true,false)}

func animate(dt:float)->void:
	mine.animate(dt)
	if lots.is_empty():return
	clock+=dt
	population.animate(dt)
	if clock<next_light:return
	next_light=clock+.046
	var night:float=1. if king.w.is_night else smoothstep(.75,1.,1.-king.w.phase_time/king.w.day_length())
	light_level=lerpf(light_level,night,.079)
	for key in paint:
		if key.z<4:paint[key].set_shader_parameter("night",light_level)
	for i in lots:
		var record:Dictionary=lots[i]
		if record.wheel:record.wheel.rotation.z=-clock*.81
		if record.crane:record.crane.rotation.y=sin(clock*.61+float(i))*.49-.41
		for flame:OmniLight3D in record.lights:flame.light_energy=(.91+light_level*2.02)*(.97+.072*sin(clock*6.+i*2.3))
