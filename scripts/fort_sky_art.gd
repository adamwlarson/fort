extends RefCounted
## Decorative geometry only. Keep the road usable for mounts and construction.
const HEIGHTS:=[10.,14.,14.,16.,12.,15.,16.,16.,15.,17.]
const LOOK:=[.34,-.4,.24,-.4,.15,-.31,.33,.15,-.22,-.36]
const SIDES:=[1.,-1.,-1.,1.,-1.,1.,-1.,1.,-1.,-1.]
const SKY:=preload("res://assets/shaders/sky_tale.gdshader")
var sites:Dictionary={}
var last_seed:=-1
var visuals:Node3D
var next_check:=0.
var nearby:Array[int]=[]
var lit:ShaderMaterial
var dim:ShaderMaterial
var seal_plane:=PlaneMesh.new()
var current_mesh:PlaneMesh

func paint(kind:int,tint:Color,light:=.17)->ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=SKY
	mat.set_shader_parameter("flight",kind)
	mat.set_shader_parameter("sky_light",tint)
	mat.set_shader_parameter("fill",light)
	return mat

func model(key:String,parent:Node3D,material:ShaderMaterial)->Node3D:
	var node:=FortArt.asset("kiln_sky_"+key)
	parent.add_child(node)
	for mesh in node.find_children("*","MeshInstance3D",true,false):
		mesh.material_override=material
		mesh.extra_cull_margin=4.
		mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node

func anchor(t,i:int)->Vector3:
	var road:Vector3=t.DIRECTIONS[i]
	var side:=road.cross(Vector3.UP)*float(SIDES[i])
	# Look across the road at the local shrine, never hover directly behind it.
	if i>=5:
		for shrine in t.w.expedition.realms.shrines:
			if shrine.rare!=t.KEYS[i] or FortGround.flat(shrine.node.position,t.center(i))>42.:continue
			if side.dot(shrine.node.position)>0.:side=-side
			break
	var at:Vector3=t.center(i)+road*(5. if i==0 else 14.)+side*(16. if i==0 else 21.)
	at=FortGround.on(at)
	at.y=maxf(at.y,FortGround.on(t.center(i)).y)+HEIGHTS[i]
	return at

func flock(parent:Node3D,bees:bool)->MultiMeshInstance3D:
	var template:=FortArt.asset("kiln_sky_bee" if bees else "kiln_sky_swallow")
	var batch:=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.mesh=template.find_children("*","MeshInstance3D",true,false)[0].mesh
	template.free()
	batch.instance_count=17 if bees else 8
	for j in batch.instance_count:
		var a:=j*2.39
		var v:=Vector3(9.2+sin(3.8*j)*2.,(1. if bees else 3.)+cos(a*2.1)*2.4,0).rotated(Vector3.UP,a)
		var rot:=Basis(Vector3.UP,a+PI)
		batch.set_instance_transform(j,Transform3D(rot.scaled(Vector3.ONE*(.66+.18*sin(a*4.))),v))
	var birds:=MultiMeshInstance3D.new()
	birds.multimesh=batch
	birds.material_override=paint(12 if bees else 11,Color.WHITE)
	birds.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(birds)
	return birds

func plume(parent:Node3D,at:Vector3,tint:Color,smoke:=false,eruption:=false)->CPUParticles3D:
	var size:=2.8 if smoke else (.61 if eruption else .25)
	var p:=FortParticles.emitter("Drift",22 if smoke else 92,4.6 if smoke else 3.6,FortParticles.quad(Vector2.ONE*size,not smoke))
	p.one_shot=false;p.local_coords=true;p.explosiveness=0.
	p.visibility_aabb=AABB(Vector3(-12,-12,-12),Vector3(28,32,24))
	p.emission_shape=CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius=.47 if smoke else (2. if eruption else 5.6)
	p.direction=Vector3.UP;p.spread=32. if eruption else (14. if smoke else 78.)
	p.initial_velocity_min=6. if eruption else .85
	p.initial_velocity_max=11. if eruption else 2.33
	p.gravity=Vector3(1.1,.08,.09) if smoke else Vector3(.33,-6.6 if eruption else -.44,0)
	p.scale_amount_curve=FortParticles.curve([.21,.71,1.48,1.95]) if smoke else FortParticles.curve([.25,1.,.7,.05])
	p.color_ramp=FortParticles.ramp([Color(tint,0),Color(tint,.51 if smoke else 1.),Color(tint,.34 if smoke else .72),Color(tint,0)])
	p.position=at;p.preprocess=2.4
	parent.add_child(p);p.emitting=true
	return p

