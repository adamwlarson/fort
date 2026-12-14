extends RefCounted

## Furniture belongs to the persistent dwarf slot. Visitors can use the common
## rooms, but cannot take items from another dwarf's chest or move their bed.
const Sites:=preload("res://scripts/fort_home_sites.gd")
const Art:=preload("res://scripts/fort_home_art.gd")
const Life:=preload("res://scripts/fort_homestead.gd")
const Social:=preload("res://scripts/fort_revelry.gd")
const LIMIT:=320
const REACH:=3.6
const STASH:=["wood","stone","crystal"]
const LIFE_KINDS:=["Stable","Bar","Keg","Planter","Table","Fireplace"]
const PARTY_KINDS:=["Games","Chair","Table","Lute"]
var w:FortWorld
var sites:Sites
var life:Life
var social:Social
var items:Dictionary={}
# Index the furniture resting on each floor. An edge or column can straddle extra cells.
var on_floor:Dictionary={}
var beds:Dictionary={}
var next_id:=1
var root:Node3D
var revision:=0
var support_check:=0.
var pick_at:=-1.
var focus:=0

func _init(world:FortWorld)->void:
	w=world
	root=w._root("HearthAndHome")
	sites=Sites.new(w)
	life=Life.new(w)
	social=Social.new(w)

static func record(item:Dictionary)->Dictionary:
	var copy:=item.duplicate()
	copy.erase("node")
	copy.stash=item.stash.duplicate()
	return copy

func state(saving:=false)->Dictionary:
	var rows:Dictionary={}
	for fid in items:rows[fid]=record(items[fid])
	var data:={"items":rows,"beds":beds.duplicate(),"next":next_id,"life":life.save() if saving else life.state()}
	if not saving:data.social=social.state()
	return data

static func valid(data:Variant)->bool:
	if not data is Dictionary:return false
	if data.is_empty():return true
	if not data.get("items") is Dictionary or data.items.size()>LIMIT or not data.get("beds") is Dictionary:return false
	if not data.get("next") is int or data.next<1 or data.next>2147483647:return false
	for fid in data.items:
		var item:Variant=data.items[fid]
		if not fid is int or fid<=0 or fid>=data.next or not item is Dictionary:return false
		if not Sites.BOOK.has(item.get("kind")) or item.kind in Sites.KITS:return false
		if not item.get("pos") is Vector3 or not item.pos.is_finite() or item.pos.length()>380. or item.pos.y<0 or item.pos.y>56:return false
		if not item.get("yaw") is float or not is_finite(item.yaw) or absf(item.yaw)>TAU:return false
		if not item.get("style") is int or item.style<0 or item.style>=Sites.STYLES.size():return false
		if not item.get("slot") is int or item.slot<0 or item.slot>=GameData.MAX_PLAYERS:return false
		if not item.get("name") is String or item.name.length()>32 or item.has("node") or not item.get("stash") is Dictionary:return false
		if not item.get("rank",1) is int or item.get("rank",1)<1 or item.get("rank",1)>3:return false
		if not item.get("saved_timber",false) is bool:return false
		for r in item.stash:
			if item.kind!="Chest" or r not in STASH or not item.stash[r] is int or item.stash[r]<0 or item.stash[r]>99:return false
	for slot in data.beds:
		var fid:Variant=data.beds[slot]
		if not data.items.has(fid) or data.items[fid].slot!=slot or data.items[fid].kind!="Bed":return false
	return Life.valid(data.get("life",{}),data.items)

func receive(data:Dictionary,restoring:=false)->void:
	if data.is_empty():return
	for fid in items.keys():
		if not data.items.has(fid):erase(fid)
	apply_rows(data.items,data.beds,data.next)
	life.receive(data.get("life",{}),restoring)
	if not restoring:social.receive(data.get("social",{}))

# A note, a harvest or a card draw never needs a copy of the entire house.
func changed()->void:
	if w.players.size()>1:w.broadcast("recv_harvest",[life.state()])

func social_changed()->void:
	if w.players.size()>1:w.broadcast("recv_party",[social.state()])

func sync(ids:Array)->void:
	revision+=1;pick_at=-1.
	if w.players.size()<2:return
	var rows:Dictionary={}
	for fid in ids:rows[fid]=record(items[fid]) if items.has(fid) else {}
	w.broadcast("recv_fittings",[rows,beds.duplicate(),next_id])

func apply_rows(rows:Dictionary,homes:Dictionary,serial:int)->void:
	beds=homes.duplicate()
	next_id=serial
	for fid in rows:
		if rows[fid].is_empty():erase(fid)
		else:install(fid,record(rows[fid]))
	revision+=1;pick_at=-1.

func erase(fid:int)->void:
	if not items.has(fid):return
	index_floor(fid,items[fid],false)
	var node:Node3D=items[fid].node
	for body in node.find_children("*","StaticBody3D",true,false):body.collision_layer=0
	node.queue_free()
	items.erase(fid)

