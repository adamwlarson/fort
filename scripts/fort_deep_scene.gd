extends Node
## Set dressing lives on participating machines only. The train's moving
## reference frame keeps the authoritative dwarf coordinates close to home.
const D:=preload("res://scripts/fort_deep_book.gd")
const B:=preload("res://scripts/fort_vault_book.gd")
const PAVING:=preload("res://assets/shaders/deep_paving.gdshader")
var h
var v:FortVaults
var s:Dictionary:
	get:return v.s
var lift:Node3D
var set_root:Node3D
var interactive:Node3D
var stage:=-1
var state:=""
var tint:Color
var flags:=[]
var seats:={}
var surfaces:Dictionary={}
var warmup:Array[String]=[]
var loading:=""
var warm_at:=0.
var transition:=0.
var craters:=[]
var scenery:Node3D
var signal_at:=-1
var last_rail:=-1
var stone:StandardMaterial3D
var warning:=PlaneMesh.new()
var train_light:OmniLight3D
var cart_time:=-1.
var dressing:={}
var g:=RandomNumberGenerator.new()

func setup(parent:Node3D,game:FortVaults)->void:
	h=parent;v=game
	warning.size=Vector2(106,66)
	stone=StandardMaterial3D.new();stone.albedo_color=Color("364359");stone.roughness=.89

func art(name_:String)->Node3D:
	var a:=FortArt.asset("kiln_deep_"+name_)
	return a if a else Node3D.new()

func door()->void:
	if not v.deep.shaft.is_finite():return
	if not lift:
		lift=art("lift");h.add_child(lift)
		for d in [-1,1]:FortArt.box_collider(lift,Vector3(1.,4.,1.7),Vector3(d*2.18,1.77,.35))
		FortArt.box_collider(lift,Vector3(3.35,3.8,.55),Vector3(0,1.71,-.55))
		h.lamp(lift,Vector3(0,2.18,1.3),Color("ffb447"),5.6,2.15)
		h.motes(lift,Color("77ffd2"),Vector3(0,.25,1.),Vector3(1.53,.3,.79),55)
		var label:=tag(lift,"◆   THE UNDERKINGDOM   ◆",Color("ffe8a7"),6.15)
		label.visibility_range_end=25.
	lift.position=v.deep.shaft
	lift.rotation.y=atan2(-lift.position.x,-lift.position.z)

func tag(node:Node3D,title:String,c:Color,y:float)->Label3D:
	var label:=Visuals.label_3d(title,c,y)
	label.pixel_size=.0107;label.visibility_range_end=43.
	node.add_child(label);return label

func drop()->void:
	if lift:lift.show()
	stage=-1;state="";warmup.clear();transition=0.
	surfaces.clear();craters.clear();seats.clear();flags.clear()
	set_root=null;interactive=null;scenery=null;train_light=null
	dressing.clear()

func paint(mat:ShaderMaterial)->void:
	mat.set_shader_parameter("light",tint)
	mat.set_shader_parameter("accent",Color(D.GLOW[s.zone]))
	mat.set_shader_parameter("dark",Color(D.MIST[s.zone]).darkened(.43))

func place(parent:Node3D,key:String,q:Vector3,size:=1.,angle:=0.)->Node3D:
	var node:=art(key)
	node.position=q;node.scale=Vector3.ONE*size;node.rotation.y=angle
	parent.add_child(node);return node

func local(q:Vector2,y:=0.)->Vector3:return Vector3(q.x,y,q.y)

# Batch repeated skyline elements, chains and sleepers, keeping draw cost
# independent of the number of spans in the rail viaduct.
func stamp(key:String,xform:Transform3D)->void:
	if not dressing.has(key):dressing[key]=[]
	dressing[key].append(xform)

func box(key:String,q:Vector3,size:Vector3,basis:=Basis.IDENTITY)->void:
	stamp(key,Transform3D(basis*Basis.from_scale(size),q))

