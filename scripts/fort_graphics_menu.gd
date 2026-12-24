class_name FortGraphicsMenu
extends PanelContainer
## Every change applies at once, so the view and the FPS counter answer straight away.

var hud:FortHUD
var rows:Dictionary={}
var summary:Label

func _ready()->void:
	name="GraphicsPanel"
	position=Vector2(228,62);size=Vector2(824,560) # Leaves the FPS counter in view.
	theme=FortInterface.theme();FortInterface.panel(self,26)
	var box:=VBoxContainer.new();box.add_theme_constant_override("separation",11);add_child(box)
	var title:=Label.new();title.text="Graphics";FortInterface.heading(title,27);box.add_child(title)
	summary=Label.new();summary.add_theme_color_override("font_color",FortInterface.MUTED);box.add_child(summary)
	row(box,"preset","Preset","Sets the four options below",FortGraphics.PRESETS.keys())
	row(box,"resolution","3D resolution","The HUD always stays sharp",FortGraphics.OPTIONS.resolution)
	row(box,"shadows","Shadows","Distance and detail",FortGraphics.OPTIONS.shadows)
	row(box,"plants","Ground plants","Distance and density",FortGraphics.OPTIONS.plants)
	row(box,"smoothing","Anti-aliasing","Smoother edges",FortGraphics.OPTIONS.smoothing)
	box.add_child(HSeparator.new())
	row(box,"limit","Frame limit","Lower runs cooler and quieter",["30","60","120","Unlimited"])
	row(box,"vsync","VSync","Prevents tearing",["Off","On"])
	row(box,"fullscreen","Display","",["Window","Fullscreen"])
	var back:=Button.new();back.text="Back to camp     /     Esc";back.pressed.connect(close_panel);box.add_child(back)
	hide()

func row(parent:Control,key:String,title:String,hint:String,choices:Array)->void:
	var line:=HBoxContainer.new();line.name=key;line.add_theme_constant_override("separation",8);parent.add_child(line)
	var words:=VBoxContainer.new();words.custom_minimum_size.x=232;words.add_theme_constant_override("separation",-2)
	words.alignment=BoxContainer.ALIGNMENT_CENTER;line.add_child(words)
	var label:=Label.new();label.text=title;words.add_child(label)
	if hint!="":
		var note:=Label.new();note.text=hint;note.add_theme_font_size_override("font_size",12)
		note.add_theme_color_override("font_color",FortInterface.MUTED);words.add_child(note)
	var buttons:Array[Button]=[]
	for i in choices.size():
		var button:=Button.new();button.text=choices[i];button.toggle_mode=true
		button.size_flags_horizontal=Control.SIZE_EXPAND_FILL;button.custom_minimum_size=Vector2(72,36)
		button.pressed.connect(choose.bind(key,i));line.add_child(button);buttons.append(button)
	rows[key]=buttons

func choose(key:String,index:int)->void:
	var saved:Dictionary
	match key:
		"limit":Engine.max_fps=FortGraphics.LIMITS[index];saved={"limit":Engine.max_fps}
		"vsync":FortGraphics.set_vsync(index==1);saved={"vsync":index==1}
		"fullscreen":FortGraphics.set_fullscreen(index==1);saved={"fullscreen":index==1}
		_:
			saved=FortGraphics.PRESETS.values()[index].duplicate() if key=="preset" else FortGraphics.current.duplicate()
			if key!="preset":saved[key]=index
			FortGraphics.use(hud.world,saved)
	if not FortGraphics.remember(saved):hud.world.show_toast("Setting changed for this game only. Could not save the preference.")
	sync()

func sync()->void:
	var chosen:=FortGraphics.current.duplicate()
	chosen.preset=FortGraphics.PRESETS.keys().find(FortGraphics.preset())
	chosen.limit=FortGraphics.LIMITS.find(Engine.max_fps)
	chosen.vsync=int(DisplayServer.window_get_vsync_mode()!=DisplayServer.VSYNC_DISABLED)
	chosen.fullscreen=int(FortGraphics.is_fullscreen())
	for key in rows:
		for i in rows[key].size():rows[key][i].set_pressed_no_signal(i==chosen[key])
	summary.text="Using %s   ·   %s is recommended for this computer. Your choices stay on this computer."%[FortGraphics.preset(),FortGraphics.here()]

func open_panel()->void:sync();show();hud.menu.hide()
func close_panel()->void:hide();hud.menu.show()
