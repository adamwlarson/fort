extends RefCounted
## Shared mesh library for the herb beds and riverbank. Growth and the float
## are animated locally. The host sends just the planting and bite times.
const Joinery:=preload("res://scripts/fort_home_art.gd")
const GOLD:=Color("#efb148")
const LEAF:=Color("#81b62e")
const SAGE:=Color("#268656")
const TACKLE:=Color("#683321")
const CREAM:=Color("#fff2c5")
const SCALES:=[Color("#8bba66"),Color("#db7e43"),Color("#60e7de"),Color("#dcb7ff")]
const FIZZ:=[Color("#ffd457"),Color("#ff78a5"),Color("#a0ed8e")]
const TIP:=Vector3(0,.96,2.58)
static var cache:Dictionary={}
static var paint:ShaderMaterial
var w:FortWorld
var dirty:=true
var update_at:=0.0
var update_left:=0.0
var dressing:Dictionary={}
var lines:Dictionary={}

# Both hands follow the same grip as the visible rod. The dwarf turns to
# face the float even when the nearest patch of water is behind the camera.
class Angler:
	extends "res://scripts/fort_revelry_pose.gd"
	var grip:=Vector3.ZERO
	var crank:=Vector3.ZERO
	var bend:=0.0

	func hold(p:FortPlayer,yaw:float,nod:float,t:float)->Vector3:
		p.dwarf_visual.rotation.y=angle_difference(p.visual_root.rotation.y,yaw)
		p.equipment.hand.hide()
		bend=nod
		grip=Vector3(.115,.71+.013*sin(t*2.1)-nod*.25,.316)
		crank=grip+Basis(Vector3.RIGHT,nod)*Vector3(-.195,.062,.192)
		return skeleton.global_transform*grip

	func _process_modification()->void:
		_lean("spine",.06+bend*.39)
		_lean("head",.12+bend*.66)
		_reach(".R",grip)
		_reach(".L",crank)

func _init(world:FortWorld)->void:w=world

func toast(fid:int)->void:
	var bar:Dictionary=w.home.items.get(fid,{})
	if bar.get("kind")=="Bar" and is_instance_valid(bar.node):
		var design:=bar.node.get_node_or_null("Design") as Joinery.Taproom
		if design:design.toast()

static func _leaf(a:Joinery.Atelier,base:Vector3,angle:float,tip:float,length:float,tint:Color)->void:
	var axis:=Vector3(cos(angle),0,sin(angle))
	var end:=base+axis*length+Vector3.UP*tip
	var middle:=base.lerp(end,.55)+Vector3.UP*(length*.33)
	var side:=axis.cross(Vector3.UP)*length*.37
	var ridge:=middle+Vector3.UP*length*.19
	a.face(base,middle-side,end,ridge,tint)
	a.face(ridge,end,middle+side,base,tint.lightened(.13))

static func _crop(a:Joinery.Atelier,kind:int,stage:int)->void:
	var ripe:=stage==2
	var row_width:int=[4,7,3][kind]
	for row in 2:
		for column in row_width:
			var angle:=column*1.73+row*1.24
			var at:=Vector3((column+.5)*1.98/row_width-.99,.0,(row-.5)*.5+.05*sin(angle))
			if stage==0:
				for i in 3:_leaf(a,at,angle+i*2.1,.12+.04*i,.11,LEAF if i==1 else SAGE)
				continue
			match kind:
				0:
					if ripe:
						a.turn(at,[Vector3(-.01,.116,.116),Vector3(.07,.134,.134),Vector3(.121,.073,.073)],Color("#ff7729"),0.,7)
						at.y+=.108
					for i in 6:
						_leaf(a,at,angle+i*1.92,.18+i*.039,.215-i*.017,LEAF if i%2 else SAGE)
				1:
					var top:=at+Vector3(.09*cos(angle),.41+.14*sin(angle*2.)+(.21 if ripe else 0.),.06*sin(angle))
					var straw:=Color("#d59329") if ripe else SAGE
					a.rod(at,top,.021,.013,straw,0.,4)
					for i in 3:_leaf(a,at.lerp(top,.17*i),angle+i*2.,.19,.17,straw.lightened(.17))
					if ripe:
						for i in 4:
							var seed:=top+Vector3(.035*(1 if i%2 else -1),i*.059,0)
							a.orb(seed,Vector3(.053,.069,.055),GOLD.lightened(i*.08),0.,4)
						a.rod(top,top+Vector3(.04,.36,.0),.019,.003,CREAM,0.,4)
				2:
					for i in 4:
						var t:=angle+i*1.57
						var stem:=at+Vector3(cos(t)*.13,.23+.05*i,.12*sin(t))
						a.rod(at,stem,.019,.012,TACKLE,0.,4)
						for j in 4:_leaf(a,stem,t+1.57*j,.07+.035*j,.18,SAGE if j%2 else LEAF.darkened(.2))
						if ripe:
							for j in 3:
								var fruit:=stem+Vector3(.102*cos(t+j*.83),.09+.035*j,.106*sin(t+j*.83))
								a.orb(fruit,Vector3.ONE*.064,Color("#cf215b") if j%2 else Color("#f24449"),0.,5)

