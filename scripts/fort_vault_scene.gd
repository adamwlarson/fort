extends Node3D
## Client-side set, rig animation and spell paint. Only participants load the hall.
const B:=preload("res://scripts/fort_vault_book.gd")
const STONE:=preload("res://assets/shaders/oath_stone.gdshader")
const RIFT:=preload("res://assets/shaders/oath_rift.gdshader")
const WARNING:=preload("res://assets/shaders/oath_warning.gdshader")
var deep:=preload("res://scripts/fort_deep_scene.gd").new()
var lake:MeshInstance3D
var sky:MeshInstance3D
var arena:MeshInstance3D
var v:FortVaults
var entrances:Array[Node3D]=[]
var hall:Node3D
var giant:Node3D
var shield:MeshInstance3D
var shelter:Node3D
var floor_paint:ShaderMaterial
var skin:ShaderMaterial
var pillars:Array[Node3D]=[]
var stage_start:=0.
var chime:=false
var confetti:Node3D
var cast:Array[MeshInstance3D]=[]
var mobs:Array[Node3D]=[]
var kind:=""
var previous:=""
var previous_index:=-1
var last_fx:=-1
var burst:=false
var last_burst:=-1.
var previous_env:Environment
var old_far:=0.
var facing:=Vector2.ZERO
var start_at:=0.
var lights:Array[OmniLight3D]=[]
var reaction:=0.
var remote_number_at:=-1.
var shard: CylinderMesh
var plane:=PlaneMesh.new()

func _init(game:FortVaults)->void:
	v=game;add_child(deep);deep.setup(self,v)
	plane.size=Vector2(35.2,35.2)

func art(key:String)->Node3D:
	var model:=FortArt.asset("kiln_oath_"+key)
	return model if model else Node3D.new()

func boss(i:int)->Node3D:
	var model:=art(B.SIGIL[i]) if i<3 else deep.art(["ivara","orrox","keeper"][i-3])
	var bones:={}
	for part in model.find_children("*","MeshInstance3D",true,false):
		bones[String(part.name)]=part
		part.set_meta("rest",part.transform)
	model.set_meta("bones",bones)
	return model

func pose(model:Node3D,i:int,t:float,wind:float,impact:float)->void:
	var bones:Dictionary=model.get_meta("bones")
	var breath:=sin(t*2.3)
	var rise:=[.066,.117,.24,.192,.084,.057][i] as float
	var bounce:=breath*rise+wind*.29-impact*.41
	for key:String in bones:
		var part:Node3D=bones[key]
		var rest:Transform3D=part.get_meta("rest")
		var q:=Vector3.ZERO
		var lift:=bounce
		var d:float=-1. if key.ends_with("0") else 1.
		if key=="Head" or key=="Jaw":
			q=Vector3(.05*breath-.25*wind+.23*impact,.132*sin(t*1.34),.048*sin(t*1.74))
			if key=="Jaw":q.x+=.121+.067*breath+.34*wind
		elif key.begins_with("Arm"):
			q.x=-.127+.092*sin(t*2.5+d)-wind*(1.62 if i==0 and d>0 else .91)+impact*.27
			q.z=d*(.099+.091*breath+.19*wind)
			q.y=d*(.056*sin(t*2.71)+.11*wind)
		elif key.begins_with("Foot"):
			lift=0.
			q.x=.061*d*sin(t*3.) if i==0 else 0.
		elif key.begins_with("Wing"):
			q.y=d*(.29+.31*sin(t*2.78)+wind*.27)
			q.z=d*(.075*cos(t*2.78)+wind*.17-impact*.28)
		elif key.begins_with("Coil"):
			var n:=key.trim_prefix("Coil").to_int()
			lift=rise*sin(t*2.3-n*.43)+wind*.29-impact*.41
			rest.origin.x+=.27*sin(n*.51+t*1.76)
		elif key=="Moon":q.z=t*.26+wind*.46
		else:q.x=.045*breath-.1*wind+.13*impact
		part.transform=Transform3D(Basis.from_euler(q)*rest.basis,rest.origin+Vector3.UP*lift)

func paint(shader:Shader,i:int,mode:=0)->ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=shader
	for name_ in ["light","accent","dark"]:
		mat.set_shader_parameter(name_,Color({"light":B.LIGHT,"accent":B.ACCENT,"dark":B.DARK}[name_][i]))
	mat.set_shader_parameter("court" if shader==STONE else "kind",mode)
	return mat

