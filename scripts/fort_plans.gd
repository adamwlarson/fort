extends RefCounted
## Whole silhouettes are conveniences for placing ordinary, independently editable
## pieces. Never trust coordinates, costs, or component lists sent by a client.
const BOOK:=[
	["Paved court","Nine flagstones, ready for a custom build.",1],
	["Trail shelter","Four posts, a warm roof and a working depot.",1],
	["Timber cabin","A two-bay lodge with a swinging door and shuttered windows.",1],
	["Watch walk","An elevated fighting platform with walkable stairs.",1],
	["March gate","A central gate flanked by two slate towers.",2],
	["Market row","A covered trading stall and a shared depot.",2],
	["Guild lodge","Two workbenches for lumber and stone. Roofs double production.",2],
	["Rune hall","A three-bay roof over a working scriptorium.",3]]
var w:FortWorld
var b:FortPieces:
	get:return w.pieces
var active:=false
var index:=1
var rotation:=0
var pinned:=-1
var anchor:=-1
var result:Dictionary={}
var preview:Node3D
var last_tint:=-2
var stamp:=""
var history:Dictionary={}
var next_update:=0
var line_start:=-1
var line_kind:=""
var line_turn:=0
var line_end:=-1
var line:bool:
	get:return line_start>=0
var entries:Array[Dictionary]=[]
var origin:Vector2i
var turns:=0

func _init(world:FortWorld)->void:w=world

func rotate(cell:Vector2i)->Vector2i:
	for i in turns:cell=Vector2i(cell.y,-cell.x)
	return cell

func add(kind:String,x:int,z:int,level:=0,turn:=0,face:=-1)->void:
	var at:=origin+rotate(Vector2i(x,z))
	var t:=(turn+turns)&3
	var slot:=FortPieces.FILL
	if face>=0:
		var direction:=FortPieces.facing((face+turns)&3)
		slot=FortPieces.EX if direction.x!=0 else FortPieces.EZ
		at+=Vector2i(mini(0,direction.x),mini(0,direction.y))
		t=1 if direction.x+direction.y<0 else 0
	elif kind=="Foundation" or kind.ends_with("Floor"):slot=FortPieces.DECK
	elif FortPieces.KINDS[kind].slot=="corner":
		slot=FortPieces.CORNER
		var offset:=rotate(Vector2i.ONE)
		at+=Vector2i(mini(0,offset.x),mini(0,offset.y))
	entries.append({"k":FortPieces.key(slot,at.x,at.y,level),"kind":kind,"t":t})

func edge(kind:String,x:int,z:int,direction:int,y:=0)->void:add(kind,x,z,y,0,direction)

func recipe(which:int,center:int,t:int)->Array[Dictionary]:
	entries=[]
	var parts:=FortPieces.unpack(center)
	origin=Vector2i(parts[1],parts[2]);turns=t&3
	match which:
		0:
			for x in range(-1,2):
				for z in range(-1,2):add("Foundation",x,z)
		1:
			add("Foundation",0,0)
			for x in [-1,0]:
				for z in [-1,0]:add("WoodPost",x,z)
			add("FieldChest",0,0);add("ThatchCap",0,0,1)
		2:
			for z in [-1,0]:
				add("Foundation",0,z)
				for face in [1,3]:edge("WoodWindow" if z==0 else "WoodWall",0,z,face)
			edge("WoodDoor",0,0,2);edge("WoodWindow",0,-1,0)
			for z in [-1,0]:add("ThatchRidge",0,z,1,1)
			edge("WoodGable",0,0,2,1);edge("WoodGable",0,-1,0,1)
		3:
			for z in range(-1,2):
				add("Foundation",0,z)
				for face in [1,3]:edge("WoodWindow",0,z,face)
			add("WoodStairs",0,1);add("WoodFloor",0,-1,1)
			for face in [0,1,3]:edge("WoodRailing",0,-1,face,1)
			add("BannerPole",0,-2,1)
		4:
			for x in [-1,0,1]:add("Foundation",x,0)
			edge("StoneGate",0,0,2)
			for x in [-1,1]:
				edge("StoneSlit",x,0,2);edge("StoneArch",x,0,0)
				edge("StoneWall",x,0,1 if x<0 else 3)
				edge("StoneSlit",x,0,3 if x<0 else 1)
				add("SlateSpire",x,0,1)
			add("StoneFloor",0,0,1);edge("Battlement",0,0,2,1)
		5,6:
			for x in [0,1]:
				add("Foundation",x,0);edge("WoodWindow",x,0,0)
				add("WoodPost",x,0);add("ThatchRidge",x,0,1)
			add("WoodPost",-1,0)
			edge("WoodWindow",0,0,1);edge("WoodWindow",1,0,3)
			edge("WoodGable",0,0,1,1);edge("WoodGable",1,0,3,1)
			add("TradeStall" if which==5 else "ForestryDesk",0,0)
			add("FieldChest" if which==5 else "QuarryDesk",1,0)
		7:
			for x in [-1,0,1]:
				for z in [-1,0]:
					add("Foundation",x,z)
					edge("StoneArch" if x==0 and z==0 else "StoneSlit",x,z,2 if z==0 else 0)
					if x!=0:edge("WoodWindow",x,z,1 if x<0 else 3)
					add("SlatePeak" if x==0 else "SlateSlope",x,z,1,3 if x<0 else 1)
					edge("StoneGable",x,z,2 if z==0 else 0,1)
			add("RuneDesk",0,-1)
			for x in [-1,1]:add("Brazier",x,-1)
	return entries