func batch(parent:Node3D)->void:
	for key:String in dressing:
		var transforms:Array=dressing[key]
		var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D
		var material:Material
		if key=="teeth" or key.begins_with("skirt") or key.begins_with("spire") or key.begins_with("garden"):
			var sample:=art(key)
			var meshes:=sample.find_children("*","MeshInstance3D",true,false)
			if meshes.is_empty():sample.free();continue
			var model:MeshInstance3D=meshes[0]
			mm.mesh=model.mesh;material=model.material_override
			sample.free()
		else:
			mm.mesh=BoxMesh.new()
			var m:=StandardMaterial3D.new()
			m.albedo_color=Color({"rock":"212437","rail":"875334","tie":"644337","guide":"ffcf65"}[key])
			if key=="guide":m.emission_enabled=true;m.emission=tint;m.emission_energy_multiplier=1.36
			material=m
		mm.instance_count=transforms.size()
		for n in transforms.size():mm.set_instance_transform(n,transforms[n])
		var inst:=MultiMeshInstance3D.new();inst.multimesh=mm
		inst.material_override=material;inst.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(inst)
	dressing.clear()

# Load one packed mesh at a time outside the room switch. Reuse FortArt's
# regular cache so that only participants pay for underground scenery.
func prepare()->void:
	warmup.clear()
	for key in ["skirt%d"%s.zone,"garden%d"%s.zone,"keeper","hoard"]:
		warmup.append("deep_"+key)
	warmup.append_array(["oath_rune","oath_ward"])
	if s.zone%2==1:warmup.append("deep_ivara" if s.zone==1 else "deep_orrox")
	if s.zone<3:warmup.append("deep_spire%d"%(s.zone+1))
	warm_at=v.elapsed+.4
	set_process(true)

func _process(_dt:float)->void:
	if loading!="":
		var status:=ResourceLoader.load_threaded_get_status(loading)
		if status==ResourceLoader.THREAD_LOAD_IN_PROGRESS:return
		if status==ResourceLoader.THREAD_LOAD_LOADED:
			FortArt.scene_cache[loading]=ResourceLoader.load_threaded_get(loading)
		loading=""
	if warmup.is_empty():set_process(false);return
	if v.elapsed<warm_at:return
	warm_at=v.elapsed+.34
	var path:="res://assets/models/fort/kiln_%s.glb"%warmup.pop_front()
	if not FortArt.scene_cache.has(path) and ResourceLoader.exists(path):
		if ResourceLoader.load_threaded_request(path,"PackedScene")==OK:loading=path

