class_name FortBurst
extends RefCounted
## Fort 56: every flash, blast, wave and warning in the game. Each one is a single mesh moved by a
## shader from one number, `age`, so a big fight costs a few draws and no scripts per particle.
## Everything stands up from the ground: flat rings used to vanish into the grass.
const LIMIT:=72
const LIGHTS:=3
static var meshes:Dictionary={}
static var live:=0
static var lit:=0

static func quiet()->bool:return DisplayServer.get_name()=="headless"

# ------------------------------------------------------------------ meshes
static func _quads(count:int,vertical:=false)->ArrayMesh:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in count:
		for uv in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,0),Vector2(1,1),Vector2(0,1)]:
			st.set_uv(uv);st.set_uv2(Vector2(fposmod(i*.61803+.137,1.),float(i)/count));st.add_vertex(Vector3.ZERO)
	return st.commit()

static func _wall(steps:int)->ArrayMesh:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in steps:
		var a:=float(i)/steps;var b:=float(i+1)/steps
		for uv in [Vector2(a,0),Vector2(b,0),Vector2(b,1),Vector2(a,0),Vector2(b,1),Vector2(a,1)]:
			st.set_uv(uv);st.add_vertex(Vector3(cos(uv.x*TAU),uv.y,sin(uv.x*TAU)))
	return st.commit()

static func _lumps(count:int,spike:bool)->ArrayMesh:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in count:
		var tag:=Vector2(fposmod(i*.61803+.213,1.),float(i)/count)
		var ring:Array[Vector3]=[];var n:=5 if spike else 4
		for k in n:
			var a:=TAU*k/n+i;var r:=1.+.28*sin(i*7.+k*3.)
			ring.append(Vector3(cos(a)*r,0.,sin(a)*r) if spike else Vector3(cos(a)*r*.6,.12*sin(i+k*2.),sin(a)*r*.6))
		var top:=Vector3(.1*sin(i),1.,.1*cos(i))*(1. if spike else .55);var bottom:=Vector3(0,-.5,0)
		for k in n:
			var faces:Array=[[ring[k],top,ring[(k+1)%n]]]
			if not spike:faces.append([ring[(k+1)%n],bottom,ring[k]])
			for face in faces:
				var normal:Vector3=(face[1]-face[0]).cross(face[2]-face[0]).normalized()
				# Godot draws clockwise faces; a wrong way round one would be lit from the inside.
				if normal.dot(face[0]+face[1]+face[2]-Vector3(0,.6 if spike else 0.,0))<0.:normal=-normal
				else:face=[face[0],face[2],face[1]]
				for v in face:
					st.set_normal(normal);st.set_uv(Vector2(0,clampf(v.y,0,1)));st.set_uv2(tag);st.add_vertex(v)
	return st.commit()

static func _disc()->ArrayMesh:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n:=56
	for i in n:
		var a:=TAU*i/n;var b:=TAU*(i+1)/n
		var p:=Vector3(cos(a),0,sin(a));var q:=Vector3(cos(b),0,sin(b))
		for v in [[Vector3.ZERO,0.],[p,1.],[q,1.]]:
			st.set_uv(Vector2(0,v[1]));st.set_uv2(Vector2.ZERO);st.add_vertex(v[0])
		_rail(st,p,q)
	return st.commit()

## A lane one unit half-wide and one long, toward -Z.
static func _lane()->ArrayMesh:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n:=12
	for i in n:
		var a:=float(i)/n;var b:=float(i+1)/n
		for uv in [Vector2(-1,a),Vector2(1,a),Vector2(1,b),Vector2(-1,a),Vector2(1,b),Vector2(-1,b)]:
			st.set_uv(uv);st.set_uv2(Vector2.ZERO);st.add_vertex(Vector3(uv.x,0,-uv.y))
		for side in [-1.,1.]:_rail(st,Vector3(side,0,-a),Vector3(side,0,-b))
	_rail(st,Vector3(-1,0,-1),Vector3(1,0,-1))
	return st.commit()

