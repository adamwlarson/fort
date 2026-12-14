extends PanelContainer
## Local mount browser. The host checks the unlock and the space around the
## player's saddle before changing their travel mode.
const U:=preload("res://scripts/fort_interface.gd")
const M:=preload("res://scripts/fort_mounts.gd")
const ORDER:=[M.HART,M.DRAKE,M.RAY,M.HORSE,M.JET]
var w:FortWorld
var pane:Control
var cards:Array[Button]=[]
var notes:Array[Label]=[]
var headline:Label
var kind:Label
var tips:Label
var owned:Label
var primary:Button
var stage:ColorRect
var viewport:SubViewport
var model:Node3D
var choice:=M.DRAKE
var selected:=U.frame(true)
var normal:=U.frame()
var yaw:=.94
var elapsed:=0.
var tick:=0.
var dragging:=false

func label(parent:Control,at:Rect2,words:String,sz:int,color:Color)->Label:
	var l:=Label.new()
	l.position=at.position;l.size=at.size;l.text=words
	l.clip_text=true;l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	l.add_theme_color_override("font_color",color);l.add_theme_font_size_override("font_size",sz)
	parent.add_child(l)
	return l

func button(box:Rect2,words:String,callback:Callable,strong:=false)->Button:
	var b:=Button.new()
	b.text=words;b.position=box.position;b.size=box.size
	U.action(b,strong);b.pressed.connect(callback);b.focus_mode=Control.FOCUS_NONE
	pane.add_child(b)
	return b

func _ready()->void:
	name="Mounts"
	theme=U.theme();U.panel(self,0)
	position=Vector2(142,56);size=Vector2(996,608)
	pane=Control.new();add_child(pane)
	U.heading(label(pane,Rect2(34,15,330,51),"Mounts",29,U.GOLD),31)
	owned=label(pane,Rect2(350,19,425,44),"",15,U.JADE)
	button(Rect2(808,22,153,41),"Close   /   P",close_panel)
	for n in ORDER.size():
		var id:int=ORDER[n]
		var b:=button(Rect2(33,87+n*83,285,76),"",choose.bind(id))
		cards.append(b)
		var title:=label(b,Rect2(23,7,246,32),M.TITLES[id],19,Color(M.TINTS[id]))
		title.add_theme_font_override("font",U.face())
		notes.append(label(b,Rect2(23,36,242,31),"",14,U.PAPER))
	button(Rect2(33,521,285,50),"Travel on foot",ride.bind(M.FOOT))
	stage=ColorRect.new();stage.position=Vector2(349,87);stage.size=Vector2(612,323)
	var sky:=ShaderMaterial.new();sky.shader=preload("res://assets/shaders/stable.gdshader")
	stage.material=sky;pane.add_child(stage)
	stage.gui_input.connect(rotate_view)
	stage.mouse_default_cursor_shape=Control.CURSOR_DRAG
	label(stage,Rect2(18,10,196,24),"Drag to turn",13,U.PAPER)
	kind=label(pane,Rect2(351,418,604,24),"",14,U.JADE)
	headline=label(pane,Rect2(350,443,583,39),"",28,U.GOLD)
	U.heading(headline,27)
	tips=label(pane,Rect2(352,485,368,89),"",16,U.PAPER)
	tips.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	primary=button(Rect2(738,508,223,56),"Call",activate,true)
	hide();set_process(false)

func setup_preview()->void:
	if viewport or DisplayServer.get_name()=="headless":return
	viewport=SubViewport.new()
	viewport.size=Vector2i(918,485)
	viewport.transparent_bg=true;viewport.own_world_3d=true
	viewport.msaa_3d=Viewport.MSAA_2X
	stage.add_child(viewport)
	var frame:=TextureRect.new();frame.size=stage.size
	frame.texture=viewport.get_texture();frame.mouse_filter=Control.MOUSE_FILTER_IGNORE
	frame.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;stage.add_child(frame)
	var env:=WorldEnvironment.new()
	env.environment=Environment.new()
	env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color=Color("#c3d5ff");env.environment.ambient_light_energy=.58
	viewport.add_child(env)
	for rear in [false,true]:
		var light:=DirectionalLight3D.new()
		light.rotation_degrees=Vector3(-37,147,0) if rear else Vector3(-42,-39,0)
		light.light_color=Color("#9aceff") if rear else Color("#ffe3be")
		light.light_energy=1.16 if rear else 1.42
		viewport.add_child(light)
	var cam:=Camera3D.new()
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL;cam.size=3.65
	cam.position=Vector3(0,2.42,6.3)
	viewport.add_child(cam);cam.look_at(Vector3(0,1.25,0));cam.current=true