func surface(parent:Node3D,mesh:Mesh,pos:Vector3,mat:Material)->MeshInstance3D:
	var m:=MeshInstance3D.new()
	m.mesh=mesh;m.position=pos;m.material_override=mat
	m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	return m

func lamp(parent:Node3D,q:Vector3,c:Color,r:float,e:float)->OmniLight3D:
	var node:=OmniLight3D.new()
	node.light_color=c;node.light_energy=e;node.omni_range=r
	node.position=q;parent.add_child(node)
	return node

func motes(parent:Node3D,color:Color,pos:Vector3,spread:Vector3,count:int)->void:
	var sparks:=CPUParticles3D.new()
	sparks.amount=count;sparks.lifetime=4.;sparks.preprocess=2.
	sparks.position=pos;sparks.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
	sparks.emission_box_extents=spread
	sparks.gravity=Vector3(.12,.38,-.14)
	sparks.direction=Vector3.UP;sparks.spread=60.
	sparks.initial_velocity_min=.43;sparks.initial_velocity_max=1.6
	sparks.scale_amount_min=.3;sparks.scale_amount_max=1.
	var quad:=SphereMesh.new();quad.radial_segments=5;quad.rings=2;quad.radius=.036;quad.height=.121
	var mat:=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;mat.albedo_color=color
	mat.proximity_fade_enabled=true;mat.proximity_fade_distance=1.5
	quad.material=mat;sparks.mesh=quad
	sparks.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(sparks)

func gates()->void:
	deep.door()
	while entrances.size()>v.portals.size():entrances.pop_back().queue_free()
	for i in v.portals.size():
		if i>=entrances.size():
			var node:=art("gate")
			add_child(node);entrances.append(node)
			var disk:=QuadMesh.new();disk.size=Vector2(3.9,3.9)
			surface(node,disk,Vector3.UP*2.378,paint(RIFT,i))
			for d in [-1,1]:FortArt.box_collider(node,Vector3(1.47,4.,1.06),Vector3(2.77*d,1.58,0))
			lamp(node,Vector3.UP*2.4,Color(B.LIGHT[i]),6.,2.3)
			motes(node,Color(B.LIGHT[i]),Vector3.UP,Vector3(1.9,.9,.62),48)
		entrances[i].position=v.portals[i]
		entrances[i].rotation.y=atan2(-v.portals[i].x,-v.portals[i].z)