func install(fid:int,item:Dictionary)->void:
	var node:Node3D
	var kind:String=item.kind
	if items.has(fid):
		index_floor(fid,items[fid],false)
		node=items[fid].node
		if items[fid].style!=item.style or items[fid].get("rank",1)!=item.get("rank",1):
			var old:=node.get_node("Design")
			node.remove_child(old);old.queue_free()
	else:
		node=Node3D.new();node.name=kind+str(fid);root.add_child(node)
		node.set_meta("fitting",fid)
		collisions(node,kind,fid)
		if kind in ["Banner","Bed","Trophy"]:
			var words:String=item.name+["’s house","’s bed","  ·  First watch"][["Banner","Bed","Trophy"].find(kind)]
			var tag:=Visuals.label_3d(words,FortInterface.GOLD,Art.size(kind).y+.19)
			tag.visibility_range_end=11.;tag.font_size=19;node.add_child(tag)
	if not node.has_node("Design"):
		var art:=Art.make(kind,item.style,item.get("rank",1))
		art.name="Design";node.add_child(art)
	node.position=item.pos;node.rotation.y=item.yaw
	item.node=node;items[fid]=item
	index_floor(fid,item,true)

func index_floor(fid:int,item:Dictionary,add:bool)->void:
	for k in Sites.cells(item.pos,Sites.half(item.kind,item.yaw)):
		if add:
			if not on_floor.has(k):on_floor[k]=[]
			on_floor[k].append(fid)
		elif on_floor.has(k):
			on_floor[k].erase(fid)
			if on_floor[k].is_empty():on_floor.erase(k)

func collisions(node:Node3D,kind:String,fid:int)->void:
	if kind=="Rug":return
	if kind=="Stable":
		for x in [-1.53,1.53]:
			for z in [-1.33,1.33]:FortArt.box_collider(node,Vector3(.27,2.8,.27),Vector3(x,1.4,z))
		FortArt.box_collider(node,Vector3(3.1,1.1,.74),Vector3(0,.55,-1.13))
		FortArt.box_collider(node,Vector3(3.65,.65,3.3),Vector3(0,3.,0))
	else:
		var size:=Art.size(kind)
		if kind=="Chair":size.y=.57
		if kind=="Bed":size.y=.85
		FortArt.box_collider(node,size*Vector3(.95,1,.95),Vector3.UP*size.y*.5)
		if kind=="Chair":FortArt.box_collider(node,Vector3(.78,.88,.12),Vector3(0,1.,-.35))
	for body in node.get_children():
		if body is StaticBody3D:body.set_meta("fitting",fid)

func in_reach(p:FortPlayer,fid:int)->bool:
	if not items.has(fid):return false
	var item:Dictionary=items[fid]
	return absf(item.pos.y-p.position.y)<2.1 and item.pos.distance_squared_to(p.position)<=REACH*REACH

func nearby(p:FortPlayer,include_decor:=false)->int:
	if items.is_empty() or p.mounted_ballista>=0:return 0
	if not include_decor and w.clock<pick_at:return focus
	var best:=0
	var score:=INF
	var gaze:=p.aim_direction()
	var hit:=w.pieces.aim()
	if not hit.is_empty() and hit[3] and hit[3].has_meta("fitting"):
		var direct:=int(hit[3].get_meta("fitting"))
		if in_reach(p,direct):best=direct;score=-100.
	for fid in items:
		if not in_reach(p,fid):continue
		var item:Dictionary=items[fid]
		if not include_decor and item.kind in ["Rug","Banner","Painting","Trophy"]:continue
		var offset:Vector3=item.pos-p.position;offset.y=0
		var facing:=offset.normalized().dot(gaze)
		if facing<-.2 and offset.length()>1.45 and not include_decor:continue
		var weight:=offset.length()-1.65*facing
		if weight<score:best=fid;score=weight
	if not include_decor:focus=best;pick_at=w.clock+.1
	return best

func destination(p:FortPlayer)->Vector3:
	var fid:int=beds.get(p.class_id,0)
	if not items.has(fid):return Vector3.INF
	var item:Dictionary=items[fid]
	for v in [Vector3(0,0,2.18),Vector3(1.7,0,0),Vector3(-1.7,0,0),Vector3(0,0,-2.18)]:
		var point:=FortRecovery.landing(w,p,item.pos+v.rotated(Vector3.UP,item.yaw))
		if point.is_finite() and absf(point.y-item.pos.y)<.4:return point
	return Vector3.INF

func supports(k:int)->bool:
	return on_floor.has(k)

func tick(delta:float)->void:
	life.animate(delta);social.animate(delta)
	if not w.multiplayer.is_server():return
	life.tick(delta);social.tick(delta)
	if w.clock<support_check:return
	support_check=w.clock+1.
	# Combat, room remodeling and cascading collapses can all remove a floor.
	# Return the materials and packed goods once even when several tiles fall.
	for k in on_floor.keys():
		if on_floor.has(k) and not sites.support(k):
			for fid in on_floor[k].duplicate():salvage(fid)

