extends Node

const WorldScript = preload("res://scripts/world.gd")
const InternetScript = preload("res://scripts/fort_internet.gd")
const BUILD_VERSION := GameData.VERSION
const RelayScript = preload("res://scripts/fort_buildcade.gd")
const InvitePanel = preload("res://scripts/fort_invites.gd")
var invites:InvitePanel
@onready var relay:RelayScript = get_node("/root/Buildcade")
var menu:Control
var status_label:Label
var address_edit:LineEdit
var name_edit:LineEdit
var class_picker:OptionButton
var class_description:Label
var hero_name:Label
var entry_screen:Control
var world:Node
## Title, day and night music. Lives here so it carries across the menu and the game.
var music:FortMusic
var player_info:Dictionary = {}
var selected_class := 0
var ready_peers: Dictionary = {}
var preview_holder: Node3D
var preview_dwarf: Node3D
var port_edit: SpinBox
var connection_buttons: HBoxContainer
var network_options:Button
var cancel_connection: Button
var lobby: PanelContainer
var lobby_roster: GridContainer
var lobby_action: Button
var session_port := 24567
var connecting := false
var connection_deadline := 0
var lobby_active := false
var returning_to_menu := false
var internet: FortInternet
var internet_toggle: CheckBox
var internet_label: Label
var public_copy: Button
var transport_connected := false
var pending_save:Dictionary={}
var save_menu:FortSaveMenu
var room_code:LineEdit
var read_clipboard:Callable=DisplayServer.clipboard_get
var recovered_save := false
var entry:FortEntry
var staging:FortWorld
var waiting:Dictionary={}
var entry_tier:=1
var entry_seed:=-1
var last_entry_ms:=0
var last_entry_steps:=PackedStringArray()
var probes:Dictionary={}
var pings:Dictionary={}
var probe_at:=0
var snapshot_sequence:=0
## Counts restarts, so a guest's late "ready" from the land before is not taken for this one.
var session:=0
var snapshots:=FortSnapshots.new()

func _probe_crew(now:int)->void:
	if now<probe_at or ready_peers.is_empty():return
	probe_at=now+800
	for id in _connected_ready():
		if not ready_peers[id]:continue
		probes[id]=now
		ping_crew.rpc_id(id,now,_ping_for(id,now))

@rpc("authority","call_remote","unreliable_ordered",4)
func ping_crew(stamp:int,rtt:int)->void:
	if not is_instance_valid(world):return
	pings[1]=[Time.get_ticks_msec(),rtt]
	ping_reply.rpc_id(1,stamp)

@rpc("any_peer","call_remote","unreliable_ordered",4)
func ping_reply(stamp:int)->void:
	var id:=multiplayer.get_remote_sender_id()
	if not multiplayer.is_server() or not probes.has(id) or probes[id]!=stamp:return
	probes.erase(id)
	var now:=Time.get_ticks_msec()
	var old:=_ping_for(id,now)
	var elapsed:=maxi(1,now-stamp)
	pings[id]=[now,elapsed if old<0 else roundi(lerpf(old,elapsed,.4))]

func _ping_for(id:int,now:int)->int:
	if not pings.has(id) or now-pings[id][0]>3400:return -1
	return pings[id][1]

func crew_ping()->int:
	var now:=Time.get_ticks_msec()
	if not multiplayer.is_server():return _ping_for(1,now)
	var worst:=-1
	for id in ready_peers:
		var value:=_ping_for(id,now)
		if value<0:return -1
		worst=maxi(worst,value)
	return worst

func _process(_delta: float) -> void:
	if not FortWarmup.queue.is_empty():FortWarmup.collect()
	if not ready_peers.is_empty():_probe_crew(Time.get_ticks_msec())
	if is_instance_valid(entry) and Time.get_ticks_msec()-entry.started>90000:
		_leave_game("Joining timed out. Check the host is still in the expedition, then rejoin.")
		return
	if connecting and connection_deadline>0 and Time.get_ticks_msec() > connection_deadline:
		_on_connection_failed()

func _ready() -> void:
	if not is_instance_valid(music):
		music=FortMusic.new();add_child(music)
	music.play("title",-15.0,2.5)
	internet = InternetScript.new()
	add_child(internet)
	internet.changed.connect(_refresh_internet)
	# Every game RPC goes through the host; no peer-to-peer relay is needed.
	multiplayer.server_relay = false
	get_window().title = "FORT — Hearth & Home"
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)
	FortGraphics.apply_window()
	FortGraphics.apply(get_viewport())
	_build_menu()
	FortWarmup.request()
	save_menu=FortSaveMenu.new();save_menu.main=self;add_child(save_menu)
	get_tree().auto_accept_quit=false
	relay.room_lost.connect(_relay_lost)
	if relay.edition:
		if not relay.launch_role.is_empty():_open_room.call_deferred("launch")
	elif "--autohost" in OS.get_cmdline_user_args():
		_host.call_deferred()
	elif "--autojoin" in OS.get_cmdline_user_args():
		_join.call_deferred()
	if "--capture" in OS.get_cmdline_user_args():
		_capture_preview.call_deferred()

func _capture_preview()->void:
	await get_tree().create_timer(1.5).timeout
	await RenderingServer.frame_post_draw
	var image:=get_viewport().get_texture().get_image()
	image.save_png(ProjectSettings.globalize_path("res://build/preview.png"))
	get_tree().quit()

func _notification(what:int)->void:
	if what==NOTIFICATION_WM_CLOSE_REQUEST:
		if is_instance_valid(world) and multiplayer.is_server() and not world.ended and world.autosave_enabled:
			if not world.save_expedition("exit"):return
		if internet:internet.stop()
		get_tree().quit()

func load_expedition(slot:String,solo:=false)->void:
	# A second choice while the curtain is up must not swap the save being unpacked.
	if is_instance_valid(world) or lobby_active or connecting or is_instance_valid(entry):return
	var result:=FortSave.read_slot(slot)
	if result.error!="":status_label.text="Load failed: "+result.error;return
	pending_save=result.data
	recovered_save=result.get("recovered",false)
	if relay.edition and (solo or not relay.connected()):
		await _enter_solo()
		if recovered_save and is_instance_valid(world):world.show_toast("Recovered the previous backup checkpoint.")
	else:_host()

func save_and_leave()->void:
	if not is_instance_valid(world) or not multiplayer.is_server():return
	if world.save_expedition("exit"):_leave_game("Expedition saved. Load 'Save & exit' to continue.")