func change(p:FortPlayer)->void:
	# Triggering a side vault updates the vote revision in the same room.
	# Preserve the explorer's camera and the bridges already underfoot.
	if s.hidden and set_root:stage=s.stage
	if stage!=s.stage:
		if set_root:set_root.hide();set_root.queue_free()
		if h.giant:h.giant.hide();h.giant.queue_free()
		h.giant=null
		stage=s.stage;state="";transition=0. if v.w.reduced_flash else .36;last_rail=-1;signal_at=-1;cart_time=-1.
		h.last_burst=-1.;h.reaction=0.;h.last_fx=-1;h.chime=false
		h.mark([],s.gate,false)
		if lift:lift.hide()
		tint=Color(D.TINT[s.zone])
		p.look_yaw=0.;p.look_pitch=-.154 if s.room=="raid" else (-.21 if s.phase=="rail" else -.321)
		p.set_travel_mode(0)
		h.stage_start=v.elapsed
		g.seed=s.seed;seats.clear();flags.clear();craters.clear();surfaces.clear()
		set_root=Node3D.new();h.hall.add_child(set_root);interactive=null
		var env:=p.camera.environment
		env.background_color=Color(D.MIST[s.zone]).darkened(.63)
		env.fog_density=.016 if s.zone!=3 else .018
		env.fog_light_color=Color(D.MIST[s.zone]).darkened(.14)
		env.ambient_light_color=Color("e2d6f8");env.ambient_light_energy=.56
		paint(h.floor_paint);paint(h.lake.material_override);paint(h.sky.material_override)
		h.floor_paint.set_shader_parameter("broken",0)
		h.arena.visible=s.room=="raid"
		h.lake.position.y=-11.
		scenery=Node3D.new();set_root.add_child(scenery)
		if s.room=="rail":track();prepare()
		else:
			skyline()
			if s.room=="raid":
				h.giant=h.boss(4 if s.zone==3 else 3);h.hall.add_child(h.giant)
				for part in h.giant.get_meta("bones").values():part.material_override=h.skin
				h.floor_paint.set_shader_parameter("court",s.zone)
				h.floor_paint.set_shader_parameter("room",2)
				h.lamp(set_root,Vector3(0,6,2),tint,19.,2.1)
			else:
				for tile:Rect2 in s.map.islands:platform(tile,false)
				for road:Rect2 in s.map.roads:platform(road,true)
				h.lamp(set_root,Vector3(0,3,21),tint,12.,1.53)
			h.motes(set_root,tint,Vector3.UP*1.71,Vector3(34.,2.6,31.),480)
		batch(scenery)
	if s.room=="rail":
		train()
		return
	if s.room=="raid" and craters.size()!=s.broken.size():collapse()
	var id:String=str(s.phase)+str(s.open)+str(s.step)+str(s.doors.size())+str(s.hidden)+str(s.reveal)
	if state==id:return
	state=id
	if interactive:interactive.hide();interactive.queue_free()
	interactive=Node3D.new();set_root.add_child(interactive)
	if s.room in ["bells","treasure"]:
		for j in s.doors.size():
			var q:=local(s.doors[j])
			if s.room=="treasure":
				var chest:=place(interactive,"hoard",q)
				tag(chest,"◆  GOLD  ◆",Color("ffda70"),2.41)
			else:
				var seal:Node3D=h.art("rune");seal.position=q;interactive.add_child(seal)
				var glow:=Color(D.GEM[j])
				var hit:bool=not D.riddle(s) and j==s.sequence[s.step]
				tag(seal,("◆   " if hit else "")+D.SEALS[j].to_upper(),glow,2.64)
				h.lamp(seal,Vector3.UP*1.4,glow,6.4,3. if hit else .83)
				if hit:h.motes(seal,glow,Vector3.UP*.2,Vector3(1.1,.2,1.1),66)
	if s.room!="raid" and (s.phase=="route" or s.hidden):
		if not s.open and not (s.secrets&(1<<s.zone)):
			var seal:Node3D=h.art("rune");interactive.add_child(seal);seal.position=local(s.map.lever)
			h.motes(seal,Color("ffcc45"),Vector3.UP,Vector3(.36,.31,.36),40)
			tag(seal,"A loose stone",Color("ffdc86"),2.).visibility_range_end=12.
		elif s.open:
			platform(s.map.link,true,interactive);platform(D.rect(s.map.end,Vector2.ONE*D.SIDE),false,interactive)
			var chest:=place(interactive,"hoard",local(s.map.end),1.35)
			var lid:=chest.find_child("Lid",true,false) as Node3D
			if s.hidden and s.cleared and lid:lid.rotation.x=-1.54
			tag(chest,"VAULT   /   "+("RECOVERED" if s.hidden and s.cleared else "CHALLENGE"),tint,3.72)
			h.lamp(chest,Vector3.UP,Color("ffc84c"),9.,2.2)
			batch(interactive)

func skyline()->void:
	var raid:bool=s.room=="raid"
	for j in 52:
		var a:=TAU*j/52
		var radius:float=(34. if raid else 56.)+g.randf_range(4.,15.)
		var q:=local(B.ring(a,radius),-7.)
		var width:=g.randf_range(5.,14.)
		box("rock",q-Vector3.UP*11.,Vector3(width,g.randf_range(19.,49.),width),Basis(Vector3.UP,a))
		var high:=g.randf_range(13.,29.)
		var rock:=Basis(Vector3.UP,a).scaled(Vector3(g.randf_range(.94,1.57),g.randf_range(.61,1.64),1.1))
		stamp("teeth",Transform3D(rock,q-Vector3.UP*4.))
		stamp("teeth",Transform3D(rock.rotated(Vector3.FORWARD,PI),Vector3(q.x,high+21.,q.z)))
		if j%3==0:
			var scale:=g.randf_range(.68,1.39)
			stamp("spire%d"%s.zone,Transform3D(Basis(Vector3.UP,a+PI).scaled(Vector3.ONE*scale),q*.935))
		if j%6==1:
			var pt:=local(B.ring(a,23. if raid else 38.),-6.)
			if not raid and absf(pt.x)>28.:continue
			stamp("spire%d"%s.zone,Transform3D(Basis(Vector3.UP,a+PI).scaled(Vector3.ONE*g.randf_range(.52,.8)),pt))