# The segment is clamped to one lattice axis. Edges run along their own tangent.
func segment(kind:String,start:int,end:int,t:int)->Array[Dictionary]:
	var items:Array[Dictionary]=[]
	if not FortPieces.valid_key(kind,start) or not FortPieces.valid_key(kind,end):return items
	var a:=FortPieces.unpack(start);var z:=FortPieces.unpack(end)
	var dx:int=z[1]-a[1];var dz:int=z[2]-a[2]
	if a[0]==FortPieces.EX or (a[0]!=FortPieces.EZ and absi(dz)>absi(dx)):dx=0
	else:dz=0
	for i in mini(8,absi(dx)+absi(dz)+1):
		items.append({"k":FortPieces.key(a[0],a[1]+signi(dx)*i,a[2]+signi(dz)*i,a[3]),"kind":kind,"t":t&3})
	return items

# Use a private occupancy table to check the entire job. Live physics, inventories
# and navigation are untouched until every piece fits and all supplies are present.
func shadow()->FortPieces:
	var trial:=FortPieces.new(w,true)
	trial.pieces=b.pieces.duplicate()
	trial.occupied=b.occupied.duplicate()
	trial.spans=b.live_spans().duplicate()
	return trial

func inspect(items:Array[Dictionary],id:int,clearance:Variant=null)->Dictionary:
	var check:=shadow()
	var info:={"why":"","cost":{},"items":[],"blocked":-1}
	var p:FortPlayer=w.players[id]
	for item in items:
		var k:int=item.k;var kind:String=item.kind
		if not FortPieces.valid_key(kind,k):info.why="Outside the map";return info
		if k in check.pieces and check.pieces[k].kind==kind and (kind=="Foundation" or check.pieces[k].turn==item.t):continue
		if kind=="Foundation":
			var cell:=FortPieces.unpack(k)
			if check.castle_deck(cell[1],cell[2],0):continue
		var why:="Walk closer to the site" if p.position.distance_to(FortPieces.place(k))>FortPieces.REACH else check.reason(kind,k,item.t,clearance)
		if why!="":
			info.why=why;info.blocked=k;return info
		check.spans[k]=check.support(kind,k,item.t,check.spans)
		check.pieces[k]={"kind":kind,"turn":item.t}
		for slot in FortPieces.slots(kind,k,item.t):check.occupied[slot]=k
		info.items.append(item)
		for res in b.cost(kind):info.cost[res]=int(info.cost.get(res,0))+int(b.cost(kind)[res])
	if info.items.is_empty():info.why="Already built here";return info
	var missing:Dictionary={}
	for res in info.cost:
		var deficit:int=info.cost[res]-int(w.shared.get(res,0))
		if deficit>0:missing[res]=deficit
	if not missing.is_empty():info.why="Bank "+GameData.supplies_text(missing,true)+" more"
	return info