func _build_menu() -> void:
	preview_holder=null
	preview_dwarf=null
	if is_instance_valid(menu): menu.queue_free()
	menu = Control.new()
	menu.theme = FortInterface.theme()
	menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(menu)
	var terrace:=TextureRect.new()
	terrace.texture=preload("res://assets/textures/kiln_terrace.png")
	terrace.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	terrace.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	terrace.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://shaders/kiln_terrace.gdshader")
	terrace.material=mat
	menu.add_child(terrace)
	_build_class_preview()
	_menu_layer(preload("res://shaders/title_shade.gdshader"))
	var title:=Label.new()
	title.text="F O R T"
	FortInterface.heading(title,70)
	title.position=Vector2(155,28)
	title.add_theme_color_override("font_shadow_color",Color("#723822"))
	title.add_theme_constant_override("shadow_offset_y",4)
	menu.add_child(title)
	var subtitle:=Label.new()
	subtitle.text="H E A R T H    &    H O M E"
	subtitle.position=Vector2(164,113)
	subtitle.add_theme_font_size_override("font_size",15)
	subtitle.add_theme_color_override("font_color",FortInterface.PAPER)
	menu.add_child(subtitle)
	var crest:=Control.new()
	crest.mouse_filter=Control.MOUSE_FILTER_IGNORE
	crest.position=Vector2(94,86)
	crest.draw.connect(_draw_crest.bind(crest))
	menu.add_child(crest)
	entry_screen=Control.new()
	entry_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu.add_child(entry_screen)
	var turn:=Control.new()
	turn.name="Turntable"
	turn.position=Vector2(666,87)
	turn.size=Vector2(476,452)
	turn.mouse_default_cursor_shape=Control.CURSOR_DRAG
	turn.tooltip_text="Drag to turn your dwarf · Double-click to face forward"
	turn.gui_input.connect(_turn_character)
	entry_screen.add_child(turn)
	var hint:=Label.new()
	hint.position=Vector2(742,108)
	hint.size=Vector2(341,21)
	hint.text="‹     DRAG TO ROTATE     ›"
	hint.add_theme_color_override("font_shadow_color",Color("#030f28"))
	hint.add_theme_constant_override("shadow_offset_y",1)
	hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size",11)
	hint.add_theme_color_override("font_color",FortInterface.PAPER)
	hint.mouse_filter=Control.MOUSE_FILTER_IGNORE
	entry_screen.add_child(hint)
	var stack:=VBoxContainer.new()
	stack.position=Vector2(55,184)
	stack.size=Vector2(410,0)
	stack.add_theme_constant_override("separation",9)
	entry_screen.add_child(stack)
	var identity:=Label.new()
	identity.text="DWARF NAME"
	identity.add_theme_font_size_override("font_size",12)
	identity.add_theme_color_override("font_color",FortInterface.GOLD)
	stack.add_child(identity)
	name_edit = LineEdit.new()
	name_edit.placeholder_text = "Dwarf name"
	name_edit.text = "Dwarf %d" % randi_range(10, 99)
	name_edit.custom_minimum_size.y=40
	name_edit.max_length=18
	stack.add_child(name_edit)
	var role:=Label.new()
	role.text="CHOOSE YOUR DWARF"
	role.add_theme_font_size_override("font_size",12)
	role.add_theme_color_override("font_color",FortInterface.GOLD)
	stack.add_child(role)
	class_picker = OptionButton.new()
	for entry in GameData.CLASSES: class_picker.add_item(entry.name)
	class_picker.item_selected.connect(_on_class_selected)
	class_picker.custom_minimum_size.y=40
	stack.add_child(class_picker)
	hero_name=Label.new()
	hero_name.position=Vector2(698,558)
	hero_name.size=Vector2(442,55)
	hero_name.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	hero_name.add_theme_stylebox_override("normal",FortInterface.banner(Color("#112e43f6")))
	hero_name.add_theme_color_override("font_shadow_color",Color("#07111a"))
	hero_name.add_theme_constant_override("shadow_offset_y",2)
	hero_name.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	FortInterface.heading(hero_name,30)
	entry_screen.add_child(hero_name)
	for direction in [-1,1]:
		var step:=Button.new()
		step.text="‹" if direction<0 else "›"
		step.add_theme_font_size_override("font_size",26)
		step.position=Vector2(895+direction*247,562)
		step.size=Vector2(48,48)
		step.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
		for state in ["normal","hover","pressed"]:
			var arrow:=FortInterface.plate(Color("#183a4c") if state=="normal" else Color("#24677a"),FortInterface.GOLD)
			arrow.profile=FortInterface.Metal.Profile.SOCKET
			step.add_theme_stylebox_override(state,arrow)
		step.add_theme_color_override("font_color",FortInterface.GOLD)
		step.add_theme_constant_override("outline_size",1)
		step.tooltip_text="Previous dwarf" if direction<0 else "Next dwarf"
		step.pressed.connect(func():
			var next:=posmod(selected_class+direction,GameData.CLASSES.size())
			class_picker.select(next);_on_class_selected(next))
		entry_screen.add_child(step)
	class_description = Label.new()
	class_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	class_description.position=Vector2(610,621);class_description.size=Vector2(615,86)
	class_description.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	class_description.add_theme_constant_override("line_spacing",5)
	class_description.add_theme_font_size_override("font_size",16)
	entry_screen.add_child(class_description)
	_on_class_selected(0)
	if relay.edition:
		if not relay.player_name.is_empty():name_edit.text=relay.player_name
		var badge:=Label.new()
		badge.text="BUILDCADE    /    PRIVATE ROOMS" if relay.connected() else "BUILDCADE    /    OFFLINE"
		badge.add_theme_font_size_override("font_size",12)
		badge.add_theme_color_override("font_color",FortInterface.GOLD)
		stack.add_child(badge)
		room_code=LineEdit.new()
		room_code.placeholder_text="Room code (or use Paste & Join)"
		room_code.custom_minimum_size.y=40
		room_code.max_length=32
		room_code.text_submitted.connect(func(_value:String):_join())
		stack.add_child(room_code)
		room_code.visible=relay.connected()
	else:_direct_settings(stack)
	var solo_button:=_button("PLAY SOLO",Color("bb8037"))
	FortInterface.action(solo_button,true)
	solo_button.pressed.connect(_enter_solo)
	stack.add_child(solo_button)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	connection_buttons = row
	stack.add_child(row)
	var host_button := _button("HOST ROOM" if relay.edition else "HOST FORT", Color("337b83"))
	host_button.pressed.connect(_host)
	row.add_child(host_button)
	var join_button := _button("JOIN ROOM" if relay.edition else "JOIN CREW", Color("337b83"))
	if relay.edition and relay.connected():
		join_button.text="PASTE & JOIN"
		room_code.text_changed.connect(func(value:String):
			join_button.text="PASTE & JOIN" if value.strip_edges().is_empty() else "JOIN ROOM")
	join_button.pressed.connect(func():
		if relay.edition and room_code.text.strip_edges().is_empty():
			_join_room_code(read_clipboard.call())
		elif not relay.edition and not network_options.button_pressed:
			network_options.button_pressed=true
			address_edit.grab_focus()
			status_label.text="Enter the host address, then press Join Crew."
		else:_join())
	row.add_child(join_button)
	if relay.edition and not relay.connected():
		host_button.disabled=true
		join_button.disabled=true
		host_button.tooltip_text=relay.OFFLINE
		join_button.tooltip_text=relay.OFFLINE
	var load_button:=Button.new()
	load_button.text="LOAD EXPEDITION"
	load_button.add_theme_color_override("font_color",FortInterface.GOLD)
	load_button.add_theme_stylebox_override("normal",FortInterface.banner(Color("#112436ed"),Color("#98794d")))
	load_button.custom_minimum_size.y=40
	stack.add_child(load_button)
	load_button.pressed.connect(func():save_menu.open_panel(false))
	var graphics:=FortGraphicsPanel.new()
	graphics.viewport=get_viewport()
	menu.add_child.call_deferred(graphics)
	var graphics_button:=Button.new()
	graphics_button.name="GraphicsButton"
	graphics_button.text="Graphics settings"
	graphics_button.flat=true
	graphics_button.add_theme_font_size_override("font_size",13)
	graphics_button.modulate=FortInterface.GOLD
	stack.add_child(graphics_button)
	graphics_button.pressed.connect(func():graphics.open_panel();entry_screen.hide())
	graphics.closed.connect(entry_screen.show)
	row.visibility_changed.connect(func():
		solo_button.visible=not connecting
		load_button.visible=not connecting)
	status_label = Label.new()
	status_label.text = "FORT %s    ·    Solo or co-op with up to eight dwarves." % BUILD_VERSION
	if relay.edition:
		status_label.text="Host a room or copy a friend’s code and choose Paste & Join. Keep Buildcade open while playing." if relay.connected() else relay.OFFLINE
	status_label.add_theme_font_size_override("font_size",13)
	status_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_label.add_theme_color_override("font_color", Color("a9bac3"))
	stack.add_child(status_label)
	cancel_connection = Button.new()
	cancel_connection.text = "Cancel connection"
	cancel_connection.pressed.connect(func(): _leave_game("Connection cancelled."))
	stack.add_child(cancel_connection)
	cancel_connection.hide()

	status_label.custom_minimum_size.y=46