func platform(tile:Rect2,bridge:bool,parent:Node3D=null)->void:
	var base:=parent if parent else set_root
	var q:=local(tile.get_center())
	var plane:=PlaneMesh.new();plane.size=tile.size
	if not surfaces.has(tile.size):
		var mat:=ShaderMaterial.new();mat.shader=PAVING
		mat.set_shader_parameter("tint",tint);mat.set_shader_parameter("size",tile.size)
		mat.set_shader_parameter("realm",s.zone);mat.set_shader_parameter("shade",Color(D.MIST[s.zone]));mat.set_shader_parameter("bridge",bridge)
		surfaces[tile.size]=mat
	h.surface(base,plane,q+(Vector3.UP*.009 if bridge else Vector3.ZERO),surfaces[tile.size])
	var size:=Vector3(tile.size.x,0,tile.size.y)
	var height:=.57 if bridge else 13.
	box("tie" if bridge else "rock",q-Vector3.UP*(.06+height*.5),size+Vector3.UP*height)
	if bridge:
		for d in [-1,1]:
			var normal:Vector3=Vector3.RIGHT if tile.size.x<tile.size.y else Vector3.BACK
			var length:=size-normal*D.BRIDGE*2.
			box("rail",q+normal*D.BRIDGE*d+Vector3.UP*.14,length+normal*.17+Vector3.UP*.23)
			box("guide",q+normal*D.BRIDGE*d+Vector3.UP*.29,length+normal*.079+Vector3.UP*.07)
		return
	for k in 4:
		var a:=PI*.5*k
		stamp("skirt%d"%s.zone,Transform3D(Basis(Vector3.UP,a),q+local(B.ring(a,D.SIDE-.29))))
	for x in [-1,1]:
		for z in [-1,1]:
			var corner:=q+Vector3(x,0,z)*D.SIDE
			box("rock",corner-Vector3.UP*2.28,Vector3(1.18,4.63,1.18))
			box("guide",corner-Vector3.UP*.48,Vector3(1.25,.17,1.25))
			var scale:=g.randf_range(.56,1.06)
			stamp("garden%d"%s.zone,Transform3D(Basis(Vector3.UP,g.randf_range(0.,TAU)).scaled(Vector3.ONE*scale),corner))

func collapse()->void:
	var bits:=0
	for j:int in s.broken:
		bits|=1<<j
		if j in craters:continue
		craters.append(j)
		var q:=local(D.split(j))
		for i in 12:
			var a:=TAU*i/12.
			var rock:=BoxMesh.new();rock.size=Vector3(1.24,.86,1.23)
			var piece:MeshInstance3D=h.surface(set_root,rock,q+local(B.ring(a,1.68),-.11),stone)
			piece.rotation.y=a
			var fall:=piece.create_tween()
			fall.tween_property(piece,"position:y",-11.,.97+g.randf()*.51).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			fall.parallel().tween_property(piece,"rotation:x",2.+g.randf(),1.43)
			fall.tween_callback(piece.queue_free)
		h.motes(set_root,tint,q-Vector3.UP*2.,Vector3(1.66,.32,1.66),50)
	h.floor_paint.set_shader_parameter("broken",bits)