## A fan of a dragon's breath, 72 degrees wide, toward -Z.
static func _cone()->ArrayMesh:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n:=18;var way:=func(k:int)->Vector3:return Vector3.FORWARD.rotated(Vector3.UP,-PI/5+k*PI*.4/n)
	for i in n:
		var p:Vector3=way.call(i);var q:Vector3=way.call(i+1)
		for v in [[Vector3.ZERO,0.],[p,1.],[q,1.]]:
			st.set_uv(Vector2(0,v[1]));st.set_uv2(Vector2.ZERO);st.add_vertex(v[0])
		_rail(st,p,q)
	for k in [0,n]:
		for i in 6:_rail(st,way.call(k)*(i/6.),way.call(k)*((i+1)/6.))
	return st.commit()

static func _rim()->ArrayMesh:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 64:_rail(st,Vector3(cos(TAU*i/64),0,sin(TAU*i/64)),Vector3(cos(TAU*(i+1)/64),0,sin(TAU*(i+1)/64)))
	return st.commit()

static func _rail(st:SurfaceTool,p:Vector3,q:Vector3)->void:
	for v in [[p,0.],[q,0.],[q,1.],[p,0.],[q,1.],[p,1.]]:
		st.set_uv(Vector2.ZERO);st.set_uv2(Vector2(1.,v[1]));st.add_vertex(v[0]+Vector3.UP*v[1])

## Fort 57. A band of `steps` quads: UV.x along it, UV.y across.
static func _band(steps:int,copies:=1)->ArrayMesh:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for c in copies:
		for i in steps:
			var a:=float(i)/steps;var b:=float(i+1)/steps
			for uv in [Vector2(a,0),Vector2(b,0),Vector2(b,1),Vector2(a,0),Vector2(b,1),Vector2(a,1)]:
				st.set_uv(uv);st.set_uv2(Vector2(float(c)/copies,fposmod(c*.61803+.3,1.)));st.add_vertex(Vector3(uv.x,uv.y,0))
	return st.commit()

## A dwarf's shield, two units tall, bulging toward +Z. UV2.x is the distance from its rim.
static func _shield()->ArrayMesh:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wide:=func(y:float)->float:return .84-.05*sin(clampf((y-.1)/.9,0.,1.)*PI) if y>.1 else .84*pow(maxf(0.,1.-pow((.1-y)/1.1,1.7)),.8)
	var put:=func(u:float,y:float)->void:
		var half:float=wide.call(y)
		var top:=.88+.12*pow(1.-absf(u),1.6)+.07*pow(absf(u),4.) # a point in the middle, ears at the corners
		var x:=u*half
		var rise:=y if y<.1 else lerpf(.1,top,(y-.1)/.9)
		st.set_uv(Vector2(x,y));st.set_uv2(Vector2(minf(half*(1.-absf(u)),minf((1.-y)*.9,(1.+y)*.7)),0.));st.add_vertex(Vector3(x,rise,.34*(1.-x*x)-.10*y*y))
	for j in 14:
		for i in 12:
			var u:=-1.+i/6.;var v:=-1.+i/6.+1./6.
			var y:=-1.+j/7.;var z:=-1.+j/7.+1./7.
			for c in [[u,y],[v,y],[v,z],[u,y],[v,z],[u,z]]:put.call(c[0],c[1])
	return st.commit()

## The Warden's bell, one unit tall. UV: (round it, up it).
static func _bell()->ArrayMesh:
	var profile:=[Vector2(.70,.03),Vector2(.76,.0),Vector2(.75,.05),Vector2(.60,.16),Vector2(.49,.34),Vector2(.43,.55),Vector2(.39,.72),Vector2(.33,.85),Vector2(.20,.94),Vector2(.09,.965),Vector2(.09,1.04),Vector2(.0,1.06)]
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);st.set_smooth_group(0)
	var n:=28
	for i in profile.size()-1:
		for j in n:
			for c in [[i,j],[i,j+1],[i+1,j+1],[i,j],[i+1,j+1],[i+1,j]]:
				var q:Vector2=profile[c[0]];var a:float=TAU*c[1]/n
				st.set_uv(Vector2(float(c[1])/n,clampf(q.y,0.,1.)));st.add_vertex(Vector3(cos(a)*q.x,q.y,sin(a)*q.x))
	st.generate_normals()
	return st.commit()