func _direct_settings(stack:VBoxContainer)->void:
	network_options=Button.new()
	network_options.text="Network settings    +    Address and port"
	network_options.toggle_mode=true
	network_options.flat=true
	network_options.add_theme_font_size_override("font_size",13)
	network_options.modulate=FortInterface.GOLD
	stack.add_child(network_options)
	address_edit = LineEdit.new()
	address_edit.placeholder_text = "Host IP or IP:port (LAN / public)"
	if "--fort-test" in OS.get_cmdline_user_args(): address_edit.text = "127.0.0.1"
	var endpoint := HBoxContainer.new()
	stack.add_child(endpoint)
	address_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	endpoint.add_child(address_edit)
	port_edit = SpinBox.new()
	port_edit.update_on_text_changed = true
	port_edit.min_value = 1; port_edit.max_value = 65535; port_edit.value = GameData.network_port()
	port_edit.prefix = "UDP "
	port_edit.custom_minimum_size.x = 145
	endpoint.add_child(port_edit)
	internet_toggle = CheckBox.new()
	internet_toggle.text = "Internet hosting: request router UDP mapping (UPnP)"
	internet_toggle.add_theme_font_size_override("font_size", 12)
	internet_toggle.button_pressed = false
	internet_toggle.tooltip_text = "When hosting, asks your router to forward only the selected UDP port. Removes the mapping on normal exit. Does not change Windows Firewall. Uncheck for LAN-only / manual forwarding."
	stack.add_child(internet_toggle)
	endpoint.hide()
	internet_toggle.hide()
	network_options.toggled.connect(func(on:bool):
		network_options.text="Network settings    −    Hide" if on else "Network settings    +    Address and port"
		endpoint.visible=on
		internet_toggle.visible=on)

func _menu_layer(shader:Shader)->void:
	var layer:=ColorRect.new()
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var material:=ShaderMaterial.new();material.shader=shader;layer.material=material
	menu.add_child(layer)

func _draw_crest(node:Control,with_frame:=true)->void:
	var brass:=Color("#ae7640")
	var gilt:=Color("#ffcf75")
	var glass:=Color("#156273")
	var ink:=Color("#0c1f33")
	# A triple-towered crown above the same cut stone set into the keep.
	var badge:=PackedVector2Array([Vector2(-39,-29),Vector2(0,-38),Vector2(39,-29),Vector2(34,15),Vector2(0,48),Vector2(-34,15)])
	for i in 4:
		node.draw_colored_polygon(badge,[brass,gilt,ink,Color("#173c4c")][i])
		for k in badge.size():badge[k]*=[.953,.93,.86,.91][i]
	for side in [-1,1]:
		var wing:=PackedVector2Array()
		for point in [Vector2(0,40),Vector2(29,11),Vector2(30,-13),Vector2(18,-4),Vector2(15,19)]:
			wing.append(point*Vector2(side,1))
		node.draw_colored_polygon(wing,glass)
		node.draw_polyline(wing,gilt,1.7,true)
		for k in 3:
			var p:=Vector2(side*(26-4*k),10+k*4)
			node.draw_line(p,p+Vector2(1*side,-10),brass,1.6,true)
	var crown:=PackedVector2Array([Vector2(-31,-37),Vector2(-14,-26),Vector2(0,-49),Vector2(14,-26),Vector2(31,-37),Vector2(25,-15),Vector2(0,-23),Vector2(-25,-15)])
	node.draw_colored_polygon(crown,gilt)
	node.draw_polyline(crown,brass,1.5,true)
	FortInterface.diamond(node,Vector2(0,-36),5,glass)
	for i in 3:
		var half:Vector2=Vector2(19,30)*[1.,.79,.61][i]
		var stone:=PackedVector2Array([Vector2(0,-half.y),Vector2(half.x,0),Vector2(0,half.y),Vector2(-half.x,0)])
		for j in stone.size():stone[j].y+=5
		node.draw_colored_polygon(stone,[gilt,ink,FortInterface.JADE][i])
	node.draw_colored_polygon(PackedVector2Array([Vector2(0,-13),Vector2(0,5),Vector2(-11,5)]),Color("#ddfffe"))
	node.draw_colored_polygon(PackedVector2Array([Vector2(0,23),Vector2(0,5),Vector2(11,5)]),Color("#2083a0"))
	if not with_frame:return
	var middle:=Vector2(166,76)
	for side in [-1.,1.]:
		var dx:=Vector2(side,0)
		node.draw_line(middle+dx*5,middle+dx*202,brass,1.1,true)
		node.draw_colored_polygon(PackedVector2Array([middle+dx*12,middle+dx*26+Vector2(0,4),middle+dx*74,middle+dx*26-Vector2(0,4)]),brass)
		FortInterface.diamond(node,middle+dx*202,3.9,gilt)
		FortInterface.diamond(node,middle+dx*26,5.,gilt)
	FortInterface.diamond(node,middle,10,FortInterface.JADE)
	for side in [-1,1]:
		var x:float=166.+207*side
		var rail:=Vector2(x,67)
		node.draw_line(rail,rail+Vector2(0,-142),Color("#b4864944"),1.)
		FortInterface.diamond(node,rail+Vector2(0,-78),4.9,gilt)

func _build_class_preview()->void:
	var container:=SubViewportContainer.new()
	container.size=Vector2(1280,720)
	container.stretch=true
	container.mouse_filter=Control.MOUSE_FILTER_IGNORE
	menu.add_child(container)
	var viewport:=SubViewport.new()
	viewport.size=Vector2i(1280,720)
	viewport.transparent_bg=true
	viewport.own_world_3d=true
	container.add_child(viewport)
	preview_holder=Node3D.new()
	viewport.add_child(preview_holder)
	var camera:=Camera3D.new()
	var framing:=Vector3(-.974,.036,.623)
	camera.position=Vector3(2.3,1.42,3.6)+framing
	preview_holder.add_child(camera)
	camera.look_at(Vector3(0,.67,0)+framing)
	camera.fov=37
	camera.current=true
	var env:=WorldEnvironment.new()
	var settings:=Environment.new()
	settings.background_mode=Environment.BG_COLOR
	settings.background_color=Color("#192a2d")
	settings.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	settings.ambient_light_color=Color("#9fbccc")
	settings.ambient_light_energy=0.42
	env.environment=settings
	preview_holder.add_child(env)
	var light:=DirectionalLight3D.new()
	light.rotation_degrees=Vector3(-40,32,0)
	light.light_color=Color("#ffe2b3")
	light.light_energy=0.79
	light.shadow_enabled=true
	preview_holder.add_child(light)
	var edge:=OmniLight3D.new()
	edge.position=Vector3(.6,2.7,-1.6);edge.omni_range=5;edge.light_energy=6;edge.light_color=Color("#85d9ee")
	preview_holder.add_child(edge)
	var glow:=OmniLight3D.new()
	glow.position=Vector3(-1.42,1.74,.44)
	glow.light_energy=4.9
	glow.omni_range=4.65
	glow.light_color=Color("#ff9637")
	preview_holder.add_child(glow)
	viewport.msaa_3d=Viewport.MSAA_2X
	_replace_preview_dwarf()