func build_hall(p:FortPlayer,i:int)->void:
	hall=Node3D.new();hall.position=B.ORIGIN;add_child(hall)
	remote_number_at=-1.;reaction=0.
	shard=CylinderMesh.new();shard.radial_segments=5;shard.rings=1;shard.bottom_radius=.105;shard.top_radius=.001;shard.height=.93
	var crystal:=StandardMaterial3D.new();crystal.albedo_color=Color(B.LIGHT[i])
	crystal.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;shard.material=crystal
	previous_env=p.camera.environment;old_far=p.camera.far
	facing=Vector2(p.look_yaw,p.look_pitch)
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color(B.DARK[i])
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("c5cee9");env.ambient_light_energy=.62
	env.fog_enabled=true;env.fog_density=.0095;env.fog_light_color=Color(B.DARK[i]).lightened(.11)
	p.camera.environment=env;p.camera.far=156.
	FortArt.box_collider(hall,Vector3(110,.55,74) if v.deep.active() else Vector3(36,.55,36),Vector3.DOWN*.275)
	floor_paint=paint(STONE,i,i)
	arena=surface(hall,plane,Vector3.ZERO,floor_paint)
	shelter=Node3D.new();hall.add_child(shelter);shelter.hide()
	var halo:=PlaneMesh.new();halo.size=Vector2.ONE*B.CIRCLE*2.
	var sigil:=ShaderMaterial.new();sigil.shader=preload("res://assets/shaders/oath_shelter.gdshader")
	surface(shelter,halo,Vector3.UP*.071,sigil)
	lamp(shelter,Vector3.UP*2.,Color("41ffac"),8.,3.)
	motes(shelter,Color("73ffcb"),Vector3.UP*.21,Vector3(3.51,.1,3.51),110)
	var label:=Visuals.label_3d("◆    SHELTER    ◆",Color("a6ffd2"),2.42)
	label.no_depth_test=true;label.pixel_size=.013;label.visibility_range_end=48.;shelter.add_child(label)
	var water:=PlaneMesh.new();water.size=Vector2(185,185)
	lake=surface(hall,water,Vector3.DOWN*3.9,paint(RIFT,i,1))
	var dome:=SphereMesh.new();dome.radius=91;dome.height=182
	sky=surface(hall,dome,Vector3.ZERO,paint(RIFT,i,2))
	# Use the same imported meshes on all spokes. Leave sight lines above the floor clear.
	for n in (0 if v.deep.active() else 16):
		var a:float=TAU*(n+.5)/16.
		var col:=art("pillar%d"%i)
		col.position=Vector3(sin(a),0,cos(a))*(30.+4.1*(n%2))
		col.rotation.y=a+PI
		col.scale=Vector3.ONE*(.83+.58*(n%2)+.161*cos(n*1.8))
		hall.add_child(col);pillars.append(col)
		for mesh in col.find_children("*","MeshInstance3D",true,false):
			mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if n%4==0:
			lights.append(lamp(hall,col.position*.52+Vector3.UP*2.,Color(B.LIGHT[i]),11.,2.2))
	if not v.deep.active():motes(hall,Color(B.LIGHT[i]),Vector3.UP*1.7,Vector3(21.,2.,21.),460)
	giant=Node3D.new() if v.deep.active() else boss(i);hall.add_child(giant)
	skin=ShaderMaterial.new();skin.shader=preload("res://assets/shaders/kiln.gdshader")
	for part in giant.get_meta("bones",{}).values():part.material_override=skin
	chime=false;stage_start=v.elapsed
	var bubble:=SphereMesh.new();bubble.radius=3.78;bubble.height=8.45
	var m:=StandardMaterial3D.new();m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;m.albedo_color=Color("56ffd039")
	m.rim_enabled=true;m.rim=1.
	shield=surface(hall,bubble,Vector3.UP*3.61,m)
	shield.hide();giant.hide()
	last_fx=-1;last_burst=-1.;previous="";previous_index=-1
	for door in entrances:door.hide()
	if deep.lift:deep.lift.hide()

func clear_hall(p:FortPlayer)->void:
	if p:
		p.camera.environment=previous_env;p.camera.far=old_far
		p.look_yaw=facing.x;p.look_pitch=facing.y
		p.vault_dash=0.
	for door in entrances:door.show()
	deep.drop();lake=null;sky=null;arena=null
	hall.queue_free();hall=null;giant=null;shield=null
	previous_env=null;cast.clear();mobs.clear();lights.clear();pillars.clear()
	floor_paint=null;skin=null;shelter=null;confetti=null

func change()->void:
	var p:=v.w.local_player()
	if not v.local():
		if hall:clear_hall(p)
		return
	if not p:return
	var s:=v.s
	if not hall:build_hall(p,s.gate)
	var new_stage:bool=v.deep.active() and deep.stage!=s.stage
	if v.deep.active():deep.change(p)
	if s.phase!=previous or previous_index!=s.index or new_stage:
		previous=s.phase;previous_index=s.index;start_at=v.elapsed
		if s.phase in ["trial","boss"] and not v.deep.active():
			p.look_yaw=0.;p.look_pitch=-.146 if s.phase=="boss" else -.317
			p.set_travel_mode(0)
			stage_start=v.elapsed
			floor_paint.set_shader_parameter("room",s.index)
			for n in pillars.size():
				var a:float=TAU*(n+.5+s.index*.71)/16.
				pillars[n].position=Vector3(sin(a),0,cos(a))*(30.+4.1*(n%2))
				pillars[n].rotation.y=a+PI
		if giant:giant.visible=s.phase in ["boss","win","lost","route"] and s.max>0.
		if s.phase=="boss" and v.deep.active():
			v.w.sound.play("deep_kiln" if s.zone==3 else "deep_choir",-10.)
			v.w.sound.play("dragon_roar" if s.zone==3 else "wings",-8.)
		elif s.phase=="boss":v.w.sound.play(["brute_roar","wings","dragon_roar"][s.gate],-5.)
		elif s.phase in ["win","feast","passage","route"]:v.w.sound.play("chest",-5.)
		elif s.phase=="trial":v.w.sound.play("crystal",-9.)
		elif s.phase=="lost":v.w.sound.play("slam",-8.)
		if s.phase=="win":
			confetti=Node3D.new();hall.add_child(confetti)
			confetti.position=Vector3(s.center.x,0,s.center.y)
			lamp(confetti,Vector3.UP*2.,Color(B.LIGHT[s.gate]),12.,4.5)
			motes(confetti,Color("ffe379"),Vector3.UP*1.7,Vector3(4.,1.8,4.),235)
	if s.united and not chime:
		chime=true;v.w.sound.play("oath_united",-11.)
	show_targets()