func falls(parent:Node3D)->ShaderMaterial:
	var mat:=ShaderMaterial.new();mat.shader=preload("res://assets/shaders/sky_falls.gdshader")
	var sheet:=PlaneMesh.new()
	sheet.subdivide_width=28;sheet.subdivide_depth=33
	for n in [-1,0,1]:
		var water:=MeshInstance3D.new()
		water.mesh=sheet;water.material_override=mat
		water.custom_aabb=AABB(Vector3(-4,-16,2),Vector3(8,17,8))
		water.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		water.rotation.y=n*.58
		if n!=0:water.scale=Vector3(.42,.63,1.)
		parent.add_child(water)
	return mat

func create(t,i:int)->void:
	var center:Vector3=t.center(i)
	var tint:=Color(t.COLORS[i])
	var mat:=paint(i,tint,.26 if i in [4,8] else .19)
	var node:=model(t.KEYS[i],visuals,mat)
	node.name=t.KEYS[i].capitalize()
	var origin:=anchor(t,i)
	var aim:Vector3=center-t.DIRECTIONS[i]*13.-origin
	var yaw:float=atan2(aim.x,aim.z)+LOOK[i]
	node.position=origin;node.rotation.y=yaw
	var s:={"node":node,"base":origin,"yaw":yaw,"paint":mat,"marks":[],"last":-1,"motion":0.,"effects":[]}
	sites[i]=s
	s.seals=[]
	if i==2:
		s.gear=model("gear",node,mat)
		s.gear.position=Vector3(0,3.4,3.54)
		for x in [-3.4,3.4]:s.effects.append(plume(node,Vector3(x,7.7,-1.1),Color("#806980"),true))
	if i in [0,1,5,9]:s.birds=flock(node,i==5)
	if i==9:s.water=falls(node)
	if i==7:
		s.embers=plume(node,Vector3.UP*3.,tint,false,true)
		s.effects.append(s.embers)
		s.effects.append(plume(node,Vector3.UP*3.,Color("#6b3e5c"),true))
	else:s.effects.append(plume(node,Vector3.DOWN*3.,tint))
	for n in 3:
		var signal_node:=model("signal",visuals,lit)
		signal_node.hide()
		s.marks.append(signal_node)
		var seal:=MeshInstance3D.new()
		seal.mesh=seal_plane
		seal.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var rune:=ShaderMaterial.new()
		rune.shader=preload("res://assets/shaders/sky_seal.gdshader")
		rune.set_shader_parameter("tone",tint)
		seal.material_override=rune
		visuals.add_child(seal)
		seal.hide()
		s.seals.append(seal)

func current_ring(t,i:int)->MeshInstance3D:
	if not current_mesh:
		current_mesh=PlaneMesh.new()
		current_mesh.subdivide_width=48;current_mesh.subdivide_depth=14
	var ring:=MeshInstance3D.new()
	ring.mesh=current_mesh
	ring.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.custom_aabb=AABB(Vector3(-9,0,-9),Vector3(18,23,18))
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://assets/shaders/sky_current.gdshader")
	mat.set_shader_parameter("tone",Color(t.COLORS[i]))
	ring.material_override=mat
	visuals.add_child(ring)
	ring.position=t.marker(i,1)+Vector3.UP*2.
	return ring