static func _rod(a:Joinery.Atelier)->void:
	var knots:=[Vector3(0,-.14,-.27),Vector3(0,.22,.37),Vector3(0,.76,1.32),Vector3(0,.98,2.12),TIP]
	for i in 4:
		var left:Vector3=knots[i]
		var right:Vector3=knots[i+1]
		a.rod(left,right,.041-.007*i,.036-.007*i,TACKLE if i==0 else Color("#be7340"))
		a.rod(right.lerp(left,.089),right,.052-.006*i,.044-.006*i,GOLD,.5)
	a.rod(Vector3(-.078,.063,.25),Vector3(.078,.063,.25),.11,.11,GOLD,.5)
	a.rod(Vector3(-.056,.063,.25),Vector3(.056,.063,.25),.114,.114,SAGE)
	a.rod(Vector3(-.073,.063,.25),Vector3(-.127,.063,.192),.021,.021,GOLD,.5)
	a.rod(Vector3(-.127,.063,.192),Vector3(-.282,.063,.192),.039,.034,TACKLE)
	a.rod(Vector3(-.267,.063,.192),Vector3(-.293,.063,.192),.042,.042,GOLD,.5)

static func _float(a:Joinery.Atelier)->void:
	a.rod(Vector3.DOWN*.13,Vector3.UP*.42,.033,.027,TACKLE)
	a.orb(Vector3.UP*.086,Vector3(.14,.16,.14),Color("#ff4826"),.92)
	a.rod(Vector3.UP*.049,Vector3.UP*.104,.141,.142,CREAM)
	a.orb(Vector3.UP*.412,Vector3.ONE*.046,GOLD,1.)

static func _fish(a:Joinery.Atelier,kind:int)->void:
	var tint:Color=SCALES[kind]
	a.orb(Vector3.ZERO,Vector3(.145,.21,.48),tint,.48)
	a.orb(Vector3(0,-.074,.016),Vector3(.126,.148,.407),CREAM)
	a.orb(Vector3(0,.02,.331),Vector3(.13,.145,.159),tint.lightened(.14))
	for side in [-1,1]:
		a.orb(Vector3(.114*side,.074,.358),Vector3.ONE*.042,Color("#221227"))
		a.orb(Vector3(.14*side,.08,.376),Vector3.ONE*.016,CREAM,1.)
		a.orb(Vector3(.137*side,-.066,-.077),Vector3(.04,.055,.147),GOLD,.5,6,Basis(Vector3.UP,-side*.41))
		var root:=Vector3(.01*side,0,-.32)
		a.face(root,Vector3(0,.21*side,-.682),Vector3(0,0,-.587),Vector3(0,0,-.587),GOLD)
		for i in 4:a.orb(Vector3(.126*side,.065,.15-i*.09),Vector3(.019,.039,.024),CREAM,.5,5)

static func _mesh(key:String,kind:=0,stage:=0)->MeshInstance3D:
	var code:=key+str(kind)+str(stage)
	if not cache.has(code):
		if not paint:
			paint=ShaderMaterial.new()
			paint.shader=preload("res://assets/shaders/kiln.gdshader")
			paint.set_shader_parameter("building",1.0)
		var a:=Joinery.Atelier.new(0)
		match key:
			"crop":_crop(a,kind,stage)
			"rod":_rod(a)
			"float":_float(a)
			"fish":_fish(a,kind)
			"head":
				for i in 12:
					var at:=Vector3(.106*sin(i*3.48),.035*i,.082*cos(i*1.7))
					a.orb(at,Vector3.ONE*(.037-.0019*i),FIZZ[kind],1.,5)
			"mug":a.mug(Vector3.ZERO,1.25)
		cache[code]=a.bake(paint)
	var model:=MeshInstance3D.new()
	model.mesh=cache[code]
	model.visibility_range_end=47.
	return model