func request(id:int,data:Dictionary)->void:
	if not w.multiplayer.is_server() or not w.players.has(id) or not w._allow(id,"piece",.25):return
	var player:FortPlayer=w.players[id]
	if player.health<=0 or player.mounted_ballista>=0:return
	var center:=int(data.get("anchor",-1))
	var t:=int(data.get("turn",0))&3
	var which:=int(data.get("plan",-1))
	var items:Array[Dictionary]=[]
	if which==-1:
		items=segment(str(data.get("kind","")),center,int(data.get("end",-1)),t)
	elif which>=0 and which<BOOK.size() and FortPieces.valid_key("Foundation",center) and FortPieces.unpack(center)[3]==0 and w.hearth_level>=BOOK[which][2]:
		items=recipe(which,center,t)
	if items.is_empty() or player.position.distance_to(FortPieces.place(center))>FortPieces.REACH:return
	var info:=inspect(items,id)
	if info.why!="":w.personal(id,info.why);return
	for res in info.cost:w.shared[res]-=info.cost[res]
	var batch:Array=[]
	for item in info.items:batch.append([item.k,item.kind,item.t])
	w.broadcast("recv_bundle",[batch])
	remember(id,info.items)
	w.broadcast("recv_fx",[FortPieces.place(center)+Vector3.UP,Color("#ffcd72"),"","construction"])
	w.personal(id,"%d pieces raised   ·   Ctrl + Z to undo"%batch.size())

# Award the same XP for each piece whether it came from a plan or a single click.
# Keep the last build pending until undo expires or the next placement replaces it.
func settle(id:int)->void:
	if not history.has(id):return
	var job:Dictionary=history[id].built
	history.erase(id)
	var amount:=0
	for k in job:
		if b.pieces.has(k) and b.pieces[k].node.get_instance_id()==job[k]:amount+=1
	if amount>0:FortStats.award(w,id,amount)

func remember(id:int,items:Array)->void:
	settle(id)
	var built:Dictionary={}
	for entry in items:
		if b.pieces.has(entry.k):built[entry.k]=b.pieces[entry.k].node.get_instance_id()
	history[id]={"built":built,"expires":w.clock+35.}

func undo(id:int)->void:
	if not w.multiplayer.is_server() or not w.players.has(id) or not w._allow(id,"undo",.25):return
	if w.is_night:w.personal(id,"Undo is available by day");return
	if not history.has(id) or w.clock>history[id].expires:w.personal(id,"Undo a new build within 35 seconds");return
	var paid:Dictionary={}
	var trial:=shadow()
	var job:Dictionary=history[id].built
	for k in job:
		if w.home.supports(k):w.personal(id,"Move the furnishings off this floor first with O");return
		if not b.pieces.has(k) or b.pieces[k].node.get_instance_id()!=job[k] or b.pieces[k].hp<b.pieces[k].max_hp:
			w.personal(id,"This build has changed since placement");return
		if w.players[id].position.distance_to(FortPieces.place(k))>FortPieces.REACH:
			w.personal(id,"Move closer to undo");return
		trial.pieces.erase(k)
		for res in b.cost(b.pieces[k].kind):paid[res]=int(paid.get(res,0))+int(b.cost(b.pieces[k].kind)[res])
	if not trial.unsupported().is_empty():w.personal(id,"Other pieces now rest on this build");return
	history.erase(id)
	for k in job:w.broadcast("recv_piece_gone",[k,""])
	for res in paid:w.shared[res]+=paid[res]
	w.personal(id,"Undone   ·   Materials returned to shared stock")

func receive(batch:Array)->void:
	for row in batch:
		b.recv_piece(row[0],row[1],row[2],FortPieces.KINDS[row[1]].hp)
	if DisplayServer.get_name()=="headless":return
	for i in batch.size():
		var k:int=batch[i][0]
		rise(k,.033*i)

func rise(k:int,delay:=0.)->void:
	if DisplayServer.get_name()=="headless" or not b.pieces.has(k):return
	var art:Node3D=b.pieces[k].node.get_node_or_null("Art")
	if not art:return
	var final:=art.scale
	art.scale.y=.03*final.y
	var tween:=art.create_tween()
	tween.tween_property(art,"scale",final,.43).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(delay)

func reset()->void:
	line_start=-1;active=false;pinned=-1;anchor=-1;result={};stamp="";line_end=-1
	if is_instance_valid(preview):preview.queue_free();preview=null

func toggle()->void:
	var previous:=active
	reset()
	if previous:return
	w.select_tab(2)
	active=true
	var p:=w.local_player()
	rotation=posmod(roundi(p.look_yaw/(PI*.5)),4) if p else 0
	b.hide()

func choose(i:int)->void:
	index=posmod(i,BOOK.size());pinned=-1;stamp="";next_update=0

func begin_line()->void:
	if line:reset();return
	if active or b.target<0:return
	line_kind=b.selected();line_start=b.target;line_turn=b.target_turn;line_end=line_start
	stamp="";b.hide()

