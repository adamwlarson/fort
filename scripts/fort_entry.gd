class_name FortEntry
extends CanvasLayer
## This layer outlives the lobby. It only releases the controls after the
## host's complete expedition, local dwarf and spawn point are in place.
signal cancelled
signal opened
var page:=Control.new()
var status:=Label.new()
var caption:=Label.new()
var rail:=Control.new()
var progress:=0.
var entered:=false
var started:=Time.get_ticks_msec()
var history:=PackedStringArray()
var stop:=Button.new()
var title:=Label.new()
var crest:=Control.new()

func _ready()->void:
	layer=95
	add_child(page)
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page.theme=FortInterface.theme()
	var view:=TextureRect.new()
	view.texture=preload("res://assets/textures/kiln_terrace.png")
	view.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	view.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://shaders/kiln_terrace.gdshader")
	view.material=mat;page.add_child(view)
	var tint:=TextureRect.new()
	var wash:=GradientTexture2D.new()
	wash.gradient=Gradient.new()
	wash.gradient.colors=PackedColorArray([Color("07162630"),Color("081527ff")])
	wash.gradient.add_point(.43,Color("0e203533"));wash.gradient.add_point(.77,Color("081726ec"))
	wash.fill_to=Vector2(0,1)
	tint.texture=wash;tint.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	tint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);page.add_child(tint)
	page.add_child(crest)
	crest.draw.connect(get_parent()._draw_crest.bind(crest,false))
	title.text="H E A R T H H O L D"
	_line(title,15,FortInterface.GOLD)
	_line(status,36,FortInterface.PAPER);status.add_theme_font_override("font",FortInterface.face())
	_line(caption,15,FortInterface.MUTED)
	page.add_child(rail)
	rail.draw.connect(_draw_rail)
	stop.text="Esc    Leave";stop.custom_minimum_size=Vector2(138,38)
	page.add_child(stop)
	page.resized.connect(_place)
	_place()
	stop.pressed.connect(func():cancelled.emit())
	set_status("Gathering the crew",.02)

func _place()->void:
	var center:=Vector2(page.size.x*.5,page.size.y)
	crest.position=center-Vector2(0,265)
	title.position=center-Vector2(420,217)
	status.position=center-Vector2(420,174)
	rail.position=center-Vector2(0,88)
	caption.position=center-Vector2(420,73)
	stop.position=page.size-Vector2(165,62)

func _line(label:Label,points:int,ink:Color)->void:
	page.add_child(label)
	label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	label.size=Vector2(840,52)
	label.add_theme_font_size_override("font_size",points)
	label.add_theme_color_override("font_color",ink)
	label.add_theme_color_override("font_shadow_color",Color("06121f"))
	label.add_theme_constant_override("shadow_offset_y",2)

func set_status(text:String,value:float)->void:
	if history.is_empty() or history[-1]!=text:history.append(text)
	status.text=text;progress=value
	caption.text="The expedition continues while you join." if not multiplayer.is_server() else "Your crew will enter together."
	rail.queue_redraw()

func _draw_rail()->void:
	var t:=Time.get_ticks_msec()*.004
	var tip:=Vector2(lerpf(-290.,290.,progress),0)
	rail.draw_line(Vector2(-300,0),Vector2(300,0),Color("916d48"),2,true)
	rail.draw_line(Vector2(-290,0),tip,FortInterface.JADE,3,true)
	for j in 6:
		var spot:=Vector2(-290+j*116,0)
		FortInterface.diamond(rail,spot,7.,FortInterface.GOLD if progress>=j*.2 else Color("596373"))
	rail.draw_circle(tip,12.+sin(t)*3.,Color("64f5d537"))
	rail.draw_circle(tip,4.,Color("fff6cd"))

func _process(_dt:float)->void:rail.queue_redraw()

func _input(event:InputEvent)->void:
	if entered:return
	if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:
		get_viewport().set_input_as_handled();cancelled.emit()

func reveal()->void:
	entered=true;stop.hide()
	set_status("Entering the fort",1.)
	caption.text="The Hearth is yours to defend."
	var tween:=create_tween()
	tween.tween_interval(.18)
	tween.tween_property(page,"modulate:a",0.,.30)
	tween.tween_callback(opened.emit)
	tween.tween_callback(queue_free)
