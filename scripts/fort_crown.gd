extends RefCounted
## Modular architecture. The structure stays under the room node, so a restore,
## remodel, collapse or adjacent storey rebuilds the same outline on every peer.
const HALLS:={"Merchant":"bazaar","Research":"archive","Gatherers":"forester"}
const COLORS:={"Research":"#86ceff","Merchant":"#fbc364","Gatherers":"#7fde8e","Sentry":"#f19b56","Stairs":"#e0a1fc","Rampart":"#eb814c","Courtyard":"#86ecd5","Keep":"#ffe093"}
const CORNERS:=[Vector2i(1,1),Vector2i(-1,1),Vector2i(-1,-1),Vector2i(1,-1)]
static var silk:ShaderMaterial
static var floor_parts:Dictionary={}

static func put(parent:Node3D,key:String,pos:Vector3,yaw:=0.,size:=Vector3.ONE)->Node3D:
	var art:=FortArt.asset("kiln_"+key)
	art.name=key.capitalize()
	parent.add_child(art,true)
	art.position=pos
	art.rotation.y=yaw
	art.scale=size
	if key=="pennon":
		if not silk:
			silk=ShaderMaterial.new()
			silk.shader=preload("res://assets/shaders/crown_silk.gdshader")
		for mesh in art.find_children("*","MeshInstance3D",true,false):
			mesh.material_override=silk
			mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return art

static func crown(root:Node3D,at:Vector3,level:int,high:bool)->void:
	var pillar:=Node3D.new()
	pillar.name="CrownTower"
	root.add_child(pillar,true)
	pillar.position=at
	var height:=5.
	put(pillar,"bastion",Vector3.ZERO)
	if level>=3:
		put(pillar,"lanternroom",Vector3.UP*height)
		height+=2.785
	if high and level>=6:
		put(pillar,"lanternroom",Vector3.UP*height,PI*.25,Vector3(1.07,.82,1.07))
		height+=2.28
	if level>=4:
		put(pillar,"turret",Vector3.UP*height,0.,Vector3.ONE*(1.19 if high and level>=7 else 1.))
	else:
		put(pillar,"parapet",Vector3.UP*height)
		if level>=2:put(pillar,"pier",Vector3.UP*height,0.,Vector3(.81,.75,.81))

static func span(root:Node3D,side:int,stage:int,keep:bool)->void:
	var arch:=Node3D.new()
	arch.name="Gallery"
	root.add_child(arch,true)
	arch.rotation.y=PI*.5*side
	arch.position=Vector3.BACK.rotated(Vector3.UP,arch.rotation.y)*9.46
	put(arch,"highbridge",Vector3.ZERO)
	for x in [-6.2,6.2]:
		for z in [-.572,.572]:
			put(arch,"pennon",Vector3(x,4.75,z))
	if keep and stage>=7 or not keep and stage==4:
		put(arch,"belfry",Vector3.UP*7.406,0.,Vector3.ONE*(1.25 if keep else .83))
	if keep and stage==8:
		for x in [-4.03,4.03]:
			put(arch,"belfry",Vector3(x,7.406,0),0.,Vector3.ONE*.69)

static func growth(parent:Node3D,rank:int)->void:
	for corner in CORNERS:
		var corner_pos:=Vector3(corner.x*9.47,0,corner.y*9.47)
		crown(parent,corner_pos,rank,true)
	for side in 4:
		# First an approach over the gate, then a south span and finally a full arcade.
		if rank>=6 or (rank>=5 and side==0) or (rank>=3 and side==2):span(parent,side,rank,true)
	inlay(parent,"Keep",rank)
	if rank>=2:
		for side in [-1.,1.]:
			var post:=put(parent,"pier",Vector3(side*3.7,0,-9.48),0.,Vector3.ONE*.81)
			if rank>=4:
				put(post,"pennon",Vector3(0.,1.33,.46),0,Vector3(.43,.429,.43))