func show_targets()->void:
	var foes:Array=v.s.foes
	var new_kind:String=foes[0].kind if not foes.is_empty() else ""
	if new_kind!=kind:
		for unit in mobs:unit.queue_free()
		mobs.clear();kind=new_kind
	while mobs.size()>foes.size():mobs.pop_back().queue_free()
	while mobs.size()<foes.size():
		var mob:=deep.art("keeper") if kind in ["brood","keeper"] else art(kind);mobs.append(mob);hall.add_child(mob)
		var hint:=Visuals.label_3d("",Color("ffe7a2"),3.22 if kind=="ward" else 2.74)
		hint.name="Hint";hint.pixel_size=.009;hint.visibility_range_end=42.;mob.add_child(hint)
		if kind=="rune" and mobs.size()==1:
			motes(mob,Color("fff587"),Vector3.ZERO,Vector3(.87,.1,.87),57)
			lamp(mob,Vector3.UP,Color("ffc252"),5.,3.)
	var p:=v.w.local_player()
	for n in mobs.size():
		var q:Vector2=foes[n].pos
		var node:=mobs[n]
		node.position=Vector3(q.x,0,q.y)
		var label:Label3D=node.get_node("Hint")
		if kind=="rune":
			label.text="◆   STEP HERE   ◆" if n==0 else ""
			node.scale=Vector3.ONE*(1. if n==0 else .53)
			node.position.y=.026 if n==0 else -.054
			node.rotation.y=v.elapsed*.66
		else:
			var aim:=B.flat(p.position)-q
			node.rotation.y=atan2(aim.x,aim.y)
			label.text="♦ %d"%ceili(foes[n].hp)
			if kind=="guard":node.position.y=sin(v.elapsed*3.+n)*.18
			if kind in ["brood","keeper"]:
				var big:=kind=="keeper"
				node.scale=Vector3.ONE*(1.5 if big else .724)
				node.position.y=.19+.19*sin(v.elapsed*4.3+n)
				if big:label.text="WARDEN  ·  "+label.text
				for j in 2:
					var arm:=node.get_node_or_null("Arm%d"%j) as Node3D
					if arm:arm.rotation.x=.13*sin(v.elapsed*4.+j)-.42*clampf(float(foes[n].strike)-v.elapsed,0.,1.)-(.85 if big and v.s.cast!="" else 0.)

func mark(shapes:Array,i:int,impact:bool)->void:
	for old in cast:old.queue_free()
	cast.clear();burst=impact
	for shape in shapes:
		var m:=ShaderMaterial.new();m.shader=WARNING
		for j in 5:m.set_shader_parameter(["center","axis","radius","hole","reach"][j],shape[j])
		m.set_shader_parameter("glow",Color(B.LIGHT[i]))
		m.set_shader_parameter("burst",impact)
		var wide:bool=v.deep.active() and v.s.room!="raid"
		if wide:m.set_shader_parameter("limit",64.)
		cast.append(surface(hall,deep.warning if wide else plane,Vector3.UP*.034,m))
		if impact:
			var q:Vector2=shape[0]
			var center:=Vector3(q.x,.02,q.y)
			if shape[3]>0:continue
			var spark:=CPUParticles3D.new()
			spark.one_shot=true;spark.amount=26;spark.lifetime=.48;spark.explosiveness=.96
			spark.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
			spark.emission_box_extents=Vector3(shape[2]*.72,0,shape[4] if shape[3]<0 else shape[2]*.72)
			spark.direction=Vector3.UP;spark.spread=23.
			spark.gravity=Vector3.DOWN*21.;spark.initial_velocity_min=3.5;spark.initial_velocity_max=7.5
			spark.position=center;spark.rotation.y=atan2(shape[1].x,shape[1].y)
			spark.mesh=shard
			spark.finished.connect(spark.queue_free);hall.add_child(spark)

