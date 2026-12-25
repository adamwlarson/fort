extends RefCounted
## The four gates are also the patrol route. All positions are local to the
## original levelled outpost, so loading an expedition never moves terrain.
const PRISON:=Vector3(-4.,0.,1.35)
const RED:=Color("ff7255")
const JADE:=Color("63ffe2")
const SHAPES:={"thorn":[0.,2.25,1.28,"STEP OUT"],"crown":[3.1,9.,1.72,"CLOSE IN"],"quake":[0.,4.55,1.48,"FALL BACK"],"cross":[0.,9.,1.42,"SIDESTEP"]}
const HALF_WIDTH:=1.24
const SILK=preload("res://assets/shaders/blackthorn.gdshader")
var warnings:Dictionary={}

func pennant(root:Node3D,p:Vector3,cloth:ShaderMaterial)->void:
	var mesh:=PlaneMesh.new()
	mesh.orientation=PlaneMesh.FACE_Z
	mesh.size=Vector2(2.8,1.25)
	mesh.subdivide_width=16
	mesh.subdivide_depth=4
	var flag:=MeshInstance3D.new()
	flag.mesh=mesh;flag.material_override=cloth
	flag.position=p+Vector3(1.4,-.62,0.)
	flag.extra_cull_margin=.65
	root.add_child(flag)

func build(site:Dictionary)->void:
	var root:Node3D=site.node
	var walls:=FortArt.asset("kiln_briar_walls")
	if not walls:return
	root.add_child(walls)
	site.silk=ShaderMaterial.new()
	site.silk.shader=SILK
	site.beacons=[]
	for x in [-1,1]:
		for z in [-1,1]:
			var point:=Vector3(x*6,0,z*6)
			var spire:=FortArt.asset("kiln_briar_spire")
			spire.position=point;spire.rotation.y=PI if z<0 else 0.
			root.add_child(spire)
			var shape:=CylinderShape3D.new()
			shape.radius=1.78;shape.height=9.1
			Visuals.add_static_collision(root,shape,point+Vector3.UP*4.5)
			FortArt.box_collider(root,Vector3(3.36,3.32,1.24),Vector3(x*3.58,1.62,z*6))
			FortArt.box_collider(root,Vector3(1.24,3.32,3.36),Vector3(x*6,1.62,z*3.58))
			pennant(root,point+Vector3.UP*10.45,site.silk)
			var flame:=FortParticles.emitter("SignalFire",19,.84,FortParticles.quad(Vector2(.92,1.63),true))
			flame.position=point+Vector3.UP*10.18;flame.spread=18.
			flame.initial_velocity_min=1.17;flame.initial_velocity_max=1.83
			flame.gravity=Vector3(.49,1.3,0.)
			flame.color_ramp=FortParticles.ramp([Color("fff0a5"),Color("ff8f29"),Color("f4230c00")])
			flame.scale_amount_curve=FortParticles.curve([.57,1.27,.1])
			root.add_child(flame);site.beacons.append(flame)
		FortArt.box_collider(root,Vector3(1.12,4.57,1.75),Vector3(x*2.42,2.23,6))
		var lamp:=OmniLight3D.new()
		lamp.position=Vector3(x*2.43,2.24,7.12)
		lamp.light_color=Color("ff8e41");lamp.light_energy=2.1;lamp.omni_range=5.8
		lamp.distance_fade_enabled=true;lamp.distance_fade_begin=45;lamp.distance_fade_length=14
		root.add_child(lamp)
	FortArt.box_collider(root,Vector3(4.78,1.72,1.62),Vector3(0,4.49,6))
	var cage:=FortArt.asset("kiln_briar_cage")
	root.add_child(cage);cage.position=PRISON;site.cage=cage
	FortArt.box_collider(cage,Vector3(1.64,2.23,1.55),Vector3(0,1.09,0))
	var scout:=FortArt.dwarf(3)
	scout.position=Vector3.UP*.23;scout.scale=Vector3.ONE*.82
	cage.add_child(scout)
	var anim:=FortPlayer.find_animation(scout)
	if anim:FortEquipment.pose_clips(anim);anim.play("Idle")
	var tag:=Visuals.label_3d("◆  RESCUE MIRA",JADE,2.75)
	tag.font_size=18;tag.visibility_range_end=16;cage.add_child(tag)
	site.label.position=Vector3(0,6.93,6.)
	site.label.font_size=23;site.label.visibility_range_end=49