# Each shared corner belongs to one completed room. Tall ornament only appears
# on the top floor and never crosses a neighbour's upper floor.
static func plan(c:FortCastle,r:Dictionary)->int:
	if not r.complete or r.kind=="Keep":return 0
	var mask:=0
	if c.rooms.get(FortCastle.key(r.x,r.z,r.floor+1),{}).get("complete",false):mask|=256
	for i in 4:
		var d:Vector2i=CORNERS[i]
		var owns:=true
		for delta in [Vector2i(d.x,0),Vector2i(0,d.y),d]:
			var neighbor:Dictionary=c.rooms.get(FortCastle.key(r.x+delta.x,r.z+delta.y,r.floor),{})
			if neighbor.get("complete",false) and FortCastleFeatures.healthy(neighbor):
				# Let the tallest intact wing support both galleries at a shared corner.
				var taller:=FortCastleFeatures.level(neighbor)-FortCastleFeatures.level(r)
				var earlier:bool=delta.x<0 or (delta.x==0 and delta.y<0)
				if neighbor.kind=="Keep" or taller>0 or (taller==0 and earlier):owns=false
			if c.rooms.get(FortCastle.key(r.x+delta.x,r.z+delta.y,r.floor+1),{}).get("complete",false):mask|=1<<(9+i)
		if owns:mask|=1<<i
		var v:=Vector3.BACK.rotated(Vector3.UP,i*PI*.5)
		if not c.rooms.get(FortCastle.key(r.x+roundi(v.x),r.z+roundi(v.z),r.floor),{}).get("complete",false):
			mask|=1<<(4+i)
	return mask

static func furnish(root:Node3D,r:Dictionary,mask:int)->void:
	if r.kind=="Keep" or not FortCastleFeatures.healthy(r):return
	var level:=FortCastleFeatures.level(r)
	var top:bool=(mask&256)==0
	var decoration:=Node3D.new()
	decoration.name="Guildwork"
	root.add_child(decoration)
	for i in 4:
		var d:Vector2i=CORNERS[i]
		var at:=Vector3(d.x*9.47,0,d.y*9.47)
		if mask&(1<<i):
			if top and (mask&(1<<(9+i)))==0 and level>=2:
				crown(decoration,at,level,false)
			elif not top:
				put(decoration,"bastion",at)
			else:put(decoration,"pier",at)
		var overhead:=(1<<(9+i)) | (1<<(9+(i+3)%4))
		if top and level>=3 and (mask&overhead)==0 and (mask&(1<<(4+i)))!=0:
			# One public entrance at rank three, all exterior faces at mastery.
			if level==4 or i==0:span(decoration,i,level,false)
	if HALLS.has(r.kind):
		put(decoration,HALLS[r.kind],Vector3(0,0,4))
		if level>=2:
			for x in [-2.,2.]:
				put(decoration,"pennon",Vector3(x,3.61,1.97),0,Vector3(.61,.65,.6))
		if top and level>=3:
			put(decoration,"belfry",Vector3(0,4.82,4),0.,Vector3.ONE*(1.16 if level==4 else .79))
	inlay(decoration,r.kind,level)

static func inlay(parent:Node3D,kind:String,level:int)->void:
	# Flush bronze key pattern and a cut gem for each rank. One surface per room.
	var key:=kind+str(level)
	if not floor_parts.has(key):
		var st:=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var bronze:=Color("#b78248")
		var gold:=Color("#f6c982")
		var gem:=Color(COLORS[kind])
		for side in 4:
			var yaw:=side*PI*.5
			var u:=Vector3.RIGHT.rotated(Vector3.UP,yaw)
			var v:=Vector3.BACK.rotated(Vector3.UP,yaw)
			for sign_x in [-1.,1.]:
				var sx:Vector3=u*sign_x
				var origin:=Vector3(0,.014,0)
				# Leave the stair landing and access routes clear.
				if kind=="Stairs" and (side==1 or side==3):continue
				for j in 2:
					var z:=8.67+.21*j
					var path:=[Vector2(1.85,z),Vector2(z-2.35,z),Vector2(z-.07,z-2.28)]
					for k in 2:
						var a:Vector2=path[k]
						var b:Vector2=path[k+1]
						line(st,origin+sx*a.x+v*a.y,origin+sx*b.x+v*b.y,.043+.042*j,bronze if j==0 else gold)
				for n in level:
					var p:Vector3=origin+sx*(2.4+n*.515)+v*8.19
					line(st,p-sx*.158,p+sx*.158,.302,gem,true)
				for p in [Vector2(6.73,8.03),Vector2(7.31,7.48)]:
					var center:Vector3=origin+sx*p.x+v*p.y
					line(st,center-sx*.283,center+sx*.283,.544,bronze,true)
					line(st,center-sx*.158+Vector3.UP*.003,center+sx*.158+Vector3.UP*.003,.3,gem,true)
		var material:=StandardMaterial3D.new()
		material.vertex_color_use_as_albedo=true
		material.cull_mode=BaseMaterial3D.CULL_DISABLED
		material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		st.set_material(material)
		floor_parts[key]=st.commit()
	var band:=MeshInstance3D.new()
	band.name="GuildInlay"
	band.mesh=floor_parts[key]
	band.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(band)

