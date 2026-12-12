class_name FortCastlePlanner
extends PanelContainer

var menu:FortCastleMenu
var floors:OptionButton
var map:Control
var caption:Label
var support:Button
var cells:Dictionary={}
var regions:Dictionary={}
var floor_index:=0
var selected:=""
var required:=""
var marker:Label3D
var zoom:=1.0
var expanded:=false
var pan:=Vector2.ZERO
const Blueprint:=preload("res://scripts/fort_blueprint.gd")
var hovered:=""

func _ready()->void:
	name="CastleFloorPlan";position=Vector2(665,346);size=Vector2(600,352);theme=FortInterface.theme()
	FortInterface.panel(self,17)
	var stack:=VBoxContainer.new();add_child(stack)
	var row:=HBoxContainer.new();stack.add_child(row)
	floors=OptionButton.new();floors.size_flags_horizontal=Control.SIZE_EXPAND_FILL;row.add_child(floors)
	for i in 8:floors.add_item("STOREY %d%s"%[i+1," / GROUND" if i==0 else ""])
	floors.item_selected.connect(func(i):floor_index=i;zoom=1;pan=Vector2.ZERO;refresh())
	var locate:=Button.new();locate.text="Your sign";row.add_child(locate);locate.pressed.connect(func():select_room(menu.anchor))
	var expand:=Button.new();expand.text="Expand map";row.add_child(expand)
	expand.pressed.connect(func():
		expanded=not expanded
		expand.text="Shrink map" if expanded else "Expand map"
		position.y=112 if expanded else 346
		map.custom_minimum_size.y=355 if expanded else 126
		size.y=590 if expanded else 352
		refresh())
	map=Control.new();map.custom_minimum_size=Vector2(560,126);map.clip_contents=true;map.mouse_filter=Control.MOUSE_FILTER_STOP;stack.add_child(map)
	map.mouse_exited.connect(func():hovered="";map.queue_redraw())
	map.draw.connect(draw_map);map.gui_input.connect(map_input)
	var legend:=Label.new();legend.text="Green + to build     ·     Red lock     ·     Gold project     ·     Scroll to zoom, middle-drag to pan";legend.add_theme_font_size_override("font_size",12);stack.add_child(legend)
	caption=Label.new();caption.custom_minimum_size=Vector2(550,48);caption.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;caption.max_lines_visible=3;caption.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS;caption.add_theme_font_size_override("font_size",13);stack.add_child(caption)
	support=Button.new();support.text="SHOW REQUIRED SUPPORT BELOW";stack.add_child(support);support.pressed.connect(show_support)
	var locate_sign:=Button.new();locate_sign.text="MARK SELECTED ROOM'S SIGN & RETURN TO PLAY";stack.add_child(locate_sign);locate_sign.pressed.connect(mark_sign)

func room_key(x:int,z:int)->String:return FortCastle.key(x,z,floor_index)
func refresh()->void:
	if not is_instance_valid(map):return
	floors.select(floor_index);cells.clear();regions.clear()
	var castle:=menu.castle;var kind:String=FortCastle.TYPES.keys()[menu.kinds.selected]
	for key in castle.rooms:
		var room:Dictionary=castle.rooms[key]
		if int(room.floor)==floor_index:cells[key]={"room":true,"data":room,"status":"project" if room.task!="" or not room.complete else "finished","from":key}
	for source in castle.rooms:
		for option in castle.candidates(source):
			if int(option.floor)!=floor_index:continue
			var reason:=castle.plan_reason(source,option,kind)
			if cells.has(option.key) and cells[option.key].get("reason","")=="":continue
			cells[option.key]={"room":false,"data":option,"status":"ready" if reason=="" else "locked","from":source,"reason":reason}
	# Show the full footprint, including rooms on other floors as faint context.
	for room in castle.rooms.values():
		var key:=room_key(room.x,room.z)
		if not cells.has(key):cells[key]={"room":false,"data":{"x":room.x,"z":room.z,"floor":floor_index},"status":"context","from":"","reason":"No connection on this floor. Start upstairs from a finished stairwell below."}
	if required!="" and not cells.has(required):
		var xyz:=required.split(":")
		if int(xyz[2])==floor_index:cells[required]={"room":false,"data":{"x":int(xyz[0]),"z":int(xyz[1]),"floor":floor_index},"status":"context","from":"","reason":"A supporting room is needed here. Expand toward this cell from a connected room on this floor."}
	caption.text="Select a room or an expansion site.\nIvory marks the selection. Gold marks your sign."
	if selected!="" and cells.has(selected):
		var cell:Dictionary=cells[selected]
		caption.text=("%s / grid (%d, %d)"%[str(cell.data.get("kind","Expansion")),cell.data.x,cell.data.z])+"\n"+(cell.get("reason","") if not cell.room else ("Completed room" if cell.status=="finished" else "Unfinished project / HOLD E at its sign"))
	if required!="" and selected==required:
		caption.text="REQUIRED SUPPORT / highlighted in coral\n"+("Finish this room: HOLD E at its sign." if castle.rooms.has(required) else "Build a connected room in this cell before adding the floor above.")
	support.visible=missing_support()!=""
	caption.tooltip_text=caption.text
	map.queue_redraw()

