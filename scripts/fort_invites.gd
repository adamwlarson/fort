extends CanvasLayer
## One panel per hosted room, shared by the lobby and the camp menu.
const Relay = preload("res://scripts/fort_buildcade.gd")
@onready var relay:Relay = get_node("/root/Buildcade")
var source:Button
var panel:PanelContainer
var rows:VBoxContainer
var message:Label
var refresh:Button
var back:Button
var count:Label
var actions:Dictionary = {}
var pending:Dictionary = {}
var sent:Dictionary = {}
var loading := false

func _ready()->void:
	layer=40
	hide()
	set_process(false)
	set_process_input(false)
	relay.room_members_changed.connect(_update_actions)

func add_button(parent:Container)->void:
	var button:=Button.new()
	button.name="InviteFriends"
	button.text="Invite friends"
	button.custom_minimum_size=Vector2(156,40)
	FortInterface.action(button,true)
	parent.add_child(button)
	button.pressed.connect(open.bind(button))
	relay.room_lost.connect(button.hide)

func open(button:Button)->void:
	if relay.role!="host" or not button.is_visible_in_tree():return
	source=button
	if not rows:_build()
	show()
	set_process(true)
	set_process_input(true)
	back.grab_focus()
	if pending.is_empty():_load_friends()

func close()->void:
	hide()
	set_process(false)
	set_process_input(false)
	if is_instance_valid(source) and source.is_visible_in_tree():source.grab_focus()

func _process(_delta:float)->void:
	if not is_instance_valid(source) or not source.is_visible_in_tree() or relay.role!="host":
		close()
		return
	var focus:=get_viewport().gui_get_focus_owner()
	if focus and not panel.is_ancestor_of(focus):back.grab_focus()

func _input(event:InputEvent)->void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()

func _build()->void:
	var shade:=ColorRect.new()
	shade.color=Color("#050d1fdc")
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.theme=FortInterface.theme()
	add_child(shade)
	panel=PanelContainer.new()
	shade.add_child(panel)
	_fit_panel()
	FortInterface.panel(panel,26)
	var stack:=VBoxContainer.new()
	stack.add_theme_constant_override("separation",12)
	panel.add_child(stack)
	var header:=HBoxContainer.new()
	stack.add_child(header)
	var title:=Label.new()
	title.text="Invite friends"
	title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	FortInterface.heading(title,28)
	header.add_child(title)
	count=Label.new()
	count.modulate=FortInterface.JADE
	header.add_child(count)
	refresh=Button.new()
	refresh.text="Refresh"
	refresh.pressed.connect(_load_friends)
	header.add_child(refresh)
	var scroll:=ScrollContainer.new()
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	scroll.follow_focus=true
	stack.add_child(scroll)
	rows=VBoxContainer.new()
	rows.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation",6)
	scroll.add_child(rows)
	message=Label.new()
	message.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	# The first reply can arrive before the first container layout. Give
	# wrapped text its column width so it never measures one letter per line.
	message.custom_minimum_size=Vector2(592,40)
	stack.add_child(message)
	var footer:=HBoxContainer.new()
	stack.add_child(footer)
	var copy:=Button.new()
	copy.text="Copy room code   ·   "+relay.code
	copy.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	copy.pressed.connect(func():
		DisplayServer.clipboard_set(relay.code)
		copy.text="Code copied   ·   "+relay.code)
	footer.add_child(copy)
	back=Button.new()
	back.text="Back   ·   Esc"
	back.custom_minimum_size=Vector2(154,40)
	back.pressed.connect(close)
	FortInterface.action(back)
	footer.add_child(back)
	back.focus_next=back.get_path_to(refresh)
	refresh.focus_previous=refresh.get_path_to(back)

func _fit_panel()->void:
	panel.size=Vector2(650,202+76*mini(4,actions.size()))
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER,Control.PRESET_MODE_KEEP_SIZE)

func _load_friends()->void:
	if loading or not pending.is_empty():return
	loading=true
	actions.clear()
	sent.clear()
	for child in rows.get_children():child.queue_free()
	_status("Finding your Buildcade friends…")
	_update_actions()
	var result:=await relay.friends()
	loading=false
	if result.has("error"):
		_status(result.error,FortInterface.WARNING)
	else:
		var friends:Array=result.friends.filter(func(f):return f is Dictionary and f.get("handle") is String)
		friends.sort_custom(func(a,b):return a.get("status","Away")!="Away" and b.get("status","Away")=="Away")
		for friend in friends:_add_friend(friend)
		if actions.is_empty():
			_status("No friends yet. Add each other in Buildcade or share the room code below.")
		else:_status("Choose Invite. Your friend can join directly from Buildcade.")
	_fit_panel()
	_update_actions()

func _status(text:String,tint:=FortInterface.MUTED)->void:
	message.text=text
	message.add_theme_color_override("font_color",tint)

func _add_friend(friend:Dictionary)->void:
	var id:=int(friend.get("id",0))
	if id<=0 or actions.has(id):return
	var handle:=str(friend.get("handle","")).strip_edges()
	var display:=str(friend.get("name","")).strip_edges()
	var status:=str(friend.get("status","Away"))
	var plate:=PanelContainer.new()
	var skin:=FortInterface.plate(Color("#132c3f"),Color("#366365"))
	skin.set_content_margin_all(10)
	plate.add_theme_stylebox_override("panel",skin)
	rows.add_child(plate)
	var row:=HBoxContainer.new()
	plate.add_child(row)
	var names:=VBoxContainer.new()
	names.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	row.add_child(names)
	var person:=Label.new()
	person.text="@"+handle if display.is_empty() or display==handle else display+"   @"+handle
	person.tooltip_text=person.text
	person.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	person.add_theme_font_size_override("font_size",17)
	names.add_child(person)
	var presence:=Label.new()
	presence.text=status
	presence.modulate=FortInterface.MUTED if status=="Away" else FortInterface.JADE
	presence.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	names.add_child(presence)
	var action:=Button.new()
	action.custom_minimum_size.x=125
	FortInterface.action(action)
	action.pressed.connect(_send.bind(id,handle))
	row.add_child(action)
	actions[id]=action
	if friend.get("invited",false):sent[id]=true

func _update_actions()->void:
	if not rows:return
	var full:=relay.members.size()>=relay.room_capacity
	count.text="Room full   " if full else "%d / %d in room   "%[relay.members.size(),relay.room_capacity]
	refresh.disabled=loading or not pending.is_empty()
	for id in actions:
		var action:Button=actions[id]
		if relay.members.has(id):action.text="In room"
		elif pending.has(id):action.text="Sending…"
		elif sent.has(id):action.text="Invited"
		elif full:action.text="Room full"
		else:action.text="Invite"
		action.disabled=full or relay.members.has(id) or pending.has(id) or sent.has(id)

func _send(id:int,handle:String)->void:
	if not visible or not actions.has(id) or actions[id].disabled:return
	pending[id]=true
	_status("Inviting @"+handle+"…")
	_update_actions()
	var error:=await relay.invite_friend(id)
	pending.erase(id)
	if error.is_empty():
		sent[id]=true
		_status("Invite sent to @"+handle+". They can join from Buildcade.",FortInterface.JADE)
	else:_status(error,FortInterface.WARNING)
	_update_actions()