static func line(st:SurfaceTool,a:Vector3,b:Vector3,width:float,dye:Color,diamond:=false)->void:
	var v:=Vector3.UP.cross((b-a).normalized())*width*.5
	var m:=(b+a)*.5
	for p in ([a,m+v,b,b,m-v,a] if diamond else [a-v,a+v,b-v,b-v,a+v,b+v]):
		st.set_color(dye)
		st.add_vertex(p)


static func stage(c:FortCastle,r:Dictionary)->int:
	if r.task=="":return -1
	if c.needs_supplies(r):return 0
	return 1+mini(3,int(4.*float(r.work)/maxf(1.,r.total)))

static func job(root:Node3D,c:FortCastle,r:Dictionary)->void:
	var step:=stage(c,r)
	var frame:=Node3D.new()
	frame.name="Scaffolding"
	root.add_child(frame)
	for side in 4:
		var edge:=Node3D.new()
		edge.rotation.y=side*PI*.5
		frame.add_child(edge)
		for sign_x in [-1.,1.]:
			var x:float=sign_x*5.79
			if step>=1:put(edge,"course",Vector3(x,0,9.2))
			if step>=2:put(edge,"hoarding",Vector3(x,0,8.44))
			if step>=3:put(edge,"course",Vector3(x,2.03,8.44),0,Vector3(.89,.49,.76))
		if step==4:
			put(edge,"pennon",Vector3(6.13,3.08,8.14),0,Vector3(.77,.71,.72))
		var y:=.68+.57*step
		if not r.complete or step>0:
			for x in [-9.35,9.35]:
				FortArt.beam(edge,Vector3(x,0,9.35),Vector3(x,y+.27,9.35),.139,FortArt.WOOD)
			for x in [-1.,1.]:
				FortArt.beam(edge,Vector3(9.35*x,y,9.35),Vector3(2.57*x,y,9.35),.059,FortArt.TRIM)

static func reveal(node:Node3D,delay:=0.)->void:
	if DisplayServer.get_name()=="headless" or not node.is_inside_tree():return
	# Reveal only the non-solid trim. The playable floor and collision never move.
	var grown:=node.scale
	node.scale.y=.035*grown.y
	var tween:=node.create_tween()
	tween.tween_property(node,"scale",grown,.73).set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

static func salute(w:FortWorld,point:Vector3,large:bool)->void:
	if DisplayServer.get_name()=="headless":return
	var p:=w.local_player()
	if not p or p.position.distance_squared_to(point)>4900.:return
	var marker:=MeshInstance3D.new()
	var disc:=PlaneMesh.new()
	disc.size=Vector2.ONE*(28. if large else 19.)
	marker.mesh=disc
	marker.name="Crowning"
	marker.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material:=ShaderMaterial.new()
	material.shader=preload("res://assets/shaders/crown_sigil.gdshader")
	marker.material_override=material
	w.add_child(marker)
	marker.position=point+Vector3.UP*.085
	var anim:=marker.create_tween()
	anim.tween_method(func(t:float):material.set_shader_parameter("age",t),.0,1.,1.48)
	anim.tween_callback(marker.queue_free)
	for i in 4:
		var sparks:=FortParticles.emitter("Gilding",19,1.43,FortParticles.quad(Vector2(.128,.21)))
		sparks.one_shot=true
		sparks.explosiveness=.84
		sparks.direction=Vector3.UP
		sparks.spread=37
		sparks.initial_velocity_min=2.
		sparks.initial_velocity_max=6.4
		sparks.gravity=Vector3(0,-2.1,0)
		sparks.color_ramp=FortParticles.ramp([Color("#f4b84d"),Color("#fff3ac"),Color("#48f5ee"),Color(0,1,1,0)])
		sparks.scale_amount_curve=FortParticles.curve([.31,1.,.86,.0])
		w.add_child(sparks)
		sparks.position=point+Vector3(CORNERS[i].x*3.7,.24,CORNERS[i].y*3.7)
		sparks.finished.connect(sparks.queue_free,CONNECT_ONE_SHOT)
		sparks.emitting=true
