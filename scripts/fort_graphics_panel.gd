class_name FortGraphicsPanel
extends PanelContainer

## Fort 54: graphics settings, shared by the title screen and the camp menu.
signal closed
const ROWS:=[
	["preset","Overall quality","Pick a starting point. Anything you change below becomes Custom."],
	["scale","3D resolution","Text always stays sharp."],
	["shadows","Sun and moon shadows","How far away things still cast a shadow."],
	["grass","Meadow","How thick the grass is and how far it reaches."],
	["ground","Ground","Detailed adds relief, flowers and crushed stone to the land."],
	["aa","Edge smoothing","Softens jagged outlines."],
	["limit","Frame limit","A lower limit keeps a laptop cooler and quieter."],
]
var viewport:Viewport
var world:FortWorld
var buttons:Dictionary={}
var readout:Label
var note:Label

func _ready()->void:
	name="GraphicsPanel"
	theme=FortInterface.theme();FortInterface.panel(self,26)
	position=Vector2(205,64);size=Vector2(870,592)
	mouse_filter=Control.MOUSE_FILTER_STOP
	var box:=VBoxContainer.new();box.add_theme_constant_override("separation",11);add_child(box)
	var head:=HBoxContainer.new();box.add_child(head)
	var title:=Label.new();title.text="Graphics";FortInterface.heading(title,27);title.size_flags_horizontal=Control.SIZE_EXPAND_FILL;head.add_child(title)
	readout=Label.new();readout.add_theme_color_override("font_color",FortInterface.JADE);head.add_child(readout)
	for row in ROWS:
		var key:String=row[0]
		var options:Array=FortGraphics.LIMITS
		if key=="preset":options=FortGraphics.PRESETS.map(func(name:String)->Array:return [name,name])
		elif key!="limit":options=FortGraphics.CHOICES[key]
		_row(box,key,row[1],row[2],options)
	var switches:=HBoxContainer.new();switches.add_theme_constant_override("separation",26);box.add_child(switches)
	_switch(switches,"Fullscreen",FortGraphics.fullscreen,"",func(on:bool):FortGraphics.fullscreen=on;FortGraphics.apply_window())
	_switch(switches,"Vertical sync",FortGraphics.vsync,"Matches the frame rate to your monitor and stops tearing.",func(on:bool):FortGraphics.vsync=on;FortGraphics.apply_window())
	_switch(switches,"Camera shake and hit pause",FortGraphics.shake,"The small jolt when a heavy blow lands.",func(on:bool):FortGraphics.shake=on)
	note=Label.new();note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;note.add_theme_color_override("font_color",FortInterface.MUTED);note.add_theme_font_size_override("font_size",13)
	note.size_flags_vertical=Control.SIZE_EXPAND_FILL;box.add_child(note)
	var back:=Button.new();back.name="Back";back.text="Done     /     Esc";back.custom_minimum_size.y=42;back.pressed.connect(close_panel);box.add_child(back)
	hide()

func _row(parent:Control,key:String,title:String,hint:String,options:Array)->void:
	var line:=HBoxContainer.new();line.add_theme_constant_override("separation",8);parent.add_child(line)
	var text:=VBoxContainer.new();text.size_flags_horizontal=Control.SIZE_EXPAND_FILL;text.add_theme_constant_override("separation",0);line.add_child(text)
	var caption:=Label.new();caption.text=title;caption.add_theme_font_size_override("font_size",16);text.add_child(caption)
	var detail:=Label.new();detail.text=hint;detail.add_theme_font_size_override("font_size",12);detail.add_theme_color_override("font_color",FortInterface.MUTED);text.add_child(detail)
	buttons[key]=[]
	for option in options:
		var button:=Button.new()
		button.name="%s_%s"%[key,str(option[0]).replace("%","")]
		button.text=option[0];button.custom_minimum_size=Vector2(76 if options.size()<6 else 62,36);button.size_flags_vertical=Control.SIZE_SHRINK_CENTER
		button.set_meta("value",option[1])
		button.pressed.connect(func():pick(key,option[1]))
		line.add_child(button);buttons[key].append(button)

func _switch(parent:Control,title:String,on:bool,hint:String,change:Callable)->void:
	var toggle:=CheckButton.new();toggle.name=title.replace(" ","");toggle.text=title;toggle.tooltip_text=hint;toggle.button_pressed=on
	toggle.toggled.connect(func(value:bool):
		change.call(value)
		_save())
	parent.add_child(toggle)

func pick(key:String,value:Variant)->void:
	if key=="limit":FortGraphics.limit=value;FortGraphics.apply_window()
	elif key=="preset":FortGraphics.choose(value)
	else:FortGraphics.change(key,value)
	FortGraphics.apply(viewport,world)
	_save()
	refresh()

func _save()->void:
	if not FortGraphics.save():note.text="Changed for now, but the preference could not be saved."

func refresh()->void:
	for key in buttons:
		var current:Variant=FortGraphics.preset if key=="preset" else FortGraphics.limit if key=="limit" else FortGraphics.values[key]
		for button in buttons[key]:
			var chosen:bool=str(button.get_meta("value"))==str(current)
			FortInterface.action(button,chosen)
	note.text="Playing on %s. %s"%[RenderingServer.get_video_adapter_name(),"Settings are yours alone; the rest of the crew keeps theirs."]

func _process(_delta:float)->void:
	if visible:readout.text="%d FPS"%Engine.get_frames_per_second()

## In the camp menu Esc arrives through FortWorld.toggle_pause; on the title screen nothing else hears it.
func _unhandled_key_input(event:InputEvent)->void:
	if world==null and visible and event.is_pressed() and event.physical_keycode==KEY_ESCAPE:
		close_panel()
		get_viewport().set_input_as_handled()

func open_panel()->void:
	refresh()
	show()

func close_panel()->void:
	hide()
	closed.emit()