func refresh(site:Dictionary,freed:bool,held:bool,rank:int)->void:
	if not site.has("silk") or site.get("razed",false):return
	var stamp:=[freed,held,rank,site.phase]
	if site.get("display",[])==stamp:return
	site.display=stamp
	site.silk.set_shader_parameter("claimed",held)
	site.cage.visible=not freed and not held
	for body in site.cage.find_children("*","CollisionObject3D",true,false):
		body.collision_layer=1 if site.cage.visible else 0
	for i in site.beacons.size():
		site.beacons[i].emitting=i<rank*2 and not held
	site.label.modulate=JADE if held else Color("ffcd80")
	site.label.pixel_size=.0085
	site.label.position.y=7.35
	site.label.text="BRIARWATCH   /   "+("HEARTH ALLY" if held else ["GARRISON","MUSTERING","WAR HOST"][rank])
	if site.phase=="cleared":site.label.text+="\nClaim the chest in the north court"

func cancel(id:int)->void:
	if warnings.has(id):
		if is_instance_valid(warnings[id]):warnings[id].queue_free()
		warnings.erase(id)

func warning(w:FortWorld,id:int,kind:String,at:Vector3,remaining:float,heading:=0.)->void:
	cancel(id)
	if remaining<=0. or not SHAPES.has(kind):return
	var shape:Array=SHAPES[kind]
	var root:=Node3D.new()
	root.name="BlackthornCast"+str(id);root.position=at
	root.set_meta("cue",shape[3])
	w.add_child(root);warnings[id]=root
	var mat:=StandardMaterial3D.new()
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.albedo_color=Color(1.,.19,.086,.31)
	# Project onto the actual terrain, including the slopes outside the gates.
	var tris:=PackedVector3Array()
	for j in (4 if kind=="cross" else 64):
		for corner in [0,1,2,0,2,3]:
			var a:=TAU*(j+int(corner>=2))/64.
			var offset:=Vector3(sin(a),0.,cos(a))*float(shape[int(corner in [1,2])])
			if kind=="cross":
				var across:=HALF_WIDTH if corner<2 else -HALF_WIDTH
				var radius:float=shape[1] if corner in [1,2] else (HALF_WIDTH if j%2 else 0.)
				offset=Vector3(across,0.,radius).rotated(Vector3.UP,heading+j*PI*.5)
			offset.y=maxf(.14,FortGround.height(at.x+offset.x,at.z+offset.z)-at.y+.12)
			tris.append(offset)
	var arrays:=[];arrays.resize(Mesh.ARRAY_MAX);arrays[Mesh.ARRAY_VERTEX]=tris
	var area:=ArrayMesh.new();area.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var node:=MeshInstance3D.new();node.mesh=area;node.material_override=mat;root.add_child(node)
	var hot:=Visuals.material(RED,.5,RED*.46)
	var ring:=TorusMesh.new()
	ring.inner_radius=shape[1]-.105;ring.outer_radius=shape[1]+.04;ring.rings=64;ring.ring_segments=5
	var edge:=MeshInstance3D.new();edge.mesh=ring;edge.material_override=hot;edge.position.y=.16;root.add_child(edge)
	edge.hide()
	if kind!="cross":FortBurst.rim(root,float(shape[1]),remaining)
	if kind=="cross":
		for j in 4:
			var ray:=Node3D.new();root.add_child(ray);ray.rotation.y=heading+j*PI*.5
			for side in [-HALF_WIDTH,HALF_WIDTH]:
				var line:=Visuals.box(Vector3(.065,.048,float(shape[1])-.04),RED,Vector3(side,.156,float(shape[1])*.5))
				line.material_override=hot;ray.add_child(line)
	if kind=="crown":
		var safe:=edge.duplicate() as MeshInstance3D
		safe.show();safe.scale=Vector3.ONE*float(shape[0])/float(shape[1]);safe.material_override=Visuals.material(JADE,.52,JADE)
		root.add_child(safe)
	var tag:=Visuals.label_3d(shape[3],JADE if kind=="crown" else Color("ffcb8a"),3.46 if kind!="thorn" else 2.15)
	tag.font_size=21;tag.visibility_range_end=28.;root.add_child(tag)
	var motion:=root.create_tween()
	motion.tween_property(mat,"albedo_color:a",.61,remaining)
	motion.tween_callback(func():
		if warnings.get(id)==root:warnings.erase(id)
		root.queue_free())
	w.sound.play_at("fuse",at,-7.,.84 if kind=="thorn" else .63,36.)
