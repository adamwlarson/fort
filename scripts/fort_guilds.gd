extends RefCounted
## These are ordinary destructible FILL pieces. Their location, hit points, turns
## and refunds go through the same replicated ledger as a wall or a staircase.
const REALMS:=preload("res://scripts/fort_realms.gd")
const STAFF:={"TradeStall":2,"ForestryDesk":3,"QuarryDesk":0,"RuneDesk":1}

static func make(kind:String,t:int,solid:bool)->Node3D:
	var root:=Node3D.new()
	root.rotation.y=t*PI*.5
	var spec:Dictionary=FortPieces.KINDS[kind]
	var key:String=spec.station
	var relic:=key in GameData.RARE
	var model:=FortArt.asset(REALMS.asset(key,"wonder") if relic else "kiln_"+key)
	if not model:model=FortArt.asset("kiln_pier")
	model.name="Art";root.add_child(model)
	if spec.has("gift"):
		model.scale=Vector3.ONE*float(spec.scale)
		if solid:
			if kind=="RoadMarket":
				FortArt.box_collider(root,Vector3(2.8,1.55,1.26),Vector3.UP*.775)
			else:
				var hull:=CylinderShape3D.new()
				hull.radius=spec.radius;hull.height=spec.height
				Visuals.add_static_collision(root,hull,Vector3.UP*hull.height*.5)
			if DisplayServer.get_name()!="headless":
				for part in model.find_children("*","Node3D",true,false):
					if part.name in ["Sails","Hours","Minutes","Meridian","Equator"]:
						var axis:="rotation:y" if part.name in ["Meridian","Equator"] else "rotation:z"
						var period:float={"Sails":8.,"Hours":144.,"Minutes":12.,"Meridian":9.,"Equator":17.}[part.name]
						part.create_tween().set_loops().tween_property(part,axis,-TAU,period).as_relative()
				if kind=="StarLantern":
					var glow:=OmniLight3D.new()
					glow.light_color=Color("#ffb756");glow.light_energy=1.8;glow.omni_range=5.
					glow.distance_fade_enabled=true;glow.distance_fade_begin=24.;glow.distance_fade_length=6.
					glow.position.y=2.;root.add_child(glow)
		return root
	if relic:
		model.scale=Vector3.ONE*.195
		if solid:
			var light:=OmniLight3D.new()
			light.light_color=Color(REALMS.PETALS[key]);light.omni_range=5.;light.light_energy=1.7
			light.position.y=1.85;root.add_child(light)
			light.distance_fade_enabled=true;light.distance_fade_begin=24.;light.distance_fade_length=8.
	elif STAFF.has(kind):
		model.scale=Vector3(.86,.82,.86)
		if solid:
			var npc:=FortArt.dwarf(STAFF[kind])
			root.add_child(npc)
			npc.position=Vector3(-.74 if kind=="TradeStall" else .53,0,-.52)
			npc.scale=Vector3.ONE*1.08
			var gear:=FortEquipment.prepare(npc);gear.axe.hide()
			var animation:=FortPlayer.find_animation(npc)
			if animation:animation.get_animation("Idle").loop_mode=Animation.LOOP_LINEAR;animation.play("Idle")
			for mesh in npc.find_children("*","MeshInstance3D",true,false):mesh.visibility_range_end=57
	if solid:
		var size:=Vector3(1.,2.5,1.) if relic else Vector3(2.98,1.45,1.55)
		FortArt.box_collider(root,size,Vector3.UP*size.y*.5)
		if not relic:
			var nameplate:=Visuals.label_3d(str(spec.name).to_upper(),Color("#fdd694"),2.4)
			nameplate.font_size=25;nameplate.pixel_size=.007;nameplate.visibility_range_begin=2.;nameplate.visibility_range_end=12.
			root.add_child(nameplate)
	return root

static func nearest(w:FortWorld,point:Vector3,kind:="")->int:
	if not w.pieces:return -1
	var best:=-1
	var distance:=3.45*3.45
	for k in w.pieces.stations:
		var piece:Dictionary=w.pieces.pieces[k]
		if kind!="" and kind!=piece.kind:continue
		if FortPieces.KINDS[piece.kind].station in GameData.RARE or FortPieces.KINDS[piece.kind].has("gift"):continue
		var d:=point.distance_squared_to(FortPieces.place(k))
		if d<distance:distance=d;best=k
	return best