func sample()->void:
	var view:=b.aim()
	if view.is_empty() or not b.pieces.has(view[1]):w.show_toast("Aim at a piece to copy its design");return
	var piece:Dictionary=b.pieces[view[1]]
	for i in FortPieces.TABS.size():
		var slot:int=FortPieces.TABS[i].items.find(piece.kind)
		if slot>=0:
			reset();w.select_tab(i+2);b.select(i,slot);b.lift=0
			w.show_toast("Copied "+FortPieces.KINDS[piece.kind].name);return

func suggest()->void:
	if pinned!=-1:pinned=-1;return
	var p:=w.local_player()
	var gaze:=Vector3.FORWARD.rotated(Vector3.UP,p.look_yaw)
	var options:Array=[]
	for x in range(-4,5):
		for z in range(-4,5):
			var k:=FortPieces.key(FortPieces.DECK,roundi(p.position.x/4.)+x,roundi(p.position.z/4.)+z,0)
			var delta:=FortPieces.place(k)-p.position
			if delta.length()>16 or delta.length()<5. or delta.normalized().dot(gaze)<.40:continue
			options.append([delta.distance_to(gaze*10.),k])
	options.sort_custom(func(a,c):return a[0]<c[0])
	for pair in options:
		var check:=inspect(recipe(index,pair[1],rotation),w.multiplayer.get_unique_id())
		if check.blocked==-1 and not check.items.is_empty():
			pinned=pair[1];stamp="";next_update=0;return
	w.show_toast("No clear plot ahead   ·   Try facing open ground")

func update(view:Array)->void:
	var point:Vector3=view[0]
	var choice:=b.pick(line_kind if line else "Foundation",point,view[2])
	anchor=pinned if pinned!=-1 else choice[0]
	if line:line_end=choice[0]
	var state:=str([active,index,anchor,rotation,line_start,line_end,line_turn,b.pieces.size(),w.castle.revision,w.hearth_level])
	var changed:=state!=stamp
	if not changed and Time.get_ticks_msec()<next_update:return
	next_update=Time.get_ticks_msec()+145
	var items:=segment(line_kind,line_start,line_end,line_turn) if line else recipe(index,anchor,rotation)
	result=inspect(items,w.multiplayer.get_unique_id())
	if active and BOOK[index][2]>w.hearth_level:result.why="Needs Hearth tier %d"%BOOK[index][2]
	if DisplayServer.get_name()=="headless":return
	if changed or not is_instance_valid(preview):
		stamp=state
		last_tint=-2
		if is_instance_valid(preview):preview.queue_free()
		preview=Node3D.new();preview.name="DesignPreview";w.add_child(preview)
		for item in items:
			var node:=b.make(item.kind,item.k,item.t,false)
			preview.add_child(node);node.position=FortPieces.place(item.k)
			node.set_meta("key",item.k)
	var tint:int=-3 if result.why=="" else result.blocked
	if last_tint==tint:
		preview.show()
		return
	last_tint=tint
	for node in preview.get_children():
		var blocked:bool=result.why!="" and (result.blocked==-1 or result.blocked==node.get_meta("key"))
		w._override_material(node,material(2 if blocked else 0 if result.why=="" else 1))
	preview.show()

var brushes:Array[ShaderMaterial]=[]
func material(i:int)->ShaderMaterial:
	if brushes.is_empty():
		for c in [Color("#5bfed4"),Color("#ffc574"),Color("#ff5445")]:
			var brush:=ShaderMaterial.new()
			brush.shader=preload("res://assets/shaders/masons_trace.gdshader")
			brush.set_shader_parameter("glaze",c)
			brushes.append(brush)
	return brushes[i]

func commit()->void:
	if result.is_empty():return
	if result.why!="":w.show_toast(result.why);return
	if line:
		w.request_action("piece_plan",{"plan":-1,"kind":line_kind,"anchor":line_start,"end":line_end,"turn":line_turn})
		reset()
	else:
		w.request_action("piece_plan",{"plan":index,"anchor":anchor,"turn":rotation})
		pinned=-1;result={};stamp=""

func status()->String:
	var title:String=FortPieces.KINDS[line_kind].name+" line" if line else BOOK[index][0]
	if result.is_empty():return title+"   ·   Aim at your building site"
	var action:String=result.why if result.why!="" else "Click to raise %d pieces   ·   %s"%[result.items.size(),GameData.supplies_text(result.cost,true)]
	return title+"   /   "+action+"\n"+("L   Cancel line" if line else ("V   Release site" if pinned!=-1 else "V   Find a site")+"    Q   Rotate    Z   Pieces")+"    Ctrl + Z   Undo"