static func mesh(kind:String)->ArrayMesh:
	if meshes.has(kind):return meshes[kind]
	var made:ArrayMesh
	match kind:
		"puff":made=_quads(26)
		"puff_small":made=_quads(9)
		"spark":made=_quads(30)
		"spark_small":made=_quads(9)
		"star":made=_quads(1)
		"wave":made=_wall(48)
		"chunk":made=_lumps(16,false)
		"spike":made=_lumps(22,true)
		"warning":made=_disc()
		"lane":made=_lane()
		"cone":made=_cone()
		"rim":made=_rim()
		"arc":made=_band(72)
		"helix":made=_band(40,4)
		"slash","pow","crack":made=_quads(1)
		"gather":made=_quads(22)
		"shield":made=_shield()
		"bell":made=_bell()
	meshes[kind]=made
	return made

const SHADERS:={"puff":preload("res://assets/shaders/burst_puff.gdshader"),"spark":preload("res://assets/shaders/burst_spark.gdshader"),
	"star":preload("res://assets/shaders/burst_star.gdshader"),"wave":preload("res://assets/shaders/burst_wave.gdshader"),
	"chunk":preload("res://assets/shaders/burst_chunk.gdshader"),"spike":preload("res://assets/shaders/burst_spike.gdshader"),
	"warning":preload("res://assets/shaders/burst_warning.gdshader"),"ribbon":preload("res://assets/shaders/burst_ribbon.gdshader"),
	"arc":preload("res://assets/shaders/burst_arc.gdshader"),"slash":preload("res://assets/shaders/burst_slash.gdshader"),
	"pow":preload("res://assets/shaders/burst_pow.gdshader"),"crack":preload("res://assets/shaders/burst_crack.gdshader"),
	"shield":preload("res://assets/shaders/burst_shield.gdshader"),"bell":preload("res://assets/shaders/burst_bell.gdshader"),
	"helix":preload("res://assets/shaders/burst_helix.gdshader"),"gather":preload("res://assets/shaders/burst_gather.gdshader"),"ghost":preload("res://assets/shaders/burst_ghost.gdshader")}

## One burst. `kind` names the mesh, its first word the shader. Returns null when nothing is drawn.
static func throw(parent:Node,kind:String,at:Vector3,seconds:float,values:Dictionary,reach:=6.,must:=false)->MeshInstance3D:
	if quiet() or (live>=LIMIT and not must):return null
	if kind=="star" and not must and parent.get("reduced_flash")==true:return null
	var node:=MeshInstance3D.new()
	node.name="Burst"
	node.mesh=mesh(kind)
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb=AABB(Vector3(-reach,-2.,-reach),Vector3(reach*2.,reach+4.,reach*2.))
	node.position=at
	_age(parent,node,"warning" if kind in ["lane","cone","rim"] else kind.get_slice("_",0),seconds,values)
	return node

static func _age(parent:Node,node:MeshInstance3D,shader:String,seconds:float,values:Dictionary)->void:
	var paint:=ShaderMaterial.new();paint.shader=SHADERS[shader]
	for key in values:paint.set_shader_parameter(key,values[key])
	paint.set_shader_parameter("age",0.)
	node.material_override=paint
	parent.add_child(node)
	live+=1
	node.tree_exited.connect(func():live-=1,CONNECT_ONE_SHOT)
	var tween:=node.create_tween()
	tween.tween_property(paint,"shader_parameter/age",1.,seconds)
	tween.tween_callback(node.queue_free)

