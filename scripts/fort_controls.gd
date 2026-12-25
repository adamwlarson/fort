class_name FortControls
extends PanelContainer

var hud:FortHUD

func _ready()->void:
	name="ControlsPanel"
	position=Vector2(145,57);size=Vector2(990,606)
	theme=FortInterface.theme();FortInterface.panel(self,24)
	var box:=VBoxContainer.new();box.add_theme_constant_override("separation",12);add_child(box)
	var title:=Label.new();title.text="Controls";FortInterface.heading(title,27);box.add_child(title)
	var columns:=HBoxContainer.new();columns.add_theme_constant_override("separation",36)
	columns.size_flags_vertical=Control.SIZE_EXPAND_FILL;box.add_child(columns)
	var left:=column(columns)
	var right:=column(columns)
	section(left,"MOVE & EXPLORE",[
		["W A S D   /   Shift","Walk or sprint"],
		["Mouse","Look and aim"],
		["Space","Jump or hold for the jetpack"],
		["P   /   T","Mounts or cycle travel gear"],
		["M","Cycle local, regional and world maps"],
		["N   /   O   /   L","Journal, home or dungeon gates"],
		["I   /   Tab","The Great Forge or character sheet"]])
	section(left,"DEFEND THE HEARTH",[
		["Left click","Light blows or fire, hold to repeat"],
		["Right click","Heavy blow, hold to charge, or aim"],
		["Q   /   Ctrl","Dodge. Slip a blow to charge a heavy"],
		["L L R   /   L L L R","Launch raiders or class finisher"],
		["C   /   Wheel","Switch equipment"],
		["F","Use your class ability"],
		["Middle click","Call for help"],
		["E","Mount or leave a ballista"],
		["Enter","Vote to begin the night"]])
	section(right,"GATHER & BUILD",[
		["Hold E","Gather, bank, revive or build"],
		["Hold R","Repair a defense or the hearth"],
		["B   /   Tab","Build mode and category"],
		["1–0   /   Wheel","Choose a defense or piece"],
		["Z   /   V","Plans and suggested building sites"],
		["L   /   Y","Draw a line or copy an aimed piece"],
		["Ctrl + Z","Undo your latest build by day"],
		["Q   /   Left click","Rotate or place"],
		["X","Salvage the targeted building piece"]])
	section(right,"KEEP & EXPEDITION",[
		["Y by day","Charter districts and recruit residents"],
		["K at a sign","Plan rooms, walls and storeys"],
		["Wheel   /   Middle","Zoom or drag the floor plan"],
		["G by a defense","Upgrade, salvage or set gate rules"],
		["E by a station","Workshop, trader, cooking or chests"],
		["U by the fire","Upgrade or attune the hearth"],
		["H   /   J at the bell","Restore it or trade the casting"]])
	var back:=Button.new();back.text="Back to camp     /     Esc";back.pressed.connect(close_panel);box.add_child(back)
	hide()

func column(parent:Control)->VBoxContainer:
	var content:=VBoxContainer.new()
	content.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation",8)
	parent.add_child(content)
	return content

func section(parent:Control,heading:String,bindings:Array)->void:
	var label:=Label.new();label.text=heading;label.add_theme_color_override("font_color",FortInterface.GOLD)
	parent.add_child(label)
	var grid:=GridContainer.new();grid.columns=2
	grid.add_theme_constant_override("v_separation",4)
	grid.add_theme_constant_override("h_separation",12)
	parent.add_child(grid)
	var keycap:=FortInterface.plate(Color("#1e3e44"),FortInterface.LINE,4)
	keycap.set_content_margin_all(3)
	for pair in bindings:
		var key:=Label.new();key.text=pair[0];key.custom_minimum_size.x=136;key.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		key.add_theme_font_size_override("font_size",13);key.add_theme_color_override("font_color",FortInterface.JADE)
		key.add_theme_stylebox_override("normal",keycap);grid.add_child(key)
		var description:=Label.new();description.text=pair[1];grid.add_child(description)

func open_panel()->void:show();hud.menu.hide()
func close_panel()->void:hide();hud.menu.show()
