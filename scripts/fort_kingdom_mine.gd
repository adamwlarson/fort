extends Node3D
## The city moves up the track during transit. Its collision and ore only
## become available on arrival. Travel never relocates the expedition save.
const B:=preload("res://scripts/fort_kingdom_book.gd")
var king
var hall:Node3D
var skyline:Node3D
var wagon:Node3D
var ores:Node3D
var built:=-1
var veins:=-1
var previous_env:Environment
var previous_far:=0.
var facing:=Vector2.ZERO
var hud:=CanvasLayer.new()
var legend:=Label.new()
var clock:=0.
var wheel_note:=0.
var wheels:Array[Node3D]=[]
var sphere:Node3D

func _ready()->void:
	hud.layer=7;add_child(hud);hud.hide()
	legend.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	legend.add_theme_color_override("font_color",Color("ffdd99"))
	legend.add_theme_color_override("font_outline_color",Color("0c1527"))
	legend.add_theme_constant_override("outline_size",8)
	legend.add_theme_font_size_override("font_size",20)
	hud.add_child(legend)
	legend.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	legend.offset_top=-101;legend.offset_bottom=-28

func refresh()->void:
	var p:FortPlayer=king.w.local_player()
	if not king.local():
		if hall:
			if p:
				p.camera.environment=previous_env;p.camera.far=previous_far
				p.look_yaw=facing.x;p.look_pitch=facing.y
			king.w.hud.visible=true;king.w.readability.visible=true
			hall.queue_free();hall=null;skyline=null;ores=null;wheels.clear();sphere=null
			if wagon:wagon.queue_free();wagon=null
			built=-1;veins=-1;hud.hide()
		return
	if not p:return
	if not hall:enter(p)
	var state:int=int(king.has(10))+int(king.has(11))
	if state!=built:
		built=state
		if skyline:skyline.queue_free()
		skyline=Node3D.new();hall.add_child(skyline);wheels.clear();sphere=null
		for x in [-22.,22.]:
			var crane:Node3D=king.art.model("scaffold",4)
			crane.position=Vector3(x,-1.2,-22.);skyline.add_child(crane)
		if built>=1:
			for d in [-1,1]:
				wheels.append(king.art.engine(skyline,Vector3(d*6.32,0,-10.114),5))
				for i in range(1,3):
					var loc:=Vector3(d*5.15,0,4.-i*5.21)
					var arch:Node3D=king.art.model("post",4)
					arch.position=loc;skyline.add_child(arch)
					king.art.lamp(arch,Vector3.UP*3.3,Color("ff8e47"),7.)
		if built>=2:
			var dial:Node3D=king.art.model("dial",5)
			dial.position=Vector3(0,0,-3.25);skyline.add_child(dial)
			sphere=dial.find_child("Orrery",true,false)
			king.art.lamp(dial,Vector3.UP*3.64,Color("69dcff"),11.)
			king.w.vaults.theatre.motes(dial,Color("7bffde"),Vector3.UP*4.,Vector3(2.6,1.,2.6),56)
			var base:=CylinderShape3D.new();base.height=2.58;base.radius=3.06
			Visuals.add_static_collision(dial,base,Vector3.UP*1.29)
		for j in 22:
			var angle:=TAU*j/22.
			var loc:=Vector3(sin(angle)*46.,-5.-(j%3)*2.,cos(angle)*41.)
			var key:String=["kiln_deep_teeth","kiln_deep_spire1","kiln_deep_garden2"][j%3]
			var tower:Node3D
			if built==2 and j%3!=0:
				tower=king.art.model("spire" if j%2 else "row",5)
				loc.y=-2.7
			else:tower=FortArt.asset(key)
			if not tower:continue
			tower.scale=Vector3.ONE*(1.26+.34*(j%5));tower.position=loc;tower.rotation.y=angle+PI
			skyline.add_child(tower)
			if built>0 and j%2==0:
				var forge:Node3D=king.art.model("row" if built==2 else "forge",4 if built==1 else 5)
				forge.position=loc*.81+Vector3.UP*2.;forge.rotation.y=angle+PI
				skyline.add_child(forge)
				king.art.plume(forge,Vector3(-2,6,-1))
		for d in [-1,1]:
			for side in [-1,1]:
				var stream:=QuadMesh.new();stream.size=Vector2(3.18,44.)
				var mat:=ShaderMaterial.new();mat.shader=king.art.WATER
				var q:=Vector3(11.8*d,7.,side*28.)
				king.w.vaults.theatre.surface(skyline,stream,q,mat)
				king.art.lamp(skyline,q,Color("46baff"),14.)
				if built==2:
					var arch:Node3D=king.art.model("aqueduct",5)
					arch.position=Vector3(10.*d,-1.,side*24.);skyline.add_child(arch)
		veins=-1
	if veins!=king.s.seams:
		veins=king.s.seams
		if ores:ores.queue_free()
		ores=Node3D.new();hall.add_child(ores)
		for i in built*3:
			if veins&(1<<i):continue
			var point:Vector3=king.mineral(i)-B.MINE
			var tint:=Color(["ff9a63","ffe18b","74caff","ffa86c","69fcec","ca82ff"][i])
			for j in 6:
				var shard:=CylinderMesh.new();shard.radial_segments=5;shard.rings=1;shard.top_radius=.021;shard.bottom_radius=.31;shard.height=.92+j*.167
				var r:=Vector3(cos(j*2.4),0,sin(j*2.4))
				var gem:MeshInstance3D=king.w.vaults.theatre.surface(ores,shard,point+r*.42,Visuals.material(tint,.26,tint*.54))
				gem.rotation=Vector3(r.z*.44,j,-r.x*.44)
			king.art.lamp(ores,point+Vector3.UP,tint,4.6)
	if king.visits[p.peer_id].landed and wagon:
		wagon.queue_free();wagon=null;hall.position=B.MINE
		king.w.sound.play("reign_welcome",-13.)
		p.look_pitch=-.068;p.look_yaw=0.