func _turn_character(event:InputEvent)->void:
	if not is_instance_valid(preview_dwarf):return
	if event is InputEventMouseMotion and event.button_mask&MOUSE_BUTTON_MASK_LEFT:
		preview_dwarf.rotate_y(event.relative.x*.013)
	elif event is InputEventMouseButton and event.double_click:
		preview_dwarf.rotation.y=0.

func _replace_preview_dwarf()->void:
	if not is_instance_valid(preview_holder):return
	if is_instance_valid(preview_dwarf):
		preview_holder.remove_child(preview_dwarf)
		preview_dwarf.queue_free()
	preview_dwarf=FortArt.dwarf(selected_class)
	preview_holder.add_child(preview_dwarf)
	FortArt.tint_dwarf(preview_dwarf,selected_class)
	var anim:=FortPlayer.find_animation(preview_dwarf)
	if anim:
		anim.get_animation("Idle").loop_mode=Animation.LOOP_LINEAR
		anim.play("Idle")

func _button(label:String, color:Color) -> Button:
	var button := Button.new()
	button.text = label
	button.custom_minimum_size = Vector2(0, 52)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	FortInterface.action(button)
	if color==Color("755348"):
		button.add_theme_stylebox_override("normal",FortInterface.plate(Color("#382d2a"),Color("#936654")))
	button.add_theme_font_size_override("font_size", 16)
	button.add_theme_font_override("font",FortInterface.face())
	return button