func salvage(fid:int)->void:
	var item:Dictionary=items[fid]
	var fee:=Sites.expense(item.kind)
	if item.get("saved_timber",false) and fee.has("wood"):fee.wood=maxi(0,fee.wood-1)
	for r in fee:w.shared[r]+=fee[r]
	for r in item.stash:w.shared[r]+=item.stash[r]
	if beds.get(item.slot,0)==fid:beds.erase(item.slot)
	life.removed(fid);social.removed(fid)
	erase(fid);sync([fid]);changed()

func owns_bed(slot:int)->bool:
	for item in items.values():
		if item.kind=="Bed" and item.slot==slot:return true
	return false

func place(id:int,data:Dictionary)->void:
	if not w._allow(id,"furnish",.24):return
	var p:FortPlayer=w.players[id]
	if not Sites.BOOK.has(data.get("kind")) or not data.get("pos") is Vector3 or not data.pos.is_finite():return
	if not data.get("turn") is int or not data.get("style") is int or not data.get("fid",0) is int:return
	var fid:int=data.get("fid",0)
	if fid!=0:
		if not items.has(fid) or items[fid].slot!=p.class_id or items[fid].kind!=data.kind:return
		if p.position.distance_to(items[fid].pos)>FortPieces.REACH:w.personal(id,"Stay within 18 m of the original spot");return
		if not life.can_remove(fid):w.personal(id,"Finish the batch or harvest before moving");return
	var report:=sites.inspect(id,data.kind,data.pos,data.turn&3,fid,posmod(data.style,3))
	if report.why!="":w.personal(id,report.why);return
	for key in report.fee:w.shared[key]-=report.fee[key]
	var batch:Array=[]
	for row in report.parts:batch.append([row.k,row.kind,row.t])
	if not batch.is_empty():
		w.broadcast("recv_bundle",[batch])
		w.pieces.plans.remember(id,report.parts)
	var added:Array=[]
	for item in report.fittings:
		var key:=fid
		if key==0:
			key=next_id;next_id+=1
			# Only the first bed sets a rescue point. The owner may prefer the hearth.
			if item.kind=="Bed" and not owns_bed(p.class_id):beds[p.class_id]=key
		else:
			social.removed(fid)
			item.stash=items[fid].stash.duplicate()
			for field in ["rank","saved_timber"]:
				if items[fid].has(field):item[field]=items[fid][field]
		install(key,item)
		added.append(key)
	sync(added)
	w.broadcast("recv_fx",[report.pos+Vector3.UP*.8,FortInterface.GOLD,"","construction"])
	w.personal(id,Sites.BOOK[data.kind][0]+(" raised   ·   E to visit" if data.kind in Sites.KITS else " placed   ·   O to furnish"))

func transfer(p:FortPlayer,item:Dictionary,arg:int)->void:
	if arg<0 or arg>3:return
	if arg==0:
		for r in STASH:
			var qty:=mini(int(p.carrying.get(r,0)),99-int(item.stash.get(r,0)))
			if qty>0:
				p.carrying[r]-=qty;item.stash[r]=int(item.stash.get(r,0))+qty
	else:
		var r:String=STASH[arg-1]
		var qty:=mini(int(item.stash.get(r,0)),maxi(0,p.carry_limit-p.total_carried()))
		if qty>0:
			item.stash[r]-=qty;p.carrying[r]=int(p.carrying.get(r,0))+qty

func action(id:int,data:Dictionary)->void:
	var p:FortPlayer=w.players[id]
	if p.mounted_ballista>=0 or p.health<=0:return
	if data.get("page")=="build":place(id,data);return
	if not data.get("fid") is int or not data.get("cmd") is String or not data.get("arg",0) is int:return
	var fid:int=data.fid
	if fid!=0 and not in_reach(p,fid):return
	var item:Dictionary=items.get(fid,{})
	var kind:String=item.get("kind","")
	var cmd:String=data.cmd
	var arg:int=data.get("arg",0)
	if data.get("page")=="social":
		if cmd=="rest" or fid!=0 and kind not in PARTY_KINDS:return
		if w._allow(id,"music" if cmd=="note" else "party",.055 if cmd=="note" else .14):social.action(id,fid,cmd,arg)
		return
	if not w._allow(id,"house",.14):return
	if data.get("page")=="life":
		if fid==0 or kind in LIFE_KINDS:life.action(id,fid,cmd,arg)
		return
	if fid==0 or item.slot!=p.class_id:return
	match cmd:
		"salvage":
			if not life.can_remove(fid):w.personal(id,"Harvest or finish the batch before packing up");return
			if kind=="Chest" and int(item.stash.values().reduce(func(a,b):return a+b,0))>0:
				w.personal(id,"Empty your coffer first");return
			salvage(fid);w.personal(id,"Furnishing packed   ·   Materials returned to stock");return
		"dye":
			var row:=record(item);row.style=(row.style+1)%3;install(fid,row)
		"home":
			if kind!="Bed":return
			if beds.get(p.class_id,0)==fid:beds.erase(p.class_id)
			else:beds[p.class_id]=fid
		"rest":
			if kind!="Bed":return
			social.action(id,fid,"rest",0)
			return
		"store":
			if kind!="Chest":return
			transfer(p,item,arg)
		_:return
	sync([fid])