func track()->void:
	for n in range(-33,220):
		var f:=D.frame(n)
		for side in [-1,1]:
			box("rail",f*Vector3(.755*side,-.081,0),Vector3(.152,.161,1.36),f.basis)
			if n%5==0:box("guide",f*Vector3(1.25*side,.03,0),Vector3(.27,.13,.231),f.basis)
			if n%10==0:
				box("rock",f*Vector3(1.21*side,-10.,0),Vector3(.87,19.58,.87))
		box("tie",f*Vector3(0,-.296,0),Vector3(2.78,.264,.591),f.basis)
		if n%8==0:
			var d:=1 if n%16==0 else -1
			var q:=f.origin+Vector3(d*g.randf_range(15.,31.),-11.,0)
			box("rock",q-Vector3.UP*9.,Vector3(13.,19.,12.))
			stamp("spire%d"%s.zone,Transform3D(Basis(Vector3.UP,-d*1.21).scaled(Vector3.ONE*g.randf_range(.84,1.66)),q))
			for side in [-1,1]:
				var wall:=f.origin+Vector3(side*38.,-14.,0)
				var rot:=Basis(Vector3.UP,g.randf_range(0.,TAU)).scaled(Vector3(1.57,g.randf_range(1.13,2.1),1.3))
				stamp("teeth",Transform3D(rot,wall))
				stamp("teeth",Transform3D(rot.rotated(Vector3.FORWARD,PI),wall+Vector3.UP*61.))
	for i in 5:
		var point:=D.frame((3.+i*2.5)*10.)
		var gem:=h.art("ward") as Node3D;scenery.add_child(gem)
		gem.position=point*Vector3(2.28 if s.rail_marks[i] else -2.28,.44,0)
		gem.scale=Vector3.ONE*.72;flags.append(gem)
		h.motes(gem,Color("ffe082"),Vector3.UP,Vector3(.5,.3,.5),33)
	train_light=h.lamp(set_root,Vector3.UP*2.,Color("ffc773"),10.,2.43)
	h.motes(set_root,tint,Vector3.ZERO,Vector3(11.,6.,15.),200)

func train()->void:
	for id in seats.keys():
		if id not in s.crew:seats[id].queue_free();seats.erase(id)
	for id in s.crew:
		if not seats.has(id):seats[id]=place(set_root,"cart",Vector3.ZERO)
	if s.grab.size()>last_rail and last_rail>=0:v.w.sound.play("chest",-9.)
	last_rail=s.grab.size()
	for i in flags.size():flags[i].visible=not s.grab.has(i)

func animate(dt:float,p:FortPlayer)->void:
	transition=maxf(0.,transition-dt)
	for mat in surfaces.values():mat.set_shader_parameter("hero",B.flat(p.position))
	if s.phase!="rail":return
	if not v.w.reduced_flash and s.next-v.elapsed<.54:transition=maxf(transition,.36*clampf(1.-(s.next-v.elapsed)/.54,0.,1.))
	var elapsed:=clampf(v.elapsed-s.began,0.,D.RIDE)
	if cart_time<0. or absf(cart_time-elapsed)>.21:cart_time=elapsed
	else:cart_time=lerpf(cart_time+dt,elapsed,.09)
	var u:=cart_time*10.
	var n:int=s.crew.find(p.peer_id)
	var anchor:=D.seat(n)-Vector3.UP*.53
	var tr:=D.frame(u).affine_inverse()
	tr.origin+=anchor;scenery.transform=tr
	train_light.position=anchor+Vector3.UP*2.
	for j in s.crew.size():
		var id:int=s.crew[j]
		if not v.w.players.has(id) or not seats.has(id):continue
		var rider:FortPlayer=v.w.players[id]
		var frame:=tr*D.frame(u+(n-j)*2.43)
		frame.origin.y+=.016*sin(cart_time*19.+j)
		seats[id].transform=frame
		rider.position=B.ORIGIN+frame*Vector3.UP*.53;rider.target_position=rider.position
		rider.visual_root.rotation.y=frame.basis.get_euler().y+PI
	if floori(u/5.)!=signal_at:
		signal_at=floori(u/5.)
		v.w.sound.play("deep_wheel",-17.)