func _on_class_selected(index:int) -> void:
	selected_class = index
	var data := GameData.class_data(index)
	hero_name.text=data.name
	if hero_name.has_meta("refraction"):
		(hero_name.get_meta("refraction") as Tween).kill()
	var tween:=hero_name.create_tween()
	hero_name.set_meta("refraction",tween)
	tween.tween_property(hero_name,"self_modulate",Color.WHITE,.34).from(Color(1.36,1.22,1.17,.61)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	class_description.text = "%s     ·     %02d of %02d\n%s" % [data.ability,index+1,GameData.CLASSES.size(),data.desc]
	class_description.add_theme_color_override("font_color",FortInterface.PAPER)
	_replace_preview_dwarf()

## Play solo from the title screen: the same curtain a crew gets, so the land is built, the raid's
## models are ready and nothing freezes in the first minute.
func _enter_solo()->void:
	if is_instance_valid(world) or lobby_active or connecting or is_instance_valid(entry):return
	internet.stop()
	multiplayer.multiplayer_peer=OfflineMultiplayerPeer.new()
	player_info={1:{"name":_safe_name(),"class":selected_class,"ready":true}}
	lobby_active=true
	await _launch_from_lobby()

## The same game at once, without a curtain. Used by the tests.
func _solo()->void:
	if is_instance_valid(world) or lobby_active or connecting:return
	internet.stop()
	multiplayer.multiplayer_peer=OfflineMultiplayerPeer.new()
	player_info={1:{"name":_safe_name(),"class":selected_class,"ready":true}}
	lobby_active=true
	_start_match()

func _open_room(action:String,invite:="")->void:
	if is_instance_valid(world) or lobby_active or connecting or returning_to_menu:return
	if not relay.connected():
		status_label.text=relay.OFFLINE
		pending_save={}
		return
	connecting=true
	connection_deadline=0
	connection_buttons.hide();cancel_connection.show();room_code.hide()
	status_label.text="Creating a private Buildcade room…" if action=="create" else "Connecting to the Buildcade room…"
	var reason:String=await relay.open_room(action,invite)
	if not is_inside_tree() or not connecting or returning_to_menu:return
	connecting=false
	if reason!="":
		pending_save={}
		cancel_connection.hide();connection_buttons.show();room_code.show()
		status_label.text=reason
		return
	session_port=relay.port
	if relay.role=="host":_start_host()
	else:_start_client(relay.LOOPBACK)

func _relay_lost()->void:
	if is_instance_valid(invites):invites.queue_free()
	if is_instance_valid(world) and multiplayer.is_server():
		# Keep the host's expedition alive so it can be saved normally.
		relay.leave()
		world.show_toast("Buildcade disconnected. Save and exit, then reopen Fort to host again.",10.)
	else:_leave_game(relay.LOST)

func _host() -> void:
	if is_instance_valid(world) or lobby_active or connecting:return
	if relay.edition:
		_open_room("create")
		return
	session_port = int(port_edit.value)
	_start_host()

func _start_host()->void:
	var peer := ENetMultiplayerPeer.new()
	peer.set_bind_ip(relay.LOOPBACK if relay.edition else "*")
	var error := peer.create_server(session_port, GameData.MAX_PLAYERS - 1)
	if error != OK:
		pending_save={}
		if relay.edition:
			_leave_game("Could not start the room. Close other copies of Fort and try hosting again.")
			return
		status_label.text = "Could not host on UDP %d: %s. Try another port." % [session_port, error_string(error)]
		return
	multiplayer.multiplayer_peer = peer
	player_info = {1:{"name":_safe_name(), "class":selected_class, "ready":true}}
	lobby_active = true
	transport_connected = false
	if relay.edition:
		invites=InvitePanel.new()
		add_child(invites)
	_show_lobby()
	if relay.edition:return
	if internet_toggle.button_pressed: internet.start(session_port)
	else: internet.stop()
	print("FORT_NET listening UDP ", session_port, " build ", BUILD_VERSION)

static func parse_endpoint(text: String, fallback_port: int) -> Dictionary:
	var address := text.strip_edges()
	var port := fallback_port
	if address.begins_with("["):
		var closing := address.find("]")
		if closing < 0: return {}
		var suffix := address.substr(closing + 1)
		if not suffix.is_empty():
			if not suffix.begins_with(":") or not suffix.substr(1).is_valid_int(): return {}
			port = int(suffix.substr(1))
		address = address.substr(1, closing - 1)
	elif address.count(":") == 1:
		var parts := address.split(":")
		if not parts[1].is_valid_int(): return {}
		port = int(parts[1]); address = parts[0]
	if not address.is_valid_ip_address() or port < 1 or port > 65535: return {}
	return {"address": address, "port": port}

func _join_room_code(value:String)->void:
	if not relay.connected():status_label.text=relay.OFFLINE;return
	var invite:=value.strip_edges().to_upper()
	if invite.length()==11 and invite[5] in [" ","-"]:
		invite=invite.erase(5,1)
	if invite.length()!=10 or invite[0] in ["+","-"] or not invite.is_valid_hex_number(false):
		status_label.text="Copy the host’s 10-character room code, or type it here and press Enter."
		room_code.grab_focus()
		return
	_open_room("join",invite)

func _join() -> void:
	if is_instance_valid(world) or lobby_active or connecting:return
	if relay.edition:
		_join_room_code(room_code.text)
		return
	var endpoint := parse_endpoint(address_edit.text, int(port_edit.value))
	if endpoint.is_empty():
		status_label.text = "Enter a valid host IP or IP:port. Use [IPv6]:port for IPv6, and 127.0.0.1 only on this PC."
		return
	var address: String = endpoint.address
	session_port = int(endpoint.port)
	address_edit.text = address; port_edit.value = session_port
	_start_client(address)

func _start_client(address:String)->void:
	var peer := ENetMultiplayerPeer.new()
	if relay.edition:peer.set_bind_ip(relay.LOOPBACK)
	var error := peer.create_client(address, session_port)
	if error != OK:
		if relay.edition:_leave_game(relay.LOST);return
		status_label.text = "Could not start connection: %s" % error_string(error)
		return
	multiplayer.multiplayer_peer = peer
	connecting = true
	transport_connected = false
	connection_deadline = Time.get_ticks_msec() + 15000
	connection_buttons.hide(); cancel_connection.show()
	if relay.edition:
		status_label.text="Joining through Buildcade… Keep the launcher open."
		return
	status_label.text = "Contacting %s : UDP %d (15s timeout)...\nHost must be in a lobby or game running Fort %s." % [address, session_port, BUILD_VERSION]
	print("FORT_NET contacting ", address, " UDP ", session_port, " build ", BUILD_VERSION)

func lan_endpoints() -> PackedStringArray:
	var addresses := PackedStringArray()
	var preferred := PackedStringArray()
	for adapter in IP.get_local_interfaces():
		for address in adapter.addresses:
			if ":" in address or address.begins_with("127.") or address.begins_with("169.254."):continue
			var entry := "%s  —  %s" % [address, adapter.friendly]
			if adapter.friendly in ["Ethernet","Wi-Fi","WiFi"]:preferred.append(entry)
			else:addresses.append(entry)
	preferred.append_array(addresses)
	return preferred

func _show_lobby() -> void:
	if is_instance_valid(lobby): lobby.queue_free()
	entry_screen.hide()
	lobby = PanelContainer.new()
	lobby.position = Vector2(60,180); lobby.size = Vector2(1160,514)
	FortInterface.panel(lobby,18)
	menu.add_child(lobby)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 4); lobby.add_child(stack)
	var title := Label.new(); title.text = "CREW LOBBY  /  FORT " + BUILD_VERSION; FortInterface.heading(title,24); stack.add_child(title)
	var address := Label.new()
	address.add_theme_font_size_override("font_size",15)
	if relay.edition:
		address.text="Buildcade room  ·  Invite a friend or share the code below." if multiplayer.is_server() else "Connected through Buildcade  ·  Ready up when you’re set."
	elif multiplayer.is_server():
		address.text = "UDP %d   ·   Share your local address with players on the same network. For internet play, use the public address." % session_port
		if lan_endpoints().is_empty():address.text += "\nNo LAN IPv4 address found. Check your network connection."
	else: address.text = "CONNECTED TO %s  /  UDP %d\nChoose Ready. The host starts when the crew is ready." % [address_edit.text, session_port]
	stack.add_child(address)
	if relay.edition and multiplayer.is_server():
		var invite_row:=HBoxContainer.new()
		stack.add_child(invite_row)
		var invite:=Label.new()
		invite.text="ROOM CODE    "+relay.code
		invite.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		FortInterface.heading(invite,22)
		invite_row.add_child(invite)
		var copy_code:=Button.new()
		copy_code.text="COPY CODE"
		copy_code.pressed.connect(func():
			DisplayServer.clipboard_set(relay.code)
			copy_code.text="COPIED")
		invite_row.add_child(copy_code)
		invites.add_button(invite_row)
	elif not relay.edition and multiplayer.is_server() and not lan_endpoints().is_empty():
		var address_row := HBoxContainer.new();stack.add_child(address_row)
		var picker := OptionButton.new();picker.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		for entry in lan_endpoints():picker.add_item(entry)
		address_row.add_child(picker)
		var copy := Button.new();copy.text="COPY IP";address_row.add_child(copy)
		copy.pressed.connect(func():DisplayServer.clipboard_set(picker.get_item_text(picker.selected).get_slice("  —  ",0)))
	internet_label = null; public_copy = null
	if not relay.edition and multiplayer.is_server():
		var internet_row := HBoxContainer.new(); stack.add_child(internet_row)
		internet_label = Label.new()
		internet_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		internet_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		internet_label.add_theme_font_size_override("font_size", 13)
		internet_row.add_child(internet_label)
		public_copy = Button.new(); public_copy.text = "COPY PUBLIC IP"
		public_copy.pressed.connect(func():
			if FortInternet.public_ipv4(internet.external_address): DisplayServer.clipboard_set(internet.external_address))
		internet_row.add_child(public_copy)
		var retry := Button.new(); retry.text = "RETRY UPnP"
		retry.tooltip_text = "Ask the router again to map this UDP port for internet hosting."
		retry.pressed.connect(func(): internet.start(session_port))
		internet_row.add_child(retry)
		_refresh_internet()
	lobby_roster = GridContainer.new();lobby_roster.columns=2;lobby_roster.add_theme_constant_override("h_separation",20);lobby_roster.add_theme_constant_override("v_separation",4);stack.add_child(lobby_roster)
	var note := Label.new()
	note.text = "Allow THIS Fort.exe in Windows Firewall. Router mapping does not bypass the firewall.\nPublic-IP tests need a player on another internet connection. No relay / CGNAT bypass."
	if relay.edition:note.text="Keep Buildcade open while playing. The host starts when everyone is ready."
	if recovered_save and not pending_save.is_empty():note.text+="\nRecovered the previous backup checkpoint."
	note.add_theme_font_size_override("font_size",13); note.modulate = FortInterface.MUTED; stack.add_child(note)
	var row := HBoxContainer.new(); stack.add_child(row)
	lobby_action = _button("", Color("337b83")); row.add_child(lobby_action)
	FortInterface.action(lobby_action,true)
	lobby_action.pressed.connect(_launch_from_lobby)
	var leave := _button("LEAVE LOBBY", Color("755348")); row.add_child(leave)
	leave.pressed.connect(func(): _leave_game("Left the lobby."))
	_refresh_lobby()

func _refresh_internet() -> void:
	if relay.edition:return
	if is_instance_valid(internet_label): internet_label.text = internet.status
	if is_instance_valid(public_copy): public_copy.disabled = not FortInternet.public_ipv4(internet.external_address)
	print("FORT_NET router: ", internet.status)

func _refresh_lobby() -> void:
	if not is_instance_valid(lobby_roster):return
	for child in lobby_roster.get_children():lobby_roster.remove_child(child);child.queue_free()
	for i in GameData.MAX_PLAYERS:
		var label := Label.new();label.custom_minimum_size=Vector2(525,42);label.add_theme_font_size_override("font_size",14)
		if i < player_info.size():
			var id: int = player_info.keys()[i]
			var info: Dictionary = player_info[id]
			label.text = "%02d   %s%s   /   %s\n       %s" % [int(info["class"])+1, info.name, " (HOST)" if id==1 else "", "READY" if info.get("ready",false) else "PREPARING",GameData.class_data(info["class"]).name]
			label.add_theme_color_override("font_color",FortInterface.JADE if info.get("ready",false) else FortInterface.GOLD)
			label.add_theme_stylebox_override("normal",FortInterface.plate(Color("#18383d"),Color("#366365")))
		else: label.text = "%02d   Waiting for a dwarf…" % (i+1); label.modulate = FortInterface.MUTED
		label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		label.clip_text=true
		label.text="  "+label.text
		lobby_roster.add_child(label)
	if multiplayer.is_server():
		lobby_action.text = "START EXPEDITION (%d / %d)" % [player_info.size(),GameData.MAX_PLAYERS]
		if not pending_save.is_empty():lobby_action.text="RESUME DAY %d (%d / %d)"%[int(pending_save.world.wave)+ (0 if pending_save.world.night else 1),player_info.size(),GameData.MAX_PLAYERS]
		lobby_action.disabled = not _crew_ready()
	else:
		lobby_action.text = "NOT READY" if player_info.get(multiplayer.get_unique_id(),{}).get("ready",false) else "READY UP"

