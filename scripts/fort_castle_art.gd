class_name FortCastleArt
extends RefCounted
const Crown:=preload("res://scripts/fort_crown.gd")
static var paving:ShaderMaterial

static func slab(root:Node3D,size:Vector3,pos:Vector3)->void:
	if not paving:paving=ShaderMaterial.new();paving.shader=preload("res://assets/shaders/castle_stone.gdshader")
	var stone:=Visuals.box(size,Color("#68727b"),pos);stone.material_override=paving;root.add_child(stone)
	FortArt.box_collider(root,size,pos)
static func model(root:Node3D,key:String,pos:Vector3,scale:=Vector3.ONE)->Node3D:
	var node:=FortArt.asset(key)
	if not node:node=Node3D.new()
	root.add_child(node);node.position=pos;node.scale=scale;return node
static func ramp(root:Node3D,width:float,length:float,height:float,pos:Vector3,yaw:=0.0)->void:
	var node:=Node3D.new();root.add_child(node);node.position=pos;node.rotation.y=yaw
	var points:=PackedVector3Array([Vector3(-width/2,0,-length/2),Vector3(width/2,0,-length/2),Vector3(-width/2,0,length/2),Vector3(width/2,0,length/2),Vector3(-width/2,height,length/2),Vector3(width/2,height,length/2)])
	var shape:=ConvexPolygonShape3D.new();shape.points=points;Visuals.add_static_collision(node,shape)
	var steps:=maxi(3,ceili(height/.2))
	for i in steps:
		var h:=height*(i+1)/steps
		node.add_child(Visuals.box(Vector3(width,h,length/steps+.02),FortArt.STONE.lightened(.06*(i%2)),Vector3(0,h/2,-length/2+length*(i+.5)/steps)))
static func foundation(root:Node3D,r:Dictionary,castle:FortCastle)->void:
	var hole:bool=r.floor>0 and castle.rooms.get(FortCastle.key(r.x,r.z,r.floor-1),{}).get("kind","")=="Stairs"
	if hole:
		var side:=1.0 if int(r.floor)%2==1 else -1.0
		slab(root,Vector3(14,.4,20),Vector3(-3*side,-.2,0))
		slab(root,Vector3(2,.4,20),Vector3(9*side,-.2,0))
		slab(root,Vector3(4,.4,6),Vector3(6*side,-.2,-7))
		slab(root,Vector3(4,.4,5.4),Vector3(6*side,-.2,7.3))
	else:slab(root,Vector3(20,.4,20),Vector3(0,-.2,0))
	if r.kind=="Keep" and castle.world.hearth_level==1:
		for x in [-9.5,9.5]:
			for z in [-9.5,9.5]:model(root,"kiln_pier",Vector3(x,0,z))
	for side in 4:
		var rim:=Visuals.box(Vector3(20,.13,.08),FortArt.TRIM,Vector3(0,-.08,9.93).rotated(Vector3.UP,side*PI/2));rim.rotation.y=side*PI/2;root.add_child(rim)
	if r.floor==0:
		for side in 4:
			var offset:=Vector3(0,-FortCastle.BASE,-11).rotated(Vector3.UP,side*PI/2)
			ramp(root,6,2,FortCastle.BASE,offset,side*PI/2)
	else:
		for x in [-9.4,9.4]:
			for z in [-9.4,9.4]:model(root,"castle_pier",Vector3(x,-FortCastle.HEIGHT,z),Vector3(1,FortCastle.HEIGHT/1.6,1))
static func make_keep(parent:Node3D)->void:
	var fort:=Node3D.new();fort.name="Hearthhold";parent.add_child(fort);fort.position.y=FortCastle.BASE
	for key in ["stockpile","workshop"]:
		var pos:=(FortHearthGrowth.STOCKPILE if key=="stockpile" else FortHearthGrowth.FORGE)-fort.position
		var obj:=model(fort,"kiln_"+key,pos);obj.name=key.capitalize()
		FortArt.box_collider(obj,Vector3(2.3,1.1,1.3),Vector3(0,.55,0))
		var label:=Visuals.label_3d("STOCKPILE / HOLD E" if key=="stockpile" else "WORKSHOP / E",Color("#edca89"),3.2)
		label.font_size=24;label.pixel_size=.0055;label.visibility_range_end=8;label.visibility_range_end_margin=1.2;obj.add_child(label)
		label.position.y=1.92 if key=="stockpile" else 3.38
		var lamp:=OmniLight3D.new()
		lamp.position=Vector3(-.51,2.06,.56) if key=="workshop" else Vector3(.25,1.96,.7);lamp.light_color=Color("#ffad56")
		lamp.omni_range=4.5;lamp.light_energy=2.75 if key=="workshop" else .69;obj.add_child(lamp)
	fort.add_child(FortCampfire.new())
	# A low, climbable fire bed rather than an invisible square with sharp corners.
	var points:=PackedVector3Array([Vector3(0,.58,0),Vector3.ZERO])
	for i in 16:
		var direction:=Vector3(sin(i*TAU/16),0,cos(i*TAU/16))
		points.append(direction*1.32);points.append(direction*.65+Vector3.UP*.48)
	var shape:=ConvexPolygonShape3D.new();shape.points=points
	var fire_body:=Visuals.add_static_collision(fort,shape);fire_body.name="HearthFireCollision"
# The sign and the warning bell are separate props on one post.
# Both must clear the chase camera, including a bell acquired mid-expedition.
static func clear_chase_camera(prop:Node3D)->void:
	for mesh in prop.find_children("*","MeshInstance3D",true,false):
		mesh.visibility_range_begin=3.
		mesh.visibility_range_begin_margin=.2