func _clear(fid:int)->void:
	var visible:Variant=dressing.get(fid)
	if visible and is_instance_valid(visible.node):visible.node.queue_free()
	dressing.erase(fid)

func _root(fid:int,stamp:int)->Node3D:
	if not w.home.items.has(fid):return null
	var old:Dictionary=dressing.get(fid,{})
	if not old.is_empty():
		if old.stamp==stamp and is_instance_valid(old.node):return null
		_clear(fid)
	var root:=Node3D.new()
	root.name="Harvest"
	w.home.items[fid].node.add_child(root)
	dressing[fid]={"node":root,"stamp":stamp}
	return root

func _pen(root:Node3D,kind:int,count:int,young:bool)->void:
	for i in count:
		var model:=FortArt.asset(FortPets.SPECS[kind].asset)
		if not model:continue
		root.add_child(model)
		model.position=Vector3([-.64,.64,0.0][i],0.0,.91 if i==2 else .16)
		model.rotation.y=[.46,-.37,.03][i]
		model.scale=Vector3.ONE*(.52 if i==2 and young else .8)
		var idle:=FortPlayer.find_animation(model)
		if idle and idle.has_animation("Idle"):
			idle.get_animation("Idle").loop_mode=Animation.LOOP_LINEAR
			idle.play("Idle")
			idle.seek(i*.24,true)

func _ferment(root:Node3D,bar:bool,kind:int,ready:bool)->void:
	# Draughts sit on the counter. On a free-standing keg, the fizz rises
	# from its bung and the ready prompt stays clear of the handle.
	root.position=Vector3(-.5,1.182,.75) if bar else Vector3(0,1.62,-.095)
	if ready:
		if bar:root.add_child(_mesh("mug"))
		var notice:=Visuals.label_3d("Ready to pour",FIZZ[kind],.66 if bar else .34)
		notice.visibility_range_end=10.
		notice.font_size=19
		root.add_child(notice)
	else:
		var foam:=_mesh("head",kind)
		foam.visibility_range_end=17.
		foam.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(foam)
		var bubbles:=foam.create_tween().set_loops()
		bubbles.tween_property(foam,"rotation:y",TAU,2.).from(0.)

func _sync(life,t:float)->void:
	var occupied:Dictionary={}
	for fid in life.crops:
		var row:Dictionary=life.crops[fid]
		var left:=float(row.done)-t
		var stage:=2 if left<=0.0 else (1 if left<life.CROPS[row.kind].time*.57 else 0)
		var root:=_root(fid,row.kind*10+stage)
		occupied[fid]=true
		if root:
			root.position.y=.409
			root.add_child(_mesh("crop",row.kind,stage))
	var eye:=w.get_viewport().get_camera_3d()
	var viewer:=eye.global_position if eye else Vector3.ZERO
	if not eye and w.local_player():viewer=w.local_player().position
	for fid in life.brews:
		var brew:Dictionary=life.brews[fid]
		var ready:bool=t>=brew.done
		var root:=_root(fid,200+brew.kind*2+int(ready))
		occupied[fid]=true
		if root:_ferment(root,w.home.items[fid].kind=="Bar",brew.kind-life.FIRST_BREW,ready)
	for kind in life.families:
		var family:Dictionary=life.families[kind]
		var fid:int=family.fid
		if not fid or not family.count:continue
		var young:bool=family.done>t
		var root:=_root(fid,100+kind*10+family.count*2+int(young))
		occupied[fid]=true
		if root:_pen(root,kind,family.count,young)
		if dressing.has(fid):
			var node:Node3D=dressing[fid].node
			var close:=node.global_position.distance_squared_to(viewer)<2500.0
			node.visible=close
			node.process_mode=Node.PROCESS_MODE_INHERIT if close else Node.PROCESS_MODE_DISABLED
			if close and young and node.get_child_count()==3:
				var remaining:=clampf((family.done-t)/life.NURSERY_TIME,0.,1.)
				node.get_child(2).scale=Vector3.ONE*lerpf(.8,.52,remaining)
	for fid in dressing.keys():
		if not occupied.has(fid):_clear(fid)