func _crew_ready() -> bool:
	if player_info.is_empty():return false
	for info in player_info.values():
		if not info.get("ready",false):return false
	return true

func _lobby_pressed() -> void:
	if multiplayer.is_server():_start_match()
	else: set_lobby_ready.rpc_id(1, not player_info.get(multiplayer.get_unique_id(),{}).get("ready",false))

func _launch_from_lobby()->void:
	if not multiplayer.is_server():
		_lobby_pressed()
		return
	if not lobby_active or not _crew_ready() or is_instance_valid(entry):return
	lobby_active=false
	entry_seed=int(pending_save.world.expedition.seed) if not pending_save.is_empty() else randi()
	entry_tier=int(pending_save.world.hearth_level) if not pending_save.is_empty() else 1
	for id in player_info:
		if id!=1:begin_remote.rpc_id(id,player_info,entry_seed,entry_tier,session)
	await _raise()

## The host's side of the curtain: build the land, unpack `pending_save`, let everyone in.
func _raise()->bool:
	if not await _stage_world(entry_seed,1):return false
	_install_stage()
	_start_party(false)
	for peer_id in waiting.keys():_send_arrival(peer_id)
	waiting.clear()
	_reveal()
	return true

func _stage_world(seed_value:int,tier:int)->bool:
	entry=FortEntry.new()
	var ticket:=entry
	add_child(entry)
	entry.cancelled.connect(_leave_game.bind("Left the expedition."))
	if is_instance_valid(menu):menu.hide()
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	staging=WorldScript.new()
	staging.name="World";staging.initial_seed=seed_value;staging.staged=true
	staging.process_mode=Node.PROCESS_MODE_DISABLED
	add_child(staging)
	# Leave the network pump and UI running between real milestones. The
	# partial world cannot simulate, consume input or accept a live snapshot.
	var stages:=["Lighting the beacon","Raising the keep","Planting the forest","Opening the roads","Waking the villages","Preparing your gear","Finding the horizon"]
	for i in stages.size():
		ticket.set_status(stages[i],[.04,.24,.32,.40,.49,.57,.65][i])
		await get_tree().process_frame
		if not is_instance_valid(ticket) or entry!=ticket:return false
		staging.build_stage(i)
		if i==0:
			FortGround.begin_build(staging)
			var n:=FortGround.GRID*FortGround.GRID
			var radius:=FortGround._wanted(staging)
			var budget:=Time.get_ticks_msec()+10
			for ci in n:
				if not FortGround.headless:FortGround._make_coarse(ci)
				if FortGround._inside(ci,radius):FortGround._make_fine(ci)
				if Time.get_ticks_msec()>=budget:
					ticket.set_status("Carving the valley",.05+.18*ci/n)
					await get_tree().process_frame
					if not is_instance_valid(ticket) or entry!=ticket:return false
					budget=Time.get_ticks_msec()+10
			FortGround.finish_build(staging)
		if i==3 and staging.entry_meadow:
			var budget:=Time.get_ticks_msec()+10
			while staging.entry_meadow.plant_next():
				if Time.get_ticks_msec()>=budget:
					await get_tree().process_frame
					if not is_instance_valid(ticket) or entry!=ticket:return false
					budget=Time.get_ticks_msec()+10
	for level in range(2,tier+1):
		ticket.set_status("Opening Hearth %d"%level,.67+.12*(level-1)/tier)
		await get_tree().process_frame
		if not is_instance_valid(ticket) or entry!=ticket:return false
		staging.set_hearth_level(level)
	ticket.set_status("Assembling the crew",.81)
	for id in player_info.keys():
		if multiplayer.is_server():break
		await get_tree().process_frame
		if not is_instance_valid(ticket) or entry!=ticket:return false
		if player_info.has(id):
			staging.add_network_player(id,player_info[id])
			Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	ticket.set_status("Scouting the enemy",.86)
	await FortWarmup.run(staging)
	if not is_instance_valid(ticket) or entry!=ticket:return false
	ticket.set_status("Restoring the expedition" if multiplayer.is_server() else "Syncing with the host",.90)
	await get_tree().process_frame
	return is_instance_valid(ticket) and entry==ticket

func _install_stage()->void:
	world=staging;staging=null
	world.return_to_menu.connect(_leave_game)

func _reveal()->void:
	last_entry_ms=Time.get_ticks_msec()-entry.started
	world.process_mode=Node.PROCESS_MODE_INHERIT
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	if not multiplayer.is_server():
		entry.opened.connect(_entered.bind(world.get_instance_id()))
	entry.reveal()
	last_entry_steps=entry.history.duplicate()
	entry=null

func _entered(instance:int)->void:
	if is_instance_valid(world) and world.get_instance_id()==instance and not multiplayer.is_server():
		confirm_entry.rpc_id(1)

@rpc("any_peer","call_remote","reliable")
func confirm_entry()->void:
	var id:=multiplayer.get_remote_sender_id()
	if multiplayer.is_server() and ready_peers.has(id):ready_peers[id]=true

@rpc("any_peer", "call_remote", "reliable")
func set_lobby_ready(value: bool) -> void:
	if not multiplayer.is_server() or not lobby_active:return
	var id := multiplayer.get_remote_sender_id()
	if not player_info.has(id):return
	player_info[id].ready = value
	_sync_lobby()

func _sync_lobby() -> void:
	_refresh_lobby()
	for id in player_info:
		if id != 1: receive_lobby.rpc_id(id, player_info)

@rpc("authority", "call_remote", "reliable")
func receive_lobby(roster: Dictionary) -> void:
	connecting = false
	player_info = roster
	if not lobby_active:
		lobby_active = true; _show_lobby()
	else:_refresh_lobby()

func _start_match() -> void:
	if not multiplayer.is_server() or not lobby_active or not _crew_ready() or is_instance_valid(world):return
	lobby_active = false
	var resuming:=not pending_save.is_empty()
	_start_world(int(pending_save.world.expedition.seed) if resuming else -1)
	_start_party(true)

func _start_party(invite:bool)->void:
	var resuming:=not pending_save.is_empty()
	if resuming:FortSave.restore(world,pending_save);pending_save={}
	world.add_network_player(1, player_info[1])
	# A registration reserves the class. Only _send_arrival creates its
	# dwarf, once that peer has finished loading the terrain.
	for id in player_info:
		if id == 1:continue
		if invite:begin_remote.rpc_id(id,player_info,world.expedition.seed_value,world.hearth_level,session)
	if not resuming:world.configure_opening_day(player_info.size())
	if not resuming and not "--fort-test" in OS.get_cmdline_user_args():world.pieces.starter()
	world.retry.keep()

func _safe_name() -> String:
	var value := name_edit.text.strip_edges().left(18)
	return value if not value.is_empty() else "Nameless Dwarf"

func _on_connected() -> void:
	transport_connected = true
	connection_deadline = Time.get_ticks_msec() + 15000
	status_label.text = "Host reached. Waiting for Fort %s lobby registration..." % BUILD_VERSION
	print("FORT_NET transport connected; registering lobby")
	register_player.rpc_id(1, _safe_name(), selected_class)

