extends Control

## Live dollhouse on the catalogue page. Only render while the page is open.
const Sites:=preload("res://scripts/fort_home_sites.gd")
const U:=preload("res://scripts/fort_interface.gd")
var w:FortWorld
var view:SubViewport
var stage:Node3D
var camera:Camera3D
var time:=0.
var radius:=1.
var elevation:=0.
var angle:=.4
var last:=""
var focus:=Vector3.ZERO
var next_draw:=0.

func _ready()->void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	view=SubViewport.new();view.own_world_3d=true;view.transparent_bg=true
	view.size=Vector2i(680,414);view.msaa_3d=Viewport.MSAA_2X
	view.render_target_update_mode=SubViewport.UPDATE_DISABLED
	add_child(view)
	var surface:=TextureRect.new()
	surface.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	surface.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;surface.texture=view.get_texture()
	surface.mouse_filter=Control.MOUSE_FILTER_IGNORE;add_child(surface)
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("#fff0de");env.ambient_light_energy=.86
	camera=Camera3D.new();camera.environment=env;camera.fov=32
	view.add_child(camera)
	for side in [1,-1]:
		var lamp:=DirectionalLight3D.new()
		lamp.rotation_degrees=Vector3(-46.,-32. if side==1 else 128.,0.)
		lamp.light_energy=1.28 if side==1 else .92
		lamp.light_color=Color("#ffdb9d") if side==1 else Color("#94dafa")
		view.add_child(lamp)
	visibility_changed.connect(func():
		view.render_target_update_mode=SubViewport.UPDATE_ONCE if is_visible_in_tree() else SubViewport.UPDATE_DISABLED)
	set_process(false)

func _draw()->void:
	var c:=size*.5
	draw_style_box(U.plate(Color("#091925"),U.LINE),Rect2(Vector2.ZERO,size))
	for i in 9:
		draw_circle(c,139.-i*10.,Color(.16,.57,.56,.035))
	for side in [1,-1]:
		for i in 3:
			var x:float=PI*.5*side+i*PI*.05
			draw_arc(c,148.+i*9,x-.66,x+.66,45,Color("#4a897c"),1.,true)
	for i in 32:
		var t:=time*.09+i*2.4
		var star:=c+Vector2(cos(t)*(162.+i%7*11.),sin(t)*132.)
		U.diamond(self,star,1.1 if i%5 else 2.6,Color(1.,.76,.38,.46+.29*sin(3.*t)))

func preview(kind:String,style:int)->void:
	if last==kind+str(style):return
	last=kind+str(style)
	if stage:stage.queue_free()
	stage=Node3D.new();view.add_child(stage)
	var kit:=kind in Sites.KITS
	var bounds:=AABB()
	for row in Sites.layout(kind):
		var node:=Sites.Art.make(row[0],style)
		node.position=Vector3(row[1],0.,row[2]);node.rotation.y=row[3]*PI*.5
		stage.add_child(node)
		var extent:=Sites.half(row[0],node.rotation.y)
		bounds=bounds.merge(AABB(node.position-Vector3(extent.x,0.,extent.z),extent*2.))
	if kit:
		for part in w.home.sites.design(kind,Vector3.ZERO,0):
			var at:=FortPieces.place(part.k)
			# Lift off the roof and front walls to reveal the furnished rooms.
			if at.y>1. or (at.z>1. and part.kind!="Foundation"):continue
			if part.k>>26==FortPieces.EX and (at.x>0. or kind=="Cottage"):continue
			var piece:=w.pieces.make(part.kind,part.k,part.t,false)
			piece.position=at-Vector3.UP*FortCastle.BASE;stage.add_child(piece)
		focus=Vector3(0.,1.35,-2.);radius=23.5 if kind=="Tavern" else 19.8
	else:
		focus=bounds.get_center()
		var span:=maxf(bounds.size.x,bounds.size.z)
		radius=maxf(2.25,maxf(span*1.65,(bounds.size.y+span*.45)*2.15))
		var r:=span*.64
		for i in 3:
			var disc:=Visuals.cylinder(r*(1.-.035*i),.055,[Color("#6e3824"),Color("#b38045"),Color("#345055")][i],Vector3(0,-.15+.055*i,0))
			stage.add_child(disc)
	elevation=.60 if kit else (.86 if kind in ["Rug","Planter","Games"] else .30)
	time=0.;next_draw=0.;_process(0.)

func _process(delta:float)->void:
	time+=delta
	if time<next_draw:return
	next_draw=time+1./30.
	view.render_target_update_mode=SubViewport.UPDATE_ONCE
	angle=(-.41 if last.begins_with("Cottage") else .41)+sin(time*.53)*.32
	var dir:=Vector3(sin(angle)*cos(elevation),sin(elevation),cos(angle)*cos(elevation))
	camera.position=focus+dir*radius
	camera.look_at(focus)
	queue_redraw()