static func housed(w:FortWorld,k:int)->bool:
	return w.pieces.covered(FortPieces.place(k))

static func subject(w:FortWorld)->String:
	for tech in FortCastle.TECH:
		if tech not in w.castle.research:return tech
	return ""

static func prompt(w:FortWorld,k:int)->String:
	var kind:String=w.pieces.pieces[k].kind
	var sheltered:=housed(w,k)
	match kind:
		"TradeStall":return "E   Trade   ·   "+("Covered market   /   10% discount" if sheltered else "Add a roof for better prices")
		"FieldChest":return "E   Unload your pack to the shared stockpile"
		"RuneDesk":
			var tech:=subject(w)
			if tech=="":return "All crew research complete"
			if w.is_night:return "Research resumes at dawn"
			if not sheltered:return "Build a roof above the scriptorium to study"
			return "Hold E   Learn %s   ·   %s   /   %s"%[tech,GameData.supplies_text(FortCastle.TECH[tech].cost,true),FortCastle.TECH[tech].desc]
	return "%s   ·   %s   /   Up to 4 staffed workplaces by day"%[FortPieces.KINDS[kind].name,"Sheltered   ×2 yield" if sheltered else "Add a roof for double yield"]

static func interact(w:FortWorld,id:int,held:bool)->bool:
	var player:FortPlayer=w.players[id]
	if not held:w.pieces.studies.erase(id)
	var k:=nearest(w,player.position)
	if k==-1:return false
	match w.pieces.pieces[k].kind:
		"FieldChest":
			if player.total_carried()>0:
				w._deposit(id,FortPieces.place(k))
				return true
		"RuneDesk":
			var tech:=subject(w)
			if tech=="" or not housed(w,k) or w.is_night:return false
			if not held:
				w.pieces.studies[id]=[k,tech]
				w.personal(id,prompt(w,k))
				return true
			# One deliberate press per purchase, even if the key stays down.
			if w.pieces.studies.get(id,[])!=[k,tech]:return true
			w.pieces.studies.erase(id)
			var cost:Dictionary=FortCastle.TECH[tech].cost
			for res in cost:
				if w.shared.get(res,0)<cost[res]:w.personal(id,"Bank "+GameData.supplies_text(cost,true)+" for "+tech);return true
			for room in w.castle.rooms.values():
				if room.task=="tech:"+tech:w.personal(id,"That research is already underway at the castle");return true
			for res in cost:w.shared[res]-=cost[res]
			w.castle.research.append(tech);w.castle.changed()
			w.broadcast("recv_notice",["Scriptorium   /   "+tech+" learned for the whole crew"])
			return true
	return false

static func work(c:FortCastle,count:int)->void:
	var w:=c.world
	if not w.pieces:return
	for k in w.pieces.stations:
		if count>=4:return
		var kind:String=w.pieces.pieces[k].kind
		if kind not in ["ForestryDesk","QuarryDesk"]:continue
		count+=1
		var resource:="wood" if kind=="ForestryDesk" else "stone"
		var nearest_id:=-1
		var distance:=48.*48.
		var center:=FortPieces.place(k)
		for id in w.resource_nodes:
			var r:Dictionary=w.resource_nodes[id]
			if r.kind!=resource or r.amount<=0 or not FortForestry.pet_can_harvest(r,w.hearth_level,w.frontier_radius()):continue
			var d:=center.distance_squared_to(r.node.position)
			if d<distance:distance=d;nearest_id=id
		if nearest_id<0:continue
		var node:Dictionary=w.resource_nodes[nearest_id]
		var due:=mini(2 if housed(w,k) else 1,node.amount)
		node.respawn=65
		w.shared[resource]+=due
		w.broadcast("recv_resource",[nearest_id,int(node.amount)-due,true])
		w.broadcast("recv_gain",[-1,center+Vector3.UP*1.6,resource,due,"SHARED STOCK"])