func animate(dt:float)->void:
	if not hall:
		if v.local():change()
		return
	var s:=v.s
	var t:=v.elapsed
	show_targets()
	var dwarf:=v.w.local_player()
	if not dwarf:return
	if v.deep.active():deep.animate(dt,dwarf)
	floor_paint.set_shader_parameter("hero",B.flat(dwarf.position))
	floor_paint.set_shader_parameter("foe",s.center if s.phase=="boss" else Vector2(99,99))
	floor_paint.set_shader_parameter("ward",1. if s.get("shield",false) else 0.)
	shelter.visible=s.finale
	if s.finale:shelter.position=Vector3(s.haven.x,0,s.haven.y)
	if t-stage_start<2.6:
		for n in pillars.size():
			var lift:float=1.-smoothstep(.0,1.65+(n%4)*.21,t-stage_start)
			pillars[n].position.y=-lift*14.-([4.,1.8,0.][s.index] if n%2==0 else 0.)
	var wind:=clampf((t-s.began)/maxf(.01,s.hit-s.began),0.,1.) if s.cast!="" else 0.
	var hit:=1.-clampf((t-s.burst)/.48,0.,1.)
	if s.cast!="":
		if s.fx!=last_fx:
			mark(s.hazards,s.gate,false);last_fx=s.fx
			v.w.sound.play("oath_"+B.SIGIL[s.gate] if s.phase=="boss" else "swing",-10. if s.finale else -15.)
	elif hit>0.:
		if s.burst!=last_burst:
			last_burst=s.burst;mark(s.impact,s.gate,true)
			v.w.sound.play(["slam","frost_shell","arc"][s.gate],-9.)
	elif not cast.is_empty():mark([],s.gate,false)
	for node in cast:node.material_override.set_shader_parameter("time",1.-hit if burst else wind)
	for n in lights.size():lights[n].light_energy=2.1+.44*sin(t*3.+n)+hit*2.5
	if giant and giant.visible:
		var entry:=smoothstep(0.,3.2 if v.deep.active() else 1.1,t-start_at) if s.phase=="boss" else 1.
		var defeat:=smoothstep(0.,2.4,t-start_at) if s.phase in ["win","route"] else 0.
		var stunned:bool=s.breaks>0 and t<s.mercy
		reaction=maxf(0.,reaction-dt*5.)
		giant.position=Vector3(s.center.x,(entry-1.)*6.-defeat*4.7-.73*float(stunned),s.center.y)
		giant.rotation=Vector3(-reaction*.094+.48*defeat+.24*float(stunned),s.yaw,.29*defeat)
		giant.scale=Vector3.ONE*maxf(.005,1.-defeat*.99)
		skin.set_shader_parameter("windup",wind*(1.8 if s.finale else .78))
		skin.set_shader_parameter("fill",.1+reaction*(.11 if v.w.reduced_flash else .47)+defeat*.77)
		if v.deep.active():
			var drop:float=1.-entry
			giant.position+=Vector3(0,drop*(15. if s.zone==1 else 22.),-drop*14.)
			giant.rotation.y+=drop*(TAU if s.zone==1 else .4)
			giant.rotation.x-=drop*.32
			pose(giant,3 if s.zone==1 else 4,t,wind,hit)
		else:pose(giant,s.gate,t,wind,hit)
		shield.visible=s.phase=="boss" and s.get("shield",false)
		shield.position=giant.position+Vector3.UP*3.61

func flash(run:int,spot:Vector2,power:int,id:int)->void:
	if not hall or run!=v.s.run:return
	var mine:=id==multiplayer.get_unique_id()
	if v.s.phase=="boss" and v.s.foes.is_empty():reaction=1.
	# Keep remote volleys from covering the local hit or the next telegraph.
	if not mine:
		if v.elapsed<remote_number_at:return
		remote_number_at=v.elapsed+.18
	var text:=Visuals.label_3d(str(power),Color("#ffdf87") if mine else Color("#d4fffc"),0.)
	text.pixel_size=.016 if mine else .011;text.no_depth_test=true;text.visibility_range_end=41.
	text.position=Vector3(spot.x+randf_range(-.56,.56),2.2 if mine else 3.01,spot.y)
	hall.add_child(text)
	var anim:=text.create_tween()
	anim.tween_property(text,"position:y",4.,.56).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	anim.parallel().tween_property(text,"modulate:a",0.,.27).set_delay(.29)
	anim.tween_callback(text.queue_free)
	v.w.sound.play_at("crystal",B.at(spot,1.6),-11.,1.4)
