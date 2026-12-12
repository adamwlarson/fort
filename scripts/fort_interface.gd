class_name FortInterface
extends RefCounted

# The same copper, brass and oxidized metal as the beacon and gate caps.
const INK := Color("#101e30")
const GOLD := Color("#ffce83")
const PAPER := Color("#f5eddb")
const MUTED := Color("#b9cdda")
const JADE := Color("#6de3d6")
const WARNING := Color("#ffae88")
const LINE := Color("#756347")
static var shared_theme:Theme
static var display_face:SystemFont

static func face()->SystemFont:
	if not display_face:
		display_face=SystemFont.new()
		display_face.font_names=PackedStringArray(["Georgia","Cambria","DejaVu Serif","serif"])
		display_face.font_weight=700
	return display_face

static func heading(item:Label,points:=24)->void:
	item.add_theme_font_override("font",face())
	item.add_theme_font_size_override("font_size",points)
	item.add_theme_color_override("font_color",GOLD)

const Metal:=preload("res://scripts/fort_metalwork.gd")
const Glimmer:=preload("res://shaders/vale_glimmer.gdshader")
static var moonlight:ShaderMaterial

static func plate(bg:Color,line:Color,_corner:=5)->Metal:
	var style:=Metal.new()
	style.bg_color=bg
	style.border_color=line
	style.set_content_margin_all(1)
	return style

static func frame(active:=false)->Metal:
	var style:=plate(Color("#122a40fc") if active else Color("#0c1b2df6"),Color("#d4a863") if active else Color("#927146"))
	style.profile=Metal.Profile.CHARTER if active else Metal.Profile.PLATE
	return style

static func banner(tint:=Color("#112b40f7"),outline:=Color("#d0a461"))->Metal:
	var style:=plate(tint,outline)
	style.profile=Metal.Profile.BANNER
	style.content_margin_left=28
	style.content_margin_right=28
	style.content_margin_top=4
	style.content_margin_bottom=4
	return style

static func panel(node:PanelContainer,inset:=20)->void:
	var skin:=frame(true)
	skin.set_content_margin_all(inset)
	node.add_theme_stylebox_override("panel",skin)
	if node.has_node("Aurora"):return
	# Internal so game menus can still index and scroll their interactive children.
	var glow:=ColorRect.new()
	glow.name="Aurora"
	glow.mouse_filter=Control.MOUSE_FILTER_IGNORE
	if not moonlight:
		moonlight=ShaderMaterial.new()
		moonlight.shader=Glimmer
	glow.material=moonlight
	node.add_child(glow,false,Node.INTERNAL_MODE_FRONT)
	node.visibility_changed.connect(func():
		if node.is_visible_in_tree():
			if node.has_meta("entrance"):
				var last:Tween=node.get_meta("entrance")
				if last and last.is_valid():last.kill()
			var tween:=node.create_tween()
			node.set_meta("entrance",tween)
			tween.tween_property(node,"modulate:a",1.,.22).from(.33).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT))

static func action(button:Button,primary:=false)->void:
	for state in ["normal","hover","pressed"]:
		var color:=Color("#f8b250") if primary else Color("#13576a")
		if state=="hover":color=color.lightened(.19)
		if state=="pressed":color=color.darkened(.2)
		var skin:=plate(color,Color("#ffe090") if primary else Color("#72b6b8"))
		skin.profile=Metal.Profile.ACTION
		skin.set_content_margin_all(8)
		skin.content_margin_top=10 if state=="pressed" else 7
		skin.content_margin_bottom=6 if state=="pressed" else 9
		button.add_theme_stylebox_override(state,skin)
	for key in ["font_color","font_focus_color","font_hover_color","font_pressed_color","font_hover_pressed_color"]:
		button.add_theme_color_override(key,Color("#2b1c17") if primary else PAPER)
	button.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	if button.has_meta("enamel"):return
	button.set_meta("enamel",true)
	button.mouse_entered.connect(func():
		if button.disabled:return
		var glint:=button.create_tween()
		glint.tween_property(button,"self_modulate",Color.WHITE,.28).from(Color(1.34,1.22,1.05,1.0)).set_ease(Tween.EASE_OUT))