func enter(p:FortPlayer)->void:
	king.w.hud.visible=false;king.w.readability.visible=false
	previous_env=p.camera.environment;previous_far=p.camera.far;facing=Vector2(p.look_yaw,p.look_pitch)
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR;env.background_color=Color("10162f")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("899bc7");env.ambient_light_energy=.58
	env.fog_enabled=true;env.fog_density=.015;env.fog_light_color=Color("26325d")
	p.camera.environment=env;p.camera.far=148.
	p.look_yaw=-.36;p.look_pitch=-.161
	hall=Node3D.new();hall.position=B.MINE;add_child(hall)
	FortArt.box_collider(hall,Vector3(60,.54,40),Vector3.DOWN*.27)
	var floor_:=Visuals.box(Vector3(60,4,40),Color("47455d"),Vector3.DOWN*2.01)
	var mat:=ShaderMaterial.new();mat.shader=preload("res://assets/shaders/reign_floor.gdshader")
	mat.set_shader_parameter("accent",Color("2496c8"));floor_.material_override=mat;hall.add_child(floor_)
	for j in 12:
		var post:Node3D=king.art.model("post",5)
		post.position=Vector3((j%6-2.5)*10.,0.,-17. if j<6 else 17.);hall.add_child(post)
		king.art.lamp(post,Vector3.UP*3.15,Color("58deff"),8.)
	king.w.vaults.theatre.motes(hall,Color("8be6ff"),Vector3(0,4,-8),Vector3(25,7,15),238)
	for j in 15:
		var frame:=Node3D.new();hall.add_child(frame);frame.position.z=18.+j*7.
		if j>0:
			for d in [-1,1]:
				var rock:=FortArt.asset("kiln_deep_teeth")
				if rock:
					frame.add_child(rock);rock.position=Vector3(d*12,-5.,0);rock.scale=Vector3.ONE*1.67
				var post:Node3D=king.art.model("post",j%2*5)
				post.position.x=3.25*d;frame.add_child(post)
				if d>0:king.art.lamp(post,Vector3.UP*2.88,Color("ff914d"),6.8)
			frame.add_child(Visuals.box(Vector3(7.1,.42,.61),Color("885034"),Vector3.UP*6.32))
		frame.add_child(Visuals.box(Vector3(4.64,1.2,7.02),Color("433651"),Vector3.DOWN*.62))
		for i in 7:frame.add_child(Visuals.box(Vector3(3.66,.094,.34),Color("995035"),Vector3(0,.024,i-3.)))
	for d in [-1,1]:hall.add_child(Visuals.box(Vector3(.218,.12,103.),Color("f2ab54"),Vector3(1.29*d,.121,66.)))
	if not king.visits[p.peer_id].landed:
		king.w.sound.play("reign_whistle",-12.)
		wagon=king.art.model("tram",5);add_child(wagon);wagon.position=B.MINE+Vector3(0,.04,18.)
		king.art.lamp(wagon,Vector3(0,2.,-2.),Color("ffd38b"))
		hall.position.z=-96.

func animate(dt:float)->void:
	if not hall:return
	var p:FortPlayer=king.w.local_player()
	if not p:return
	clock+=dt
	if sphere:sphere.rotation.y=clock*.41;sphere.rotation.z=clock*.22
	for wheel in wheels:wheel.rotation.z=clock*.82
	hud.visible=not king.w.menu_open
	if wagon:
		var left:float=clampf((king.visits[p.peer_id].arrival-king.time())/king.RIDE,0.,1.)
		hall.position.z=-96.*smoothstep(0.,1.,left)
		if clock>=wheel_note:
			king.w.sound.play("deep_wheel",-18.)
			wheel_note=clock+.38+.61*absf(.5-left)
		wagon.position.y=B.MINE.y+.04+.02*sin(clock*23.)
		legend.text="M O U N T A I N    R A I L W A Y\nAuralis   ·   %ds      /      Esc   Return"%ceili(left*king.RIDE)
	else:
		var prompt:String=king.prompt(p)
		if prompt=="":prompt="Auralis   ·   "+["Reopen Deepstone Mine","Deepstone Mine","City of Stars"][built]
		legend.text=prompt+"\nY   Great works        /        Esc   Ride home"