func _line(id:int,p:FortPlayer)->Dictionary:
	if lines.has(id):return lines[id]
	var root:=Node3D.new()
	root.name="Angling%d"%id
	w.add_child(root)
	var rod:=_mesh("rod")
	var bobber:=_mesh("float")
	var thread:=Visuals.cylinder(.009,1.,CREAM)
	root.add_child(rod)
	root.add_child(bobber)
	root.add_child(thread)
	var ring:=TorusMesh.new()
	ring.inner_radius=.45
	ring.outer_radius=.49
	ring.rings=16
	ring.ring_segments=4
	var ripple:=Visuals.mesh_node(ring,Color("#abedeb"))
	root.add_child(ripple)
	var rig:=Angler.new()
	rig.attach(p,"angler",false)
	lines[id]={"root":root,"rod":rod,"bobber":bobber,"thread":thread,"ripple":ripple,"rig":rig}
	return lines[id]

func _angle(id:int,cast:Dictionary,t:float)->void:
	if not w.players.has(id):return
	var p:FortPlayer=w.players[id]
	var line:=_line(id,p)
	var rig:Angler=line.rig
	var spot:Vector3=cast.spot
	var d:=spot-p.position
	var yaw:=atan2(d.x,d.z)
	var biting:bool=t>=cast.bite
	var nod:=.012*sin(t*4.) if not biting else .078+.065*sin(t*20.)
	var rod:MeshInstance3D=line.rod
	rod.position=rig.hold(p,yaw,nod,t)
	rod.rotation=Vector3(nod,yaw,0)
	var bob:=spot+Vector3.UP*(.071+.04*sin(t*5.)-nod*.88)
	line.bobber.position=bob
	line.bobber.rotation=Vector3(.15+nod*3.,0,.09*cos(t*4.7))
	var tip:=rod.transform*TIP
	var end:=bob+Vector3.UP*.39
	var thread:MeshInstance3D=line.thread
	thread.position=(tip+end)*.5
	thread.basis=Basis(Quaternion(Vector3.UP,tip.direction_to(end)))*Basis.from_scale(Vector3(1,tip.distance_to(end),1))
	line.ripple.position=spot+Vector3.UP*.026
	line.ripple.scale=Vector3.ONE*(.38+fposmod(t*(1.9 if biting else .53),1.))

func catch_fish(id:int,kind:int,cm:int)->void:
	if not lines.has(id) or not w.players.has(id):return
	var fish:=_mesh("fish",kind)
	var at:Vector3=lines[id].bobber.position
	var goal:Vector3=w.players[id].position+Vector3.UP*1.22
	fish.scale=Vector3.ONE*clampf(float(cm)/55.0,.63,1.53)
	w.add_child(fish)
	fish.position=at
	var yaw:=atan2(goal.x-at.x,goal.z-at.z)
	var arc:=fish.create_tween()
	arc.tween_method(func(f:float):
		fish.position=at.lerp(goal,f)+Vector3.UP*(7.8*f*(1.-f))
		fish.rotation=Vector3(f*2.6-1.3,yaw,.2*sin(f*TAU*3.)),0.,1.,.75)
	arc.tween_property(fish,"scale",Vector3.ONE*.02,.15)
	arc.tween_callback(fish.queue_free)

func animate(life,delta:float)->void:
	if DisplayServer.get_name()=="headless":return
	var t:float=life.now()
	update_left-=delta
	if dirty or ((t>=update_at or update_left<=0.0) and not dressing.is_empty()):
		dirty=false
		update_at=t+.35
		update_left=.35
		_sync(life,t)
	if lines.is_empty() and life.casts.is_empty():return
	for id in lines.keys():
		if life.casts.has(id) and w.players.has(id):continue
		var line:Dictionary=lines[id]
		if is_instance_valid(line.rig):line.rig.detach(w.players.get(id))
		line.root.queue_free()
		lines.erase(id)
	for id in life.casts:_angle(id,life.casts[id],t)