func update_site(t,i:int,p:Vector3,dt:float)->void:
	var s:Dictionary=sites[i]
	var node:Node3D=s.node
	var clock:float=t.w.clock+i*11.7
	var flying:bool=i in [3,5,8]
	var motion:float=move_toward(s.motion,1. if t.done(i) else 0.,dt*.47)
	s.motion=motion
	var pulse:=sin(clock*.68)
	node.position=s.base+Vector3.UP*(pulse*(1.27 if flying else .42)+motion*.75)
	if flying:node.position+=t.DIRECTIONS[i]*sin(clock*.32)*3.8
	node.rotation=Vector3((.36 if i==4 else 0.)+.032*sin(clock*.55),s.yaw+.081*sin(clock*.32),(.13 if flying else .025)*pulse)
	if i==2:s.gear.rotation.z+=dt*(.22+motion*.55)
	if s.has("birds"):
		s.birds.rotation.y+=dt*(.69 if i==5 else .46)
		s.birds.position.y=sin(clock)*.85
	if i==7:s.embers.speed_scale=1.7 if fmod(clock,16.)<2.5 else .76
	if i==9:s.water.set_shader_parameter("flow",.3+motion*.7)
	s.paint.set_shader_parameter("radiance",.24+motion*(.68+.19*sin(clock*2.)))
	var soaring:bool=t.w.local_player().travel_mode==FortMounts.DRAKE and FortGround.flat(p,t.center(i))<92.
	if soaring and not s.has("current"):s.current=current_ring(t,i)
	if s.has("current"):s.current.visible=soaring
	var close:bool=not t.w.is_night and not t.done(i) and FortGround.flat(p,t.center(i))<61.
	for n in 3:
		var mark:Node3D=s.marks[n]
		var seal:MeshInstance3D=s.seals[n]
		mark.visible=close;seal.visible=close
		if not close:continue
		var pos:Vector3=t.marker(i,n)
		var on:bool=t.remaining(i,n)>0
		if t.MODES[i]==t.WARDS:on=not on
		if s.last!=t.value(i):
			(seal.material_override as ShaderMaterial).set_shader_parameter("power",1. if on else .14)
			for mesh in mark.find_children("*","MeshInstance3D",true,false):mesh.material_override=lit if on else dim
		seal.position=pos+Vector3.UP*.19
		seal.rotation.y=clock*.23
		mark.position=pos+Vector3.UP*(1.34+.1*sin(clock*2.4+n))
		mark.rotation.y=atan2(p.x-pos.x,p.z-pos.z)
		mark.rotation.z=.14*sin(clock*1.8+n) if on else -.76
		mark.scale=Vector3.ONE*(.77+.05*pulse if on else .51)
	if close:s.last=t.value(i)

func animate(t,delta:float)->void:
	var pos:Vector3=t.w.local_player().position
	if last_seed!=t.w.expedition.seed_value or not visuals:
		if is_instance_valid(visuals):visuals.queue_free()
		last_seed=t.w.expedition.seed_value;sites.clear();nearby.clear();next_check=0.
		visuals=Node3D.new();visuals.name="SkyTales";t.w.add_child(visuals)
		lit=paint(0,Color("#ffd56a"),.47);lit.set_shader_parameter("radiance",1.)
		dim=paint(0,Color("#88ccff"),.04)
	next_check-=delta
	if next_check<=0.:
		next_check=.35
		nearby.clear()
		for i in t.KEYS.size():
			var dist:=FortGround.flat(t.center(i),pos)
			var active:bool=t.tier(i)<=t.w.hearth_level and dist<365.
			if not sites.has(i):
				if not active:continue
				create(t,i)
				next_check=0.
			var s:Dictionary=sites[i]
			s.node.visible=active
			for fx in s.effects:
				var show_fx:bool=active and dist<110.
				if fx.visible!=show_fx:
					fx.visible=show_fx;fx.emitting=show_fx
			if active:nearby.append(i)
			else:
				for m in s.marks:m.hide()
				for ring in s.seals:ring.hide()
				if s.has("current"):s.current.hide()
	for i in nearby:update_site(t,i,pos,delta)