func missing_support()->String:
	if not cells.has(selected):return ""
	var c:Dictionary=cells[selected];var r:Dictionary=c.data
	if c.room or int(r.floor)==0:return ""
	var below:=FortCastle.key(r.x,r.z,int(r.floor)-1)
	if not menu.castle.rooms.get(below,{}).get("complete",false):return below
	return ""

func draw_map()->void:
	regions.clear()
	if cells.is_empty():return
	var lo:=Vector2i(0,0);var hi:=Vector2i(0,0)
	for cell in cells.values():lo=lo.min(Vector2i(cell.data.x,cell.data.z));hi=hi.max(Vector2i(cell.data.x,cell.data.z))
	var span:=hi-lo+Vector2i.ONE
	var scale:=minf(94 if expanded else 48,minf((map.size.x-12)/span.x,(map.size.y-12)/span.y))*zoom
	var origin:=(map.size-Vector2(span)*scale)*.5+pan
	Blueprint.grid(map,origin,scale)
	for key in cells:
		var cell:Dictionary=cells[key];var rect:=Rect2(origin+Vector2(Vector2i(cell.data.x,cell.data.z)-lo)*scale,Vector2.ONE*scale).grow(-2)
		regions[key]=rect
		if rect.intersects(Rect2(Vector2.ZERO,map.size)):
			Blueprint.tile(map,rect,cell,key==selected,key==menu.anchor,key==required,key==hovered)

func map_input(event:InputEvent)->void:
	if event is InputEventMouseMotion and event.button_mask&MOUSE_BUTTON_MASK_MIDDLE:pan+=event.relative;map.queue_redraw();accept_event();return
	if event is InputEventMouseMotion:
		var before:=hovered
		hovered=""
		map.tooltip_text=""
		for key in regions:
			if regions[key].has_point(event.position):
				hovered=key
				var cell:Dictionary=cells[key];var r:Dictionary=cell.data
				map.tooltip_text="%s / storey %d / grid (%d, %d)\n%s"%[FortCastle.TYPES.get(r.get("kind",""),{}).get("name",r.get("kind","Expansion")),int(r.floor)+1,r.x,r.z,cell.get("reason",cell.status)];break
		if before!=hovered:
			map.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND if hovered!="" else Control.CURSOR_ARROW
			map.queue_redraw()
	if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		zoom=clampf(zoom*(1.3 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1/1.3),1,12);map.queue_redraw();accept_event();return
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		for key in regions:
			if regions[key].has_point(event.position):select_cell(key);accept_event();return
func select_room(key:String)->void:
	if not menu.castle.rooms.has(key):return
	floor_index=int(menu.castle.rooms[key].floor);selected=key;required="";zoom=1;pan=Vector2.ZERO;menu.inspect_room(key);refresh()
func select_cell(key:String)->void:
	if not cells.has(key):return
	var cell:Dictionary=cells[key];selected=key;required=""
	if cell.room:menu.inspect_room(key)
	elif cell.from!="":
		menu.inspect_room(cell.from)
		for i in menu.options.size():
			if menu.options[i].key==key:menu.choices.select(i);break
		menu.refresh_preview();menu.update_guidance()
	else:menu.position_camera(FortCastle.position(cell.data))
	refresh()
func show_support()->void:
	var below:=missing_support()
	if below=="":return
	required=below;selected=below;floor_index=int(below.split(":")[2]);zoom=1;pan=Vector2.ZERO;refresh()
	if menu.castle.rooms.has(below):menu.inspect_room(below)
	elif cells[below].from!="":
		menu.inspect_room(cells[below].from)
		for i in menu.options.size():
			if menu.options[i].key==below:menu.choices.select(i);break
		menu.refresh_preview();menu.update_guidance()
	menu.position_camera(FortCastle.position(cells[below].data))
	caption.text="REQUIRED SUPPORT / highlighted in coral\n"+("Finish this room: HOLD E at its sign." if menu.castle.rooms.has(below) else "Build a connected room in this cell before adding the floor above.")
func mark_sign()->void:
	if not menu.castle.rooms.has(menu.target):return
	if is_instance_valid(marker):marker.queue_free()
	marker=Visuals.label_3d("BUILD HERE / K to plan / HOLD E to work",Color("#ffe1a1"),0);marker.font_size=26;marker.no_depth_test=true
	menu.castle.world.add_child(marker);marker.position=menu.castle.rooms[menu.target].sign+Vector3.UP*3
	marker.visibility_range_end=200
	var placed:=marker
	menu.castle.world.get_tree().create_timer(45).timeout.connect(func():if is_instance_valid(placed):placed.queue_free())
	menu.close_panel()
