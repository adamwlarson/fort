extends RefCounted

const Sites:=preload("res://scripts/fort_home_sites.gd")
var w:FortWorld
var kind:=""
var moving:=0
var turn:=0
var style:=0
var pinned:=Vector3.INF
var ghost:Node3D
var report:Dictionary={}
var stamp:=""
var tint:=-1
var next:=0.
var marker:Label
var distance:=0.
var harvest_marks:Dictionary={}

func _init(world:FortWorld,tag:Label)->void:
	w=world;marker=tag

func begin(which:String,variant:int,fid:=0)->void:
	cancel()
	kind=which;style=variant;moving=fid
	turn=posmod(roundi(w.local_player().look_yaw/(PI*.5)),4)
	if fid!=0:turn=roundi(w.home.items[fid].yaw/(PI*.5))
	distance=0.;marker.show();next=0.
	update()

func cancel()->void:
	for tag in harvest_marks.values():tag.queue_free()
	harvest_marks.clear()
	if is_instance_valid(ghost):ghost.queue_free()
	ghost=null;stamp="";kind="";pinned=Vector3.INF;report={};moving=0
	marker.hide()

func pick()->Vector3:
	if pinned.is_finite():return pinned
	var p:=w.local_player()
	if distance>0:return Sites.snap(kind,p.position+p.aim_direction()*distance)
	var aim:=w.pieces.aim()
	if aim.is_empty():return Sites.snap(kind,p.position+p.aim_direction()*5)
	var at:Vector3=aim[0]
	# A hit on a tall wall still targets the floor at the dwarf's feet.
	if absf(at.y-p.position.y)<4.4:at.y=p.position.y
	return Sites.snap(kind,at)

func inspect(pos:Vector3)->Dictionary:
	return w.home.sites.inspect(w.multiplayer.get_unique_id(),kind,pos,turn,moving,style)

func suggest()->void:
	if pinned.is_finite():pinned=Vector3.INF;return
	var p:=w.local_player()
	var options:Array=[]
	var gap:=4. if kind in Sites.KITS else 1.
	var forward:=p.aim_direction()
	var reach:=9. if kind in Sites.KITS else 3.5
	for x in range(-5,6):
		for z in range(-5,6):
			var point:=Sites.snap(kind,p.position+Vector3(x*gap,0,z*gap))
			var v:=point-p.position
			if v.length()<1.1 or v.length()>16 or v.dot(forward)<0:continue
			options.append([v.distance_to(forward*reach),point])
	options.sort_custom(func(a,b):return a[0]<b[0])
	var fallback:=Vector3.INF
	var fewest:=100000
	for choice in options:
		var check:=inspect(choice[1])
		if check.why=="":pinned=choice[1];return
		if check.why.begins_with("Bank "):
			if kind in Sites.KITS:pinned=choice[1];return
			if fewest>0:fewest=0;fallback=choice[1]
			continue
		if not check.clearance.is_empty() and check.clearance.size()<fewest:
			fewest=check.clearance.size();fallback=choice[1]
	pinned=fallback
	if not pinned.is_finite():w.show_toast("No open site ahead. Walk to a clearing and try V again.")

func commit()->void:
	if report.is_empty():return
	if report.why!="":w.show_toast(report.why);return
	var before:=w.home.revision
	# The same physical click also drives held attacks. Suppress that click
	# until release, even after leaving the placement tool.
	w.local_player().furnish_click=true
	w.request_action("home",{"page":"build","kind":kind,"pos":report.pos,"style":style,"turn":turn,"fid":moving})
	if w.multiplayer.is_server() and before==w.home.revision:return
	cancel()

func handle(event:InputEvent)->bool:
	if event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_LEFT:commit()
			MOUSE_BUTTON_RIGHT:cancel()
			MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN:
				if distance==0.:distance=clampf(pick().distance_to(w.local_player().position),1.,14.)
				distance=clampf(distance+(.25 if event.button_index==MOUSE_BUTTON_WHEEL_UP else -.25),.75,16.)
				pinned=Vector3.INF
		next=0.
		return true
	if event is InputEventKey and event.pressed:
		if not event.echo:
			match event.physical_keycode:
				KEY_ESCAPE,KEY_B:cancel()
				KEY_Q:turn=(turn+1)&3
				KEY_T:style=(style+1)%3
				KEY_V:suggest()
				KEY_R:distance=0.;pinned=Vector3.INF
			next=0.
		return event.physical_keycode!=KEY_SPACE
	return false

func model(at:Vector3)->void:
	if is_instance_valid(ghost):ghost.queue_free()
	ghost=Node3D.new();ghost.name="HomePreview";w.add_child(ghost)
	if kind in Sites.KITS:
		for part in w.home.sites.design(kind,at,turn):
			var node:=w.pieces.make(part.kind,part.k,part.t,false)
			node.position=FortPieces.place(part.k)-at;ghost.add_child(node)
	else:
		for part in report.get("parts",[]):
			var floor_piece:=w.pieces.make(part.kind,part.k,part.t,false)
			floor_piece.position=FortPieces.place(part.k)-at;ghost.add_child(floor_piece)
	for row in Sites.layout(kind):
		var art:=Sites.Art.make(row[0],style)
		art.position=Vector3(row[1],0.,row[2]).rotated(Vector3.UP,turn*PI*.5)
		art.rotation.y=(turn+int(row[3]))*PI*.5
		if art.has_node("Hearth"):art.get_node("Hearth").hide()
		ghost.add_child(art)
	tint=-1

func mark_harvest()->void:
	for point in harvest_marks.keys():
		if not report.clearance.has(point):
			harvest_marks[point].queue_free()
			harvest_marks.erase(point)
	for point in report.clearance:
		if harvest_marks.has(point):continue
		var tag:=Visuals.label_3d("◆  "+GameData.resource_name(report.clearance[point]),FortInterface.GOLD)
		tag.no_depth_test=true;tag.position=point+Vector3.UP*1.55
		tag.font_size=22;tag.pixel_size=.007
		w.add_child(tag);harvest_marks[point]=tag

func update()->void:
	var p:=w.local_player()
	if not p or p.health<=0 or w.ended or w.menu_open or (moving and not w.home.items.has(moving)):
		cancel();return
	if w.clock<next:return
	next=w.clock+.055
	var at:=pick()
	report=inspect(at)
	var identity:=str([kind,turn,style,at if not report.parts.is_empty() and kind not in Sites.KITS else Vector3.ZERO,report.parts.size()])
	if DisplayServer.get_name()!="headless":
		mark_harvest()
		if stamp!=identity:
			model(at);stamp=identity
		ghost.position=at
		var pass_index:=0 if report.why=="" else (1 if not report.clearance.is_empty() else 2)
		if tint!=pass_index:
			w._override_material(ghost,w.pieces.plans.material(pass_index));tint=pass_index
	var cost:="Free move" if report.fee.is_empty() else GameData.supplies_text(report.fee,true)
	var status:String=report.why if report.why!="" else "Click to place   ·   "+cost
	marker.text="%s   /   %s     ·     %s\nQ   Turn      T   Colour      Wheel   Distance      R   Aim      V   %s      O   Catalogue      Esc   Cancel"%[Sites.BOOK[kind][0],Sites.STYLES[style],status,"Release" if pinned.is_finite() else "Find site"]
	marker.add_theme_color_override("font_color",FortInterface.GOLD if report.why=="" else FortInterface.WARNING)