static func theme()->Theme:
	if shared_theme:return shared_theme
	var result:=Theme.new()
	result.default_font_size=14
	for kind in ["Label","Button","OptionButton","LineEdit","CheckButton","CheckBox","TabContainer","TabBar","PopupMenu"]:
		result.set_color("font_color",kind,PAPER)
		result.set_color("font_hover_color",kind,Color.WHITE)
		result.set_color("font_focus_color",kind,Color.WHITE)
		result.set_color("font_pressed_color",kind,GOLD)
		result.set_color("font_disabled_color",kind,Color("#94a5a6"))
		result.set_color("font_selected_color",kind,GOLD)
		result.set_color("font_unselected_color",kind,MUTED)
	for kind in ["Button","OptionButton","LineEdit","CheckBox","CheckButton"]:
		for state in ["normal","hover","pressed","hover_pressed","disabled","focus"]:
			var bg:=Color("#1a3044") if kind=="Button" else Color("#091629")
			var stroke:=Color("#405569")
			if state in ["hover","hover_pressed"]:bg=Color("#215269");stroke=JADE
			if state=="pressed":bg=Color("#183e52");stroke=GOLD
			if state=="disabled":bg=Color("#162434");stroke=Color("#30464b")
			var style:=plate(bg,stroke)
			if kind!="Button":style.profile=Metal.Profile.FIELD
			if state=="focus":
				style.profile=Metal.Profile.FOCUS;style.border_color=GOLD
			style.content_margin_left=10;style.content_margin_right=10
			style.content_margin_top=7;style.content_margin_bottom=7
			result.set_stylebox(state,kind,style)
	for kind in ["TabContainer","TabBar"]:
		for state in ["tab_selected","tab_unselected","tab_hovered","tab_disabled"]:
			var chosen:bool=state=="tab_selected"
			var tab:=plate(Color("#235266") if chosen else Color("#111f31"),GOLD if chosen else LINE,4)
			tab.set_content_margin_all(6)
			tab.content_margin_left=12;tab.content_margin_right=12
			tab.inset=2 if chosen else 1
			result.set_stylebox(state,kind,tab)
		var surface:=plate(Color("#101d30"),LINE)
		surface.set_content_margin_all(5)
		result.set_stylebox("panel",kind,surface)
	var popup:=frame(true);popup.set_content_margin_all(8)
	result.set_stylebox("panel","PopupMenu",popup)
	result.set_stylebox("hover","PopupMenu",plate(Color("#285151"),JADE))
	result.set_constant("v_separation","PopupMenu",9)
	result.set_stylebox("slider","HSlider",plate(Color("#0b181c"),LINE))
	result.set_stylebox("grabber_area","HSlider",plate(Color("#489c8b"),JADE))
	result.set_stylebox("grabber_area_highlight","HSlider",plate(JADE,GOLD))
	result.set_color("font_placeholder_color","LineEdit",MUTED)
	result.set_color("caret_color","LineEdit",GOLD)
	result.set_color("selection_color","LineEdit",Color("#346364"))
	shared_theme=result
	return result

static func diamond(node:Control,centre:Vector2,r:float,accent:Color)->void:
	for i in 3:
		var p:float=r*[1.,.79,.57][i]
		node.draw_colored_polygon(PackedVector2Array([centre+Vector2.UP*p,centre+Vector2.RIGHT*p,centre+Vector2.DOWN*p,centre+Vector2.LEFT*p]),[GOLD,INK,accent][i])
	node.draw_colored_polygon(PackedVector2Array([centre+Vector2.UP*r*.54,centre,centre+Vector2.LEFT*r*.54]),accent.lightened(.61))

static func seal(node:Control,victory:bool)->void:
	var c:=node.size*.5
	var color:=JADE if victory else WARNING
	for side in [-1,1]:
		var axis:=Vector2(side,0)
		node.draw_line(c+axis*25,c+axis*150,Color("#937345"),1.4,true)
		diamond(node,c+axis*163,4.,GOLD)
	diamond(node,c,19,color)
	if not victory:
		node.draw_polyline(PackedVector2Array([c+Vector2(-4,-17),c+Vector2(3,-5),c+Vector2(-3,0),c+Vector2(5,5),c+Vector2(3,16)]),INK,2.7,true)