func _on_peer_connected(_peer_id:int) -> void:
	pass

@rpc("any_peer", "call_remote", "reliable")
func register_player(display_name:String, class_id:int) -> void:
	if not multiplayer.is_server(): return
	var peer_id := multiplayer.get_remote_sender_id()
	if player_info.has(peer_id):return
	if player_info.size() >= GameData.MAX_PLAYERS:
		connection_rejected.rpc_id(peer_id)
		return
	var taken:Array=[]
	class_id = clampi(class_id,0,GameData.MAX_PLAYERS-1)
	for info in player_info.values():taken.append(int(info["class"]))
	if class_id in taken:
		for candidate in GameData.MAX_PLAYERS:
			if candidate not in taken:class_id=candidate;break
	var info := {"name":display_name.strip_edges().left(18), "class":class_id, "ready":false}
	if info.name.is_empty():info.name = "Nameless Dwarf"
	player_info[peer_id] = info
	if is_instance_valid(world):
		begin_remote.rpc_id(peer_id,player_info,world.expedition.seed_value,world.hearth_level,session)
	elif is_instance_valid(staging):
		begin_remote.rpc_id(peer_id,player_info,entry_seed,entry_tier,session)
	else:_sync_lobby()

@rpc("any_peer","call_remote","reliable")
func client_world_ready(run:=0)->void:
	if not multiplayer.is_server() or run!=session:return
	var peer_id:=multiplayer.get_remote_sender_id()
	if is_instance_valid(staging):waiting[peer_id]=true
	else:_send_arrival(peer_id)

func _send_arrival(peer_id:int)->void:
	if not is_instance_valid(world) or not player_info.has(peer_id) or ready_peers.has(peer_id):return
	world.prepare_network_player(peer_id,player_info[peer_id])
	for other_id in _connected_ready():
		deliver_world.rpc_id(other_id,"recv_player",[peer_id,player_info[peer_id]])
	var p:FortPlayer=world.players[peer_id]
	var state:Dictionary=world.full_state()
	# Do not show a concurrently loading guest at the default spawn point.
	state.roster={}
	for id in state.players:
		if player_info.has(id):state.roster[id]=player_info[id]
	state.sequence=snapshot_sequence
	state.view={"yaw":p.look_yaw,"pitch":p.look_pitch,"fuel":p.fuel}
	p.invulnerable=maxf(p.invulnerable,4.)
	var bytes:=var_to_bytes(state)
	enter_world.rpc_id(peer_id,bytes.compress(FileAccess.COMPRESSION_ZSTD),bytes.size())
	# Deliver world events immediately. Wait for the first rendered frames
	# before measuring ping so shader compilation isn't counted as latency.
	ready_peers[peer_id]=false

@rpc("authority","call_remote","reliable")
func enter_world(packet:PackedByteArray,length:int)->void:
	if not is_instance_valid(staging):return
	var bytes:=packet.decompress(length,FileAccess.COMPRESSION_ZSTD) if length>0 and length<=FortSave.LIMIT else PackedByteArray()
	var state:Variant=bytes_to_var(bytes) if bytes.size()==length and length>0 else null
	if not state is Dictionary or not state.get("players",{}).has(multiplayer.get_unique_id()):
		_leave_game("Could not sync the expedition. Rejoin with the same version of Fort.")
		return
	player_info=state.roster
	for id in staging.players.keys():
		if not player_info.has(id):staging.recv_remove_player(id)
	for id in player_info:
		staging.add_network_player(id,player_info[id])
		if state.players.has(id):staging.players[id].warp=state.players[id].get("warp",0)
	snapshots.advance(state.sequence)
	staging.recv_full(state)
	staging.retry.greet()
	var p:=staging.local_player()
	var spawn:Dictionary=state.players[p.peer_id]
	p.position=spawn.pos;p.target_position=p.position;p.visual_root.rotation.y=spawn.yaw
	p.look_yaw=state.view.yaw;p.look_pitch=state.view.pitch;p.fuel=state.view.fuel
	_install_stage()
	_reveal()

@rpc("authority", "call_remote", "reliable")
func begin_remote(roster:Dictionary,seed_value:int,tier:int,run:=0) -> void:
	if is_instance_valid(world) or is_instance_valid(entry) or returning_to_menu:return
	connecting = false; lobby_active = false
	player_info = roster
	# The terrain and sites are seeded during _ready, before the first full
	# snapshot. Joining a saved kingdom must use the host's seed from frame one.
	if await _stage_world(seed_value,tier):client_world_ready.rpc_id(1,run)

@rpc("authority","call_remote","reliable")
func connection_rejected()->void:
	_leave_game("That fort already has eight dwarves.")

# Restart in the same session. Discard defeated runtime objects before creating
# the new world, and require a fresh ready handshake before sending snapshots.
func retry_expedition()->void:
	if not multiplayer.is_server() or not is_instance_valid(world) or not world.ended:return
	var value:int=world.expedition.seed_value
	_call_crew(value,1)
	_restart(player_info,value)

## Everyone leaves the lost land together and loads the next one behind the curtain.
func _call_crew(value:int,tier:int)->void:
	session+=1
	ready_peers.clear();waiting.clear()
	for id in player_info:
		if id!=1:restart_remote.rpc_id(id,player_info,value,tier,session)

## Fort 57: back to the day before the lost night. The snapshot is unpacked exactly like a save, so
## nothing of the raid, its votes, dungeon runs or menus can follow, and every dwarf returns as it was.
func try_night_again()->void:
	if not multiplayer.is_server() or not is_instance_valid(world) or not world.ended or is_instance_valid(entry) or returning_to_menu:return
	var data:Dictionary=world.retry.rewind()
	if data.is_empty():return
	var autosave:bool=world.autosave_enabled
	entry_seed=int(data.world.expedition.seed);entry_tier=int(data.world.hearth_level)
	_call_crew(entry_seed,entry_tier)
	_discard_world()
	pending_save=data
	if not await _raise():return
	world.autosave_enabled=autosave
	world.retry.greet()

func _discard_world()->void:
	if is_instance_valid(world):
		remove_child(world);world.queue_free()
	world=null

@rpc("authority","call_remote","reliable")
func restart_remote(roster:Dictionary,value:int,tier:=1,run:=0)->void:
	if multiplayer.is_server():return
	_discard_world()
	if is_instance_valid(staging):remove_child(staging);staging.queue_free();staging=null
	if is_instance_valid(entry):entry.queue_free();entry=null
	begin_remote(roster,value,tier,run)

func _restart(roster:Dictionary,value:int)->void:
	_discard_world()
	player_info=roster
	_start_world(value)
	world.autosave_enabled=false
	if multiplayer.is_server():
		world.prepare_network_player(1,roster[1])
		world.configure_opening_day(roster.size())
		if not "--fort-test" in OS.get_cmdline_user_args():world.pieces.starter()
		world.retry.keep()
		world.show_toast("Same expedition, fresh start. Use a manual save to keep this run.",6)

func _start_world(value:=-1) -> void:
	if is_instance_valid(menu):
		menu.hide()
	world = WorldScript.new()
	world.name = "World"
	world.initial_seed=value
	add_child(world)
	world.return_to_menu.connect(_leave_game)

func _on_peer_disconnected(peer_id:int) -> void:
	probes.erase(peer_id);pings.erase(peer_id)
	waiting.erase(peer_id)
	ready_peers.erase(peer_id)
	player_info.erase(peer_id)
	if is_instance_valid(world): world.remove_network_player(peer_id)
	elif multiplayer.is_server() and lobby_active:_sync_lobby()