## A short light. Only a few at once: each one is another pass over the ground around it.
static func light(parent:Node,at:Vector3,color:Color,energy:float,reach:float,seconds:float)->void:
	if quiet() or lit>=LIGHTS or parent.get("reduced_flash")==true:return
	var lamp:=OmniLight3D.new();lamp.position=at;lamp.light_color=color;lamp.light_energy=energy;lamp.omni_range=reach;lamp.shadow_enabled=false
	parent.add_child(lamp);lit+=1
	lamp.tree_exited.connect(func():lit-=1,CONNECT_ONE_SHOT)
	var tween:=lamp.create_tween()
	tween.tween_property(lamp,"light_energy",0.,seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_callback(lamp.queue_free)

## Too far to be worth drawing.
static func distant(parent:Node,at:Vector3,limit:=70.)->bool:
	if quiet() or not parent.is_inside_tree():return true
	var camera:=parent.get_viewport().get_camera_3d()
	return camera!=null and camera.global_position.distance_squared_to(at)>limit*limit

# ------------------------------------------------------------------ recipes
static func wave(parent:Node,at:Vector3,radius:float,tint:Color,seconds:=.6,height:=.85,strength:=1.)->void:
	throw(parent,"wave",at,seconds,{"radius":radius,"height":height,"tint":tint,"strength":strength},radius*1.2)

static func sparks(parent:Node,at:Vector3,tint:Color,speed:=6.,seconds:=.45,small:=true,width:=.045,extra:={})->void:
	var values:={"tint":tint,"speed":speed,"seconds":seconds,"width":width}
	values.merge(extra,true)
	throw(parent,"spark_small" if small else "spark",at,seconds,values,speed*seconds+1.)

static func puffs(parent:Node,at:Vector3,radius:float,size:float,seconds:float,core:Color,body:Color,dregs:Color,small:=true,rise:=.8,squash:=.7,cover:=1.)->void:
	throw(parent,"puff_small" if small else "puff",at,seconds,{"radius":radius,"puff":size,"core":core,"body":body,"dregs":dregs,"rise":rise,"squash":squash,"cover":cover},radius+size*2.)

const DUST:=Color(.60,.50,.37,.34)
static func dust(parent:Node,at:Vector3,radius:float,size:=.55,seconds:=.8,small:=true)->void:
	puffs(parent,at,radius,size*.85,seconds,Color(.74,.63,.47),Color(.66,.55,.41),DUST,small,.25,.12,.74)

static func explosion(parent:Node,at:Vector3,radius:float)->void:
	if distant(parent,at,110.):return
	var calm:bool=parent.get("reduced_flash")==true
	var size:=clampf(radius/4.,.6,1.7)
	puffs(parent,at+Vector3.UP*.25,radius*.80,1.05*size,.95,Color(1.,.80,.42) if calm else Color(1.,.96,.74),Color(1.,.45,.08),Color(.20,.15,.19,.82),false,1.5*size,.95)
	wave(parent,at+Vector3.UP*.04,radius,Color(1.,.62,.25),.55,.95*size)
	sparks(parent,at+Vector3.UP*.4,Color(1.,.62,.18),7.5*size,.75,false,.055*size)
	throw(parent,"chunk",at+Vector3.UP*.2,1.05,{"seconds":1.05,"speed":5.4*size,"size":.26*size,"tint":Color(.42,.29,.20),"alternate":Color(.22,.17,.18),"glow":1.2},radius*1.5)
	light(parent,at+Vector3.UP*1.4,Color(1.,.62,.28),5.5,radius*2.6,.38)

## A heavy blow on the ground: stone thrown up, dust rolling out. `power` near 1 is a boss.
static func slam(parent:Node,at:Vector3,radius:float,tint:Color,power:=1.)->void:
	if distant(parent,at,110.):return
	throw(parent,"spike",at,1.15,{"radius":radius,"height":.95*power,"tint":Color(.34,.27,.24),"tip":Color(.72,.60,.46)},radius*1.4)
	wave(parent,at+Vector3.UP*.04,radius*1.08,tint,.62,1.15*power)
	dust(parent,at+Vector3.UP*.1,radius*.95,.95*power,1.05,false)
	throw(parent,"chunk",at+Vector3.UP*.1,1.,{"seconds":1.,"speed":4.6+power,"size":.24*power,"tint":Color(.52,.42,.32),"alternate":Color(.34,.28,.25)},radius*1.5)
	sparks(parent,at+Vector3.UP*.3,tint,5.5,.5,false,.05,{"reach":radius*.25})

static func ice(parent:Node,at:Vector3,radius:float)->void:
	if distant(parent,at,110.):return
	throw(parent,"spike",at,1.35,{"radius":radius,"height":1.25,"tint":Color(.36,.68,.92),"tip":Color(.92,.99,1.),"glow":.45},radius*1.4)
	wave(parent,at+Vector3.UP*.04,radius,Color(.62,.90,1.),.6,.95)
	puffs(parent,at+Vector3.UP*.2,radius*.85,.8,1.1,Color(1.,1.,1.),Color(.72,.92,1.),Color(.72,.88,.98,.30),false,.4,.16,.65)
	throw(parent,"chunk",at+Vector3.UP*.3,.95,{"seconds":.95,"speed":5.2,"size":.17,"tint":Color(.70,.92,1.),"alternate":Color(.94,1.,1.),"glow":.4},radius*1.5)
	light(parent,at+Vector3.UP*1.2,Color(.55,.85,1.),3.2,radius*2.2,.35)

## A weapon or arrow landing on a body.
static func hit(parent:Node,at:Vector3,tint:Color,strength:=1.)->void:
	throw(parent,"star",at,.16,{"size":.62*strength,"spin":randf()*3.,"tint":tint},1.5)
	sparks(parent,at,tint,5.2*strength,.34,true,.042*strength)

## Something made, mended or paid in: a small lift of gold motes, never a flash.
static func glint(parent:Node,at:Vector3,tint:Color)->void:
	sparks(parent,at-Vector3.UP*.5,tint,2.6,.7,true,.038,{"pull":-1.5,"spread":.35,"reach":.45})
	throw(parent,"star",at,.28,{"size":.5,"tint":tint},1.)

## A column of light around a dwarf: a new level, a crew-wide rally.
static func pillar(parent:Node,at:Vector3,tint:Color,radius:=.9,height:=3.2)->void:
	throw(parent,"wave",at,.95,{"radius":radius,"height":height,"tint":tint,"strength":1.,"column":1.},4.)
	sparks(parent,at+Vector3.UP*.1,tint,4.2,1.,false,.045,{"pull":-2.5,"spread":.18,"reach":radius*.85})

## Where a blow is about to land. Returns the node so its owner can move or cancel it.
static func warning(parent:Node,at:Vector3,radius:float,seconds:float,tint:=Color(1.,.10,.03))->MeshInstance3D:
	return _posted(parent,throw(parent,"warning",at+Vector3.UP*.14,seconds,{"extent":Vector2(radius,radius),"tint":tint},radius+.5,true),radius)

## Fort 57: warnings that lie over one another shared one red puddle with the dwarf lost in it. Each
## one on top of others fills its floor less, and all of them clear a little round the local dwarf.
## The rims, which say where to stand, stay as bright as they were.
static var posted:Array=[]
static func _posted(parent:Node,node:MeshInstance3D,radius:float)->MeshInstance3D:
	if not node:return node
	var under:=0
	for i in range(posted.size()-1,-1,-1):
		if not is_instance_valid(posted[i]):posted.remove_at(i);continue
		if posted[i].position.distance_to(node.position)<radius+float(posted[i].get_meta("radius")):under+=1
	node.set_meta("radius",radius);posted.append(node)
	node.material_override.set_shader_parameter("floor_cover",1./(1.+.9*under))
	return node

static func clear_feet(at:Vector3)->void:
	for i in range(posted.size()-1,-1,-1):
		if not is_instance_valid(posted[i]):posted.remove_at(i);continue
		posted[i].material_override.set_shader_parameter("feet",at)

static func lane(parent:Node,from:Vector3,to:Vector3,width:float,seconds:float,tint:=Color(1.,.10,.03))->MeshInstance3D:
	var way:=to-from;var flat:=Vector3(way.x,0,way.z)
	if flat.length_squared()<.04:return null
	var node:=throw(parent,"lane",from+Vector3.UP*.16,seconds,{"extent":Vector2(width,flat.length()),"lane":1.,"tint":tint},flat.length()+1.,true)
	if node:
		_posted(parent,node,width)
		node.rotation=Vector3(atan2(way.y,flat.length()),atan2(-flat.x,-flat.z),0)
	return node

static func cone(parent:Node,from:Vector3,to:Vector3,seconds:float)->MeshInstance3D:
	var way:=to-from;var size:=Vector2(way.x,way.z).length()
	var node:=throw(parent,"cone",from+Vector3.UP*.16,seconds,{"extent":Vector2(size,size)},size+1.,true)
	if node:node.rotation.y=atan2(-way.x,-way.z);_posted(parent,node,size*.4)
	return node

static func rim(parent:Node,radius:float,seconds:float)->MeshInstance3D:
	return throw(parent,"rim",Vector3.UP*.1,seconds,{"extent":Vector2(radius,radius)},radius+.5,true)

## A dwarf's hammer on the ground.
static func thump(parent:Node,at:Vector3,tint:Color)->void:
	wave(parent,at+Vector3.UP*.04,2.1,tint,.42,.6)
	dust(parent,at+Vector3.UP*.1,1.5,.5,.65)
	sparks(parent,at+Vector3.UP*.25,tint,4.6,.4)

## The four class abilities, and everything else that speaks through the same channel.
static func cast(w:FortWorld,at:Vector3,tint:Color,message:String)->void:
	if distant(w,at,110.):return
	if message=="GROUND SLAM":
		# The hammer clip starts just short of the ground; the stone answers when it gets there.
		w.create_tween().tween_callback(func():
			slam(w,at,6.,tint,1.15);light(w,at+Vector3.UP,tint,3.2,9.,.3)
			w.sound.play_at("slam",at,-1.,1.1);FortStrike.quake(w,at,.8,14.)).set_delay(SLAM_DELAY)
	elif message.begins_with("RALLY"):
		wave(w,at+Vector3.UP*.04,10.,tint,.95,1.25)
		pillar(w,at,tint,1.1,3.)
		for ally in w.players.values():
			if ally.position.distance_to(at)<10. and ally.position.distance_to(at)>.5 and ally.health>0:pillar(w,ally.position,tint,.75,2.4)
		light(w,at+Vector3.UP*1.5,tint,2.4,11.,.6)
	elif message=="TRAILBLAZE":
		wave(w,at+Vector3.UP*.04,2.6,tint,.45,.8)
		var runner:FortPlayer=null
		for p in w.players.values():
			if p.position.distance_to(at)<1.5:runner=p
		if runner:
			var steps:=w.create_tween()
			for i in 6:
				steps.tween_callback(func():
					if is_instance_valid(runner):
						puffs(w,runner.position+Vector3.UP*.25,.6,.36,.55,Color(.93,1.,.80),tint,Color(tint,.3),true,.2,.15,.6)
						sparks(w,runner.position+Vector3.UP*.7,tint,2.2,.5))
				steps.tween_interval(.07)
	elif message=="FIELD TURRET":
		wave(w,at+Vector3.UP*.04,3.,tint,.55,.9);dust(w,at+Vector3.UP*.2,2.4,.9,.9,false);sparks(w,at+Vector3.UP*1.2,tint,4.5,.7,false)
	elif message.begins_with("SLAM"):warning(w,at,4.8,.9)
	elif message.begins_with("LEVEL"):pillar(w,at-Vector3.UP*1.1,Color(1.,.84,.42),.95,3.6);light(w,at,Color(1.,.80,.42),2.2,7.,.7)
	elif message.begins_with("HEARTH TIER"):
		wave(w,at+Vector3.UP*.05,16.,tint,1.5,2.);pillar(w,at,Color(1.,.80,.42),2.6,7.)
	elif message=="GUARDED":wave(w,at-Vector3.UP*.4,.95,tint,.4,.9)
	else:wave(w,at+Vector3.UP*.04,3.4,tint,.65,.9);sparks(w,at+Vector3.UP*.3,tint,4.5,.6)
const SLAM_DELAY:=.16

## A strip along a path that always turns its face to the camera.
static func ribbon(parent:Node,paths:Array,tint:Color,width:float,seconds:float,flow:=0.)->void:
	if quiet() or live>=LIMIT or paths.is_empty():return
	var origin:Vector3=paths[0][0][0]
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for path in paths:
		var points:Array=path[0];var thick:float=path[1];var last:=points.size()-1
		for i in last:
			var ahead:Vector3=points[i+1]-points[i]
			if ahead.length_squared()<.00001:continue
			for corner in [[i,0.],[i+1,0.],[i+1,1.],[i,0.],[i+1,1.],[i,1.]]:
				st.set_normal(ahead.normalized());st.set_uv(Vector2(float(corner[0])/last,corner[1]));st.set_uv2(Vector2(thick,0));st.add_vertex(points[corner[0]]-origin)
	var node:=MeshInstance3D.new();node.name="Ribbon";node.mesh=st.commit();node.position=origin
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;node.extra_cull_margin=1.
	_age(parent,node,"ribbon",seconds,{"tint":tint,"width":width,"flow":flow})

static func lightning(parent:Node,from:Vector3,to:Vector3,tint:Color)->void:
	if distant(parent,from.lerp(to,.5),120.):return
	var along:=to-from;var steps:=clampi(roundi(along.length()*1.6),5,16)
	var main:Array=[from]
	for i in range(1,steps):
		main.append(from+along*(float(i)/steps)+Vector3(randf_range(-1,1),randf_range(-1,1),randf_range(-1,1))*.30)
	main.append(to)
	var paths:Array=[[main,1.]]
	for i in 2:
		var root:int=randi_range(1,steps-2);var fork:Array=[main[root]];var at:Vector3=main[root]
		var way:=(along.normalized()+Vector3(randf_range(-1,1),randf_range(-.9,.3),randf_range(-1,1))).normalized()
		for k in 3:
			at+=way*.42+Vector3(randf_range(-1,1),randf_range(-1,1),randf_range(-1,1))*.16;fork.append(at)
		paths.append([fork,.55])
	ribbon(parent,paths,tint,.22,.28)
	throw(parent,"star",to,.2,{"size":1.05,"spin":randf()*3.,"tint":tint},2.)
	sparks(parent,to,tint,5.,.35)
	light(parent,to+Vector3.UP*.4,tint,2.6,6.,.2)

## Healing light on its way from a Mender to whoever needs it.
static func stream(parent:Node,from:Vector3,to:Vector3,tint:Color)->void:
	if distant(parent,to):return
	var points:Array=[]
	var lift:=.5+from.distance_to(to)*.12
	for i in 15:
		var t:=i/14.;points.append(from.lerp(to,t)+Vector3.UP*sin(t*PI)*lift)
	ribbon(parent,[[points,1.]],tint,.085,.65,.45)
	sparks(parent,to-Vector3.UP*.7,tint,1.7,.85,true,.04,{"pull":-1.2,"spread":.3,"reach":.4})

## The streak an arrow or bolt leaves behind it.
static func streak(parent:Node,from:Vector3,to:Vector3,tint:Color,width:=.035)->void:
	if from.distance_squared_to(to)<.04 or distant(parent,from.lerp(to,.5),120.):return
	ribbon(parent,[[[from,to],1.]],tint,width,.24,.35)

## One of each, for the loading curtain.
static func rehearse(stage:Node3D)->void:
	if quiet():return
	var at:=Vector3(0,.6,0)
	for kind in ["puff","puff_small","spark","spark_small","star","wave","chunk","spike","warning","lane","cone","rim","arc","helix","slash","pow","crack","shield","bell","gather"]:
		throw(stage,kind,at,.5,{},6.,true)
	ribbon(stage,[[[at,at+Vector3.UP],1.]],Color.WHITE,.05,.5)
	# A weapon's arc, a raider seen through, a word: all of them first appear in the middle of a fight.
	var cut:=MeshInstance3D.new();cut.mesh=mesh("arc")
	var steel:=ShaderMaterial.new();steel.shader=preload("res://assets/shaders/swing_trail.gdshader");cut.material_override=steel;cut.position=at;stage.add_child(cut)
	var shade:=MeshInstance3D.new();shade.mesh=mesh("chunk");shade.position=at;_age(stage,shade,"ghost",.5,{})
	var thin:=MeshInstance3D.new();thin.mesh=mesh("chunk");thin.material_override=FortSight.paint();thin.position=at;stage.add_child(thin)
	# The short lights need every surface around them drawn once with a lamp nearby.
	var lamp:=OmniLight3D.new();lamp.position=Vector3(0,1.2,0);lamp.omni_range=9.;lamp.light_energy=.6;stage.add_child(lamp)
	var frost:=MeshInstance3D.new();frost.mesh=FortArcFX.frost_ball();frost.position=Vector3(-1.5,1.,0);stage.add_child(frost)