func rotate_view(event:InputEvent)->void:
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:dragging=event.pressed
	if dragging and event is InputEventMouseMotion:yaw+=event.relative.x*.012

func toggle()->void:
	if visible:close_panel();return
	var p:=w.local_player()
	if not p or w.menu_open or w.ended or w.local_build_mode or p.health<=0. or p.mounted_ballista>=0:return
	w.menu_open=true;Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	show();set_process(true);setup_preview()
	if p.travel_mode!=M.FOOT:choice=p.travel_mode
	elif not M.available(w,choice) and M.available(w,M.HART):choice=M.HART
	choose(choice)
	pivot_offset=size*.5
	create_tween().tween_property(self,"scale",Vector2.ONE,.2).from(Vector2.ONE*.968).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func close_panel()->void:
	hide();set_process(false);dragging=false;w.menu_open=false
	if viewport:
		viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
		if model:model.queue_free();model=null
	if not w.ended:Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

func choose(id:int)->void:
	choice=id;elapsed=0.;yaw=.94
	refresh()
	if not viewport:return
	if model:model.queue_free()
	viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	model=FortArt.make_mount(id)
	viewport.add_child(model)
	model.position=Vector3.ZERO
	model.rotation.y=yaw
	if id==M.JET:
		model.rotation.y=PI+.64;yaw=model.rotation.y
	if id in [M.RAY,M.DRAKE]:
		model.position.y=.14 if id==M.DRAKE else .29
		yaw=.55 if id==M.DRAKE else .32
		if model.has_meta("paces"):
			var anim:AnimationPlayer=model.get_meta("paces")
			anim.play("Leap");anim.speed_scale=.76 if id==M.DRAKE else 1.
	viewport.get_camera_3d().size=[3.,2.67,1.98,3.32,4.39,3.25][id]

func refresh()->void:
	var count:=0
	var active:=w.local_player().travel_mode
	for n in ORDER.size():
		var id:int=ORDER[n]
		var unlocked:=M.available(w,id)
		if unlocked:count+=1
		cards[n].add_theme_stylebox_override("normal",selected if id==choice else normal)
		notes[n].text=("Riding" if id==active else M.TYPES[id]) if unlocked else M.requirement(w,id)
		notes[n].add_theme_color_override("font_color",U.JADE if unlocked else U.MUTED)
	owned.text="%d / 5 unlocked    ·    Shared by your crew"%count
	var can_call:=M.available(w,choice)
	var color:=Color(M.TINTS[choice])
	stage.material.set_shader_parameter("glow",color)
	kind.text=M.TYPES[choice].to_upper()+"    /    "+("AVAILABLE" if can_call else M.requirement(w,choice))
	headline.text=M.TITLES[choice]
	tips.text=M.TIPS[choice]
	primary.disabled=not can_call and choice<M.HART
	if not can_call:primary.text="Find Sky Tale" if choice>=M.HART else "Deposit crystals"
	elif choice==active:primary.text="Dismount"
	else:primary.text="Equip" if choice==M.JET else "Call "+M.TITLES[choice]

func activate()->void:
	if M.available(w,choice):
		ride(0 if w.local_player().travel_mode==choice else choice)
	elif choice>=M.HART:
		var tale:=M.clue(w,choice)
		close_panel()
		var book=w.hud.journal
		book.sky_open=true;book.sky_index=tale;book.sky_page=tale/4;book.toggle()

func ride(mode:int)->void:
	close_panel()
	w.request_action("travel",{"mode":mode})

func _process(dt:float)->void:
	if not w.local_player() or w.ended or w.local_player().health<=0.:
		close_panel();return
	tick-=dt
	if tick<=0.:tick=.33;refresh()
	if not model:return
	elapsed+=dt
	model.rotation.y=yaw+.13*sin(elapsed*.59)
	if choice==M.JET:model.position.y=.31+sin(elapsed*2.)*.044
