extends RefCounted
## Cosmetic event dressing is created locally. A rebuild touches at most three
## props. The moth follows its guide visually without adding network transforms.
var world:FortWorld
var root:Node3D
var moth:Node3D
var origin:=Vector3.ZERO
var stamp:=""
var slot:=-1
var time:=0.

func _init(w:FortWorld)->void:world=w

func sync(trail)->void:
	var e:Dictionary=trail.current
	slot=trail.leader()
	var key:=str([trail.sequence,e.get("mask",0),e.get("points",[])])
	if key==stamp:return
	stamp=key
	if is_instance_valid(root):
		for item in root.get_children():world.nav_changed(item.global_position)
		for i in range(world.scenery_keepouts.size()-1,-1,-1):
			if world.scenery_keepouts[i].get("trail",false):world.scenery_keepouts.remove_at(i)
		root.queue_free();root=null;moth=null
	if e.is_empty():return
	root=Node3D.new();root.name="RoadsideEvent";world.add_child(root)
	root.position=e.points[0]
	for i in e.points.size():
		var at:Vector3=e.points[i]
		var lit:bool=(int(e.mask)&(1<<i))!=0
		var kind:String=["trail_light" if lit else "trail_lamp","trail_moth","trail_wagon","trail_chime"+str(i)][e.kind]
		var node:=Node3D.new()
		root.add_child(node);node.global_position=at
		var prop:=FortArt.asset("kiln_"+kind)
		if prop:node.add_child(prop)
		if e.kind==trail.MOTH:
			moth=node;origin=at
			node.global_position+=Vector3.UP*1.57
		elif e.kind==trail.CART:
			FortArt.box_collider(node,Vector3(1.76,2.,2.05),Vector3.UP*1.05)
		else:
			var base:=CylinderShape3D.new()
			base.height=2.15 if e.kind==trail.LIGHT else 1.7
			base.radius=.34 if e.kind==trail.LIGHT else .45
			Visuals.add_static_collision(node,base,Vector3.UP*base.height*.5)
			if e.kind==trail.CHIMES:node.rotation.y=atan2(-at.x,-at.z)
		if e.kind!=trail.MOTH:
			world.scenery_keepouts.append({"trail":true,"pos":at,"radius":1.45 if e.kind==trail.CART else .67})
		world.nav_changed(at)
		if DisplayServer.get_name()=="headless":continue
		var tint:Color=trail.TONES[i] if e.kind==trail.CHIMES else FortInterface.GOLD
		var y:float=[3.4,1.3,3.,2.68][e.kind]
		if e.kind==trail.CHIMES or i==0:
			var text:String=trail.NOTES[i] if e.kind==trail.CHIMES else trail.TITLES[e.kind]
			var title:=Visuals.label_3d(text.to_upper(),tint,y)
			title.font_size=22;title.visibility_range_end=19.;node.add_child(title)
		if lit or e.kind==trail.MOTH:
			var light:=OmniLight3D.new()
			light.position.y=0. if e.kind==trail.MOTH else 1.94
			light.light_color=tint;light.omni_range=5.;light.light_energy=2.25
			light.distance_fade_enabled=true;light.distance_fade_begin=32;light.distance_fade_length=6
			node.add_child(light)
		var dust:=CPUParticles3D.new()
		dust.amount=22 if lit else 14;dust.lifetime=2.4
		dust.position.y=.12 if e.kind==trail.MOTH else .69
		dust.emission_shape=CPUParticles3D.EMISSION_SHAPE_SPHERE
		dust.emission_sphere_radius=.78
		dust.direction=Vector3.UP;dust.spread=22;dust.gravity=Vector3.UP*.11
		dust.initial_velocity_min=.26;dust.initial_velocity_max=.94
		dust.scale_amount_curve=FortParticles.curve([.05,1.,.78,.05])
		var spark:=BoxMesh.new();spark.size=Vector3(.047,.086,.047)
		var paint:=Visuals.material(tint,.56,tint)
		paint.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		spark.material=paint;dust.mesh=spark
		dust.preprocess=2.;node.add_child(dust)

func animate(dt:float)->void:
	if not is_instance_valid(moth) or DisplayServer.get_name()=="headless":return
	time+=dt
	var goal:=origin
	if slot!=-1:
		for p in world.players.values():
			if p.class_id==slot:goal=p.position;break
	goal+=Vector3(sin(time*1.75)*1.03,1.61+sin(time*3.72)*.18,cos(time*1.75)*1.03)
	moth.global_position=moth.global_position.lerp(goal,1.-exp(-4.2*dt))
	moth.rotation=Vector3(sin(time*7.4)*.12,time*1.75+1.27,.19*sin(time*4.5))