static func room(castle:FortCastle,r:Dictionary,mask:=0)->Node3D:
	var root:=Node3D.new();root.position=FortCastle.position(r)
	if r.complete:
		foundation(root,r,castle)
		FortCastleFeatures.furnish(root,r)
		Crown.furnish(root,r,mask)
		# Solid corner posts close the gap where three walled rooms meet.
		if not r.walls.is_empty():
			for x in [-9.72,9.72]:
				for z in [-9.72,9.72]:
					root.add_child(Visuals.box(Vector3(1.0,FortCastle.HEIGHT,1.0),FortArt.STONE.darkened(.08),Vector3(x,FortCastle.HEIGHT*.5,z)))
					FortArt.box_collider(root,Vector3(1.1,FortCastle.HEIGHT,1.1),Vector3(x,FortCastle.HEIGHT*.5,z))
					root.add_child(Visuals.box(Vector3(1.16,.18,1.16),FortArt.TRIM,Vector3(x,FortCastle.HEIGHT-.09,z)))
		if r.kind=="Stairs":
			var stair_x:=6.0 if int(r.floor)%2==0 else -6.0
			ramp(root,3.8,8,FortCastle.HEIGHT,Vector3(stair_x,0,0))
			# Landing lip: closes the gap between the top step and the floor above.
			root.add_child(Visuals.box(Vector3(3.8,.4,.7),FortArt.STONE,Vector3(stair_x,FortCastle.HEIGHT-.2,4.32)))
			FortArt.box_collider(root,Vector3(3.8,.4,.7),Vector3(stair_x,FortCastle.HEIGHT-.2,4.32))
			for x in [stair_x-2.1,stair_x+2.1]:FortArt.beam(root,Vector3(x,1,-4),Vector3(x,FortCastle.HEIGHT+1,4),.12,FortArt.TRIM)
		if r.kind in ["Merchant","Gatherers","Research"] and FortCastleFeatures.healthy(r):
			var counter:String={"Merchant":"ledger","Gatherers":"timber","Research":"runes"}[r.kind]
			Crown.put(root,counter,Vector3(0,0,4),PI,Vector3(1,.82,1))
			var npc:=FortArt.dwarf({"Merchant":2,"Gatherers":3,"Research":1}[r.kind])
			root.add_child(npc)
			npc.rotation.y=PI
			npc.position=Vector3(.91 if r.kind=="Merchant" else -.63,0,4.51)
			npc.scale=Vector3.ONE*1.14
			var gear:=FortEquipment.prepare(npc);gear.axe.hide()
			var animation:=FortPlayer.find_animation(npc)
			if animation:animation.get_animation("Idle").loop_mode=Animation.LOOP_LINEAR;animation.play("Idle")
			FortArt.box_collider(root,Vector3(1.5,1.5,1.5),Vector3(0,.75,4))
	if r.task!="":Crown.job(root,castle,r)
	var sign:=model(root,"kiln_plans",r.sign-root.position,Vector3.ONE*.604);sign.name="ProjectSign"
	clear_chase_camera(sign)
	var label:=Visuals.label_3d("",Color("#ecd29b"),2.2);label.name="Caption";label.font_size=25;label.pixel_size=.010;label.position.y=4.21;label.visibility_range_begin=2.8;label.visibility_range_end=26;sign.add_child(label)
	var meter:=Node3D.new();meter.name="WorkMeter";meter.position=Vector3(0,3.05,0);meter.scale=Vector3.ONE*1.55;sign.add_child(meter)
	meter.add_child(Visuals.box(Vector3(1.8,.1,.1),Color("#293b40")))
	var fill:=Visuals.box(Vector3(1.8,.1,.12),Color("#75d5b1"));fill.name="Fill";meter.add_child(fill)
	for mesh in meter.get_children():mesh.visibility_range_begin=2.8
	return root
static func update_sign(root:Node3D,r:Dictionary,castle:FortCastle)->void:
	var sign:=root.get_node("ProjectSign") as Node3D;sign.position=r.sign-root.position
	var label:=sign.get_node("Caption") as Label3D
	if r.kind=="Keep":label.visible=r.task!="";label.pixel_size=.0073
	label.text="CASTLE PLANS / K" if r.kind=="Keep" else str(FortCastle.TYPES[r.kind].name).to_upper()+" / K"
	if r.kind!="Keep" and float(r.get("health",FortCastleFeatures.max_health(r)))<FortCastleFeatures.max_health(r):
		label.text+="\n%s / HOLD R TO REPAIR"%("RUINED" if not FortCastleFeatures.healthy(r) else "%d%% integrity"%roundi(100*float(r.health)/FortCastleFeatures.max_health(r)))
	var meter:=sign.get_node("WorkMeter") as Node3D;meter.visible=r.task!=""
	if r.task!="":
		var needed:=0;var total:=0
		for amount in castle.cost(r).values():total+=int(amount)
		for amount in castle.remaining(r).values():needed+=int(amount)
		var fraction:=float(total-needed)/maxi(1,total) if needed>0 else float(r.work)/maxf(1,r.total)
		var fill:=meter.get_node("Fill") as MeshInstance3D;fill.scale.x=maxf(.001,fraction);fill.position.x=-.9*(1-fraction)
		label.text+="\n%s / %s"%[str(r.task).to_upper(),"SUPPLIES %d / %d"%[total-needed,total] if needed>0 else "WORK %d%%"%int(100*fraction)]
		label.text+="\nNEEDS  "+GameData.supplies_text(castle.remaining(r),true)+"\nHOLD E TO DELIVER" if needed>0 else "\nHOLD E   •   "+["SUPPLIES","FOOTINGS","FRAMING","MASONRY","FINISHING"][Crown.stage(castle,r)]