func _on_connection_failed() -> void:
	if relay.edition:
		_leave_game("The host didn’t respond. Keep Buildcade open, check both game versions and try joining again.")
		return
	var reason := "Host not reached on UDP %d. Check host router mapping, matching IP/port and this Fort.exe's firewall permission." % session_port
	if transport_connected:
		reason = "Host reached, but lobby registration timed out. Both PCs must run Fort %s. Check the host log for RPC errors." % BUILD_VERSION
	print("FORT_NET ", reason)
	_leave_game(reason)

func _on_server_disconnected() -> void:
	_leave_game(relay.LOST if relay.edition else "The host closed the fort.")

func _leave_game(reason:="Returned to title.") -> void:
	if returning_to_menu:return
	returning_to_menu=true
	pings.clear();probes.clear();probe_at=0
	snapshots=FortSnapshots.new();snapshot_sequence=0;session=0
	waiting.clear()
	if is_instance_valid(invites):invites.queue_free()
	if is_instance_valid(entry):entry.queue_free();entry=null
	if is_instance_valid(staging):staging.queue_free();staging=null
	if relay.edition:relay.leave()
	recovered_save=false
	pending_save={}
	if save_menu:save_menu.panel.hide()
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	connecting = false; lobby_active = false
	transport_connected = false
	internet.stop()
	var old_address := address_edit.text if is_instance_valid(address_edit) else ""
	player_info.clear()
	lobby = null; lobby_roster = null
	ready_peers.clear()
	if is_instance_valid(world):
		world.queue_free()
		world = null
	if multiplayer.multiplayer_peer:multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	# Finish disposing the old preview viewport before instantiating shared meshes again.
	if is_instance_valid(menu):menu.hide();menu.queue_free();menu=null
	await get_tree().process_frame
	if not is_inside_tree():return
	_build_menu()
	if not relay.edition:
		address_edit.text = old_address; port_edit.value = session_port
	status_label.text = reason
	returning_to_menu=false

func broadcast_world(method:String,args:Array)->void:
	if not multiplayer.is_server() or not is_instance_valid(world):return
	if method=="recv_full":args[0].sequence=snapshot_sequence
	if method=="recv_end" and args.size()==1:args=args+[world.director.report()]
	world.receive(method,args)
	for id in _connected_ready():deliver_world.rpc_id(id,method,args)

func broadcast_snapshot(state:Dictionary,packed:Array[PackedByteArray]=[])->void:
	var peers:=_connected_ready()
	if peers.is_empty():return
	for chunk in packed:
		for id in peers:deliver_swarm.rpc_id(id,chunk)
	var swarm:Dictionary=state.enemies
	var base:=state.duplicate()
	base.enemies={}
	var packet:=var_to_bytes(base).compress(FileAccess.COMPRESSION_GZIP)
	snapshot_sequence+=1
	var count:=ceili(float(packet.size())/FortSnapshots.PAYLOAD)
	for i in count:
		var part:=packet if count==1 else packet.slice(i*FortSnapshots.PAYLOAD,(i+1)*FortSnapshots.PAYLOAD)
		for id in peers:deliver_snapshot.rpc_id(id,snapshot_sequence,i,count,part)
	var batch:Dictionary={}
	for enemy_id in swarm:
		batch[enemy_id]=swarm[enemy_id]
		if batch.size()>=8:
			_send_enemy_batch(batch)
			batch={}
	if not batch.is_empty():_send_enemy_batch(batch)

func _send_enemy_batch(batch:Dictionary)->void:
	var packet:=var_to_bytes(batch).compress(FileAccess.COMPRESSION_GZIP)
	for id in _connected_ready():deliver_enemy_snapshot.rpc_id(id,packet)

func _connected_ready()->Array[int]:
	var result:Array[int]=[]
	if not multiplayer.multiplayer_peer is ENetMultiplayerPeer:return result
	var peer:ENetMultiplayerPeer=multiplayer.multiplayer_peer
	for id in ready_peers:
		if id not in multiplayer.get_peers():continue
		var remote:=peer.get_peer(int(id))
		if remote and remote.get_state()==ENetPacketPeer.STATE_CONNECTED:result.append(int(id))
	return result

@rpc("authority","call_remote","reliable")
func deliver_world(method:String,args:Array)->void:
	if method=="recv_full":snapshots.advance(args[0].get("sequence",0))
	if is_instance_valid(world):world.receive(method,args)

@rpc("authority","call_remote","unreliable",1)
func deliver_snapshot(sequence:int,index:int,total:int,part:PackedByteArray)->void:
	if not is_instance_valid(world):return
	var packet:=snapshots.collect(sequence,index,total,part)
	if packet.is_empty():return
	var state:Variant=bytes_to_var(packet.decompress_dynamic(262144,FileAccess.COMPRESSION_GZIP))
	if is_instance_valid(world) and state is Dictionary:world.recv_snapshot(state)

@rpc("authority","call_remote","unreliable",2)
func deliver_swarm(packet:PackedByteArray)->void:
	if is_instance_valid(world):world.recv_enemy_packet(packet)

@rpc("authority","call_remote","unreliable",2)
func deliver_enemy_snapshot(packet:PackedByteArray)->void:
	var state:Variant=bytes_to_var(packet.decompress_dynamic(65536,FileAccess.COMPRESSION_GZIP))
	if is_instance_valid(world) and state is Dictionary:world.recv_enemy_snapshot(state)

@rpc("any_peer","call_remote","reliable")
func submit_action(kind:String,data:Dictionary)->void:
	if multiplayer.is_server() and is_instance_valid(world):
		world.server_action(multiplayer.get_remote_sender_id(),kind,data)

var motion_timer:=0.
func _physics_process(delta:float)->void:
	if ready_peers.is_empty() or not is_instance_valid(world) or not world.is_processing() or world.ended:return
	motion_timer-=delta
	if motion_timer>0:return
	motion_timer=maxf(0.,motion_timer+1./30.)
	var packet:=FortMotion.pack(world.players,Time.get_ticks_msec())
	for id in _connected_ready():deliver_motion.rpc_id(id,packet)

@rpc("authority","call_remote","unreliable_ordered",3)
func deliver_motion(packet:PackedByteArray)->void:
	if is_instance_valid(world):FortMotion.receive(world.players,packet,Time.get_ticks_msec())

@rpc("any_peer","call_remote","unreliable_ordered",3)
func submit_movement(pos:Vector3,yaw:float,motion:Vector3,stamp:int,warp:int)->void:
	var id:=multiplayer.get_remote_sender_id()
	if multiplayer.is_server() and is_instance_valid(world) and ready_peers.has(id) and stamp>=0 and warp>=0:
		world.accept_movement(id,pos,yaw,motion,stamp,warp)

func send_personal_event(id:int,kind:String,data:Dictionary)->void:
	if ready_peers.has(id):personal_event.rpc_id(id,kind,data)

@rpc("authority","call_remote","reliable")
func personal_event(kind:String,data:Dictionary)->void:
	if not is_instance_valid(world):return
	if kind=="notice":world.show_toast(data.text)
	elif kind=="resume_dwarf" and world.local_player():
		world.local_player().look_yaw=data.yaw;world.local_player().look_pitch=data.pitch;world.local_player().fuel=data.fuel
	elif kind=="strike_denied" and world.local_player():world.local_player().corrected(data)
	elif kind=="dash" and world.local_player():world.local_player().dash_time=0.40
