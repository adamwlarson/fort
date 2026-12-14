extends RefCounted

## A finer grid for fittings on top of the regular four metre construction lattice.
## All recipes and footprint checks run again on the host, including suggested sites.
const Art:=preload("res://scripts/fort_home_art.gd")
const BOOK:={
	"Bench":["Workbench",6,2,"Craft and improve gloves and tools. Place on a floor and press E to work."],
	"Smithy":["Blacksmith",8,6,"Hammer out helms, breastplates and boots for your crew."],
	"Smelter":["Smelter",4,8,"Fire stone into copper. Recover the ancient formula to cast mithril."],
	"Tannery":["Tannery",6,3,"Cure hides from hunts and craft packs for longer journeys."],
	"Enchanter":["Enchanting table",8,8,"Bind a rune to any piece of gear. Swap it whenever you like."],
	"Alchemy":["Alchemy lab",6,4,"Brew cordials and pigments to change your colours."],
	"Jeweler":["Jeweler",5,5,"Cut and set gems for rings and amulets."],
	"Saddlery":["Saddlery",10,3,"Craft tack for every mount. One harness fits them all."],
	"Cottage":["Personal cottage",0,0,"A timber home with a made bed, rug, landscape, banner and chest. Set your return point at the bed."],
	"Tavern":["The Gilded Stag",0,0,"A furnished public house with a staffed bar, fireplace, card table, seats and music. Bring the crew."],
	"Bed":["Canopy bed",6,0,"Your own place to rest. Set a home here to wake up beside this bed after a rescue."],
	"Chest":["Oak coffer",4,0,"A personal stash for timber, stone and crystal. The key belongs to your dwarf."],
	"Rug":["Woven rug",2,0,"Soft wool underfoot. Slip it under other furniture or set a runner down the hall."],
	"Painting":["Valley painting",3,0,"Frame a window into the valley. Turn the panel to face into the room."],
	"Banner":["House colours",3,0,"Plant your standard and mark the house with your dwarf’s name."],
	"Trophy":["Hunter’s trophy",3,3,"Mount a horned trophy after the crew survives its first night."],
	"Fireplace":["Stone fireplace",3,6,"Cook the catch of the day over glowing coals and share supper."],
	"Table":["Feast table",5,0,"Serve food from the pantry and gather your friends for a toast."],
	"Chair":["Carved chair",2,0,"Pull up a chair. Face the seat towards the table and sit with friends."],
	"Bar":["Taproom",10,4,"Brew, serve and drink with the resident innkeeper."],
	"Games":["Games table",5,1,"Take a seat for a round of dice or cards. Play solo or invite friends."],
	"Lute":["Music stand",4,0,"Gather around the instruments for a tune. Play the keys together."],
	"Planter":["Kitchen garden",3,1,"Sow, water and harvest fresh produce for supper or the brewery."],
	"Keg":["Brewer’s cask",5,1,"Turn your harvest into drinks to share with the party."],
	"Stable":["Timber stable",12,4,"Meet, raise and breed animals. Leave the front open to visit your herd."],
}
const STYLES:=["Ember","Tide","Dusk"]
const KITS:=["Cottage","Tavern"]
# Local coordinates with the door to the south. Rotation is in quarter turns.
const ROOMS:={
	"Cottage":[["Bed",0,-4.,0],["Rug",0,-3.,0],["Chest",-1.25,-.5,1],["Painting",1.5,-3.75,3],["Banner",1.25,-.5,3]],
	"Tavern":[["Bar",-.5,-4.5,0],["Fireplace",-4.75,-4.,1],["Keg",2.45,-4.75,0],
		["Lute",4.75,-4.,3],["Rug",-3.25,-.5,0],["Games",-3.25,-.5,0],
		["Chair",-4.75,-.5,1],["Chair",-1.75,-.5,3],["Table",3.5,-.5,0],
		["Chair",3.,1.,2],["Chair",4.25,1.,2],["Chair",3.5,-2.,0],
		["Banner",1.75,1.,2],["Painting",5.5,-.25,3]]
}
var w:FortWorld
func _init(world:FortWorld)->void:w=world

static func layout(kind:String)->Array:
	return ROOMS[kind] if ROOMS.has(kind) else [[kind,0.,0.,0]]

static func expense(kind:String)->Dictionary:
	var fee:Dictionary={}
	for row in layout(kind):
		var spec:Array=BOOK[row[0]]
		for i in 2:
			var key:String=["wood","stone"][i]
			if spec[i+1]>0:fee[key]=int(fee.get(key,0))+spec[i+1]
	return fee

func design(kind:String,pos:Vector3,turn:int)->Array[Dictionary]:
	var plan:=w.pieces.plans
	var anchor:=FortPieces.key(0,roundi(pos.x/4.),roundi(pos.z/4.),0)
	if kind=="Cottage":return plan.recipe(2,anchor,turn)
	# Three connected gabled bays. The walls, doors and roof stay individually editable.
	plan.recipe(-1,anchor,turn)
	for x in range(-1,2):
		for z in [-1,0]:
			plan.add("Foundation",x,z)
			if x!=0:plan.edge("WoodWindow",x,z,1 if x<0 else 3)
			var face:=0 if z<0 else 2
			plan.edge("WoodDoor" if x==0 and z==0 else "WoodWindow",x,z,face)
			plan.add("ThatchRidge",x,z,1,1)
			plan.edge("WoodGable",x,z,face,1)
	return plan.entries

static func payment(kind:String,builder:bool)->Dictionary:
	var fee:=expense(kind)
	if builder:
		for row in layout(kind):
			if BOOK[row[0]][1]>0:fee.wood-=1
	return fee

func price(kind:String,builder:=false)->Dictionary:
	var fee:=payment(kind,builder)
	if kind in KITS:
		for part in design(kind,Vector3.ZERO,0):
			var cost:=FortPieces.cost(part.kind)
			for key in cost:fee[key]=int(fee.get(key,0))+cost[key]
	return fee

static func level(pos:Vector3)->int:
	return roundi((pos.y-FortCastle.BASE)/FortCastle.HEIGHT)

static func snap(kind:String,point:Vector3)->Vector3:
	var step:=4. if kind in KITS else .25
	var floor_index:=0 if kind in KITS else clampi(level(point),0,FortPieces.MAX_LEVEL)
	return Vector3(snappedf(point.x,step),FortPieces.level_y(floor_index),snappedf(point.z,step))

static func half(kind:String,yaw:float)->Vector3:
	var v:=Art.size(kind)*.5
	return Vector3(v.z,v.y,v.x) if absf(sin(yaw))>.5 else v

static func cells(pos:Vector3,extent:Vector3)->Array[int]:
	var keys:Array[int]=[]
	for x in [-1,1]:
		for z in [-1,1]:
			var k:=FortPieces.key(0,roundi((pos.x+x*(extent.x-.01))/4.),roundi((pos.z+z*(extent.z-.01))/4.),level(pos))
			if not keys.has(k):keys.append(k)
	return keys

func support(k:int)->bool:
	if w.pieces.pieces.has(k):return true
	var u:=FortPieces.unpack(k)
	return w.pieces.castle_deck(u[1],u[2],u[3])

static func touches(a:Vector3,sa:Vector3,b:Vector3,sb:Vector3)->bool:
	return absf(a.x-b.x)<sa.x+sb.x-.01 and absf(a.z-b.z)<sa.z+sb.z-.01

func blocks_piece(kind:String,k:int,t:int)->bool:
	if not w.home or w.home.items.is_empty():return false
	var slot:=k>>26
	var size:=Vector3(2.,0,2.)
	if slot==FortPieces.EX:size.x=.24
	elif slot==FortPieces.EZ:size.z=.24
	elif slot==FortPieces.CORNER:size=Vector3(.3,0,.3)
	for key in FortPieces.slots(kind,k,t):
		var at:=FortPieces.place(key)
		for support_key in cells(at,size):
			for fid in w.home.on_floor.get(support_key,[]):
				var item:Dictionary=w.home.items[fid]
				if touches(at,size,item.pos,half(item.kind,item.yaw)):return true
	return false

func obstruction(kind:String,pos:Vector3,extent:Vector3,ignore:int)->String:
	if w.kingdom and w.kingdom.covers(pos,maxf(extent.x,extent.z)):return "Keep the kingdom district clear"
	if w.vaults and w.vaults.obstructs(pos,maxf(extent.x,extent.z)):return "Keep the dungeon gate clear"
	if level(pos)==0:
		for point in [Vector3.ZERO,FortHearthGrowth.FORGE,FortHearthGrowth.STOCKPILE,FortHearthGrowth.workshop(w)]:
			if touches(pos,extent,point,Vector3(2.2,0,2.2)):return "Keep the hearth and workshops clear"
		if touches(pos,extent,Vector3(0,0,5.5),Vector3(2.3,0,1.4)):return "Leave the arrival path open"
	for key in cells(pos,extent):
		for fid in w.home.on_floor.get(key,[]):
			if fid==ignore:continue
			var other:Dictionary=w.home.items[fid]
			if (other.kind=="Rug")!=(kind=="Rug"):continue
			if touches(pos,extent,other.pos,half(other.kind,other.yaw)):return "Move clear of the "+BOOK[other.kind][0].to_lower()
	if kind!="Rug":
		for p in w.players.values():
			if p.position.y>=pos.y-1.7 and p.position.y<pos.y+extent.y*2 and touches(pos,extent,p.position,Vector3(.45,0,.45)):return "A dwarf is standing here"
	# Test walls, castle features and stations. Furnishings use the exact footprint
	# check above so a rug can run underneath them and moves can overlap the old spot.
	var query:=PhysicsShapeQueryParameters3D.new()
	var box:=BoxShape3D.new()
	box.size=Vector3(extent.x*2.-.045,maxf(.06,extent.y*2.-.2),extent.z*2.-.045)
	query.shape=box;query.collision_mask=1
	query.transform=Transform3D(Basis.IDENTITY,pos+Vector3.UP*(.12+box.size.y*.5))
	for hit in w.get_world_3d().direct_space_state.intersect_shape(query,24):
		if not hit.collider.has_meta("fitting"):return "Leave space by the wall or station"
	return ""

func inspect(id:int,kind:String,point:Vector3,turn:int,move_id:=0,style:=0)->Dictionary:
	var pos:=snap(kind,point)
	var report:={"why":"","fittings":[],"parts":[],"fee":{},"pos":pos,"clearance":{}}
	var player:FortPlayer=w.players[id]
	var kit:=kind in KITS
	if pos.distance_to(player.position)>FortPieces.REACH or Vector2(pos.x,pos.z).length()>w.build_radius():
		report.why="Move closer or build inside the hearth boundary";return report
	if w.home.items.size()+layout(kind).size()-(1 if move_id else 0)>w.home.LIMIT:
		report.why="Pack away a furnishing first";return report
	if kind=="Trophy" and (w.wave<1 or w.wave==1 and w.is_night):
		report.why="Survive the first night to earn this trophy";return report
	if move_id==0:report.fee=payment(kind,player.boons.has("builder"))
	var floors:Dictionary={}
	var parts:Array[Dictionary]=[]
	if kit:
		parts=design(kind,pos,turn)
		for part in parts:
			if part.kind!="Foundation":continue
			if support(part.k):
				report.why="Choose an open site for this building";return report
			floors[part.k]=true
	for row in layout(kind):
		var at:Vector3=pos+Vector3(row[1],0.,row[2]).rotated(Vector3.UP,turn*PI*.5)
		var yaw:=((turn+int(row[3]))&3)*PI*.5
		var extent:=half(row[0],yaw)
		var needs:=cells(at,extent)
		for k in needs:
			if floors.has(k) or support(k):continue
			if level(at)>0 or kit:
				report.why="Needs a floor underneath";return report
			floors[k]=true
			parts.append({"k":k,"kind":"Foundation","t":0})
		report.fittings.append({"kind":row[0],"pos":at,"yaw":yaw,"style":style,"slot":player.class_id,"name":player.display_name.left(32),"stash":{}})
		if not kit:
			report.why=obstruction(row[0],at,extent,move_id)
			if report.why!="":return report
	if not parts.is_empty():
		# Survey the entire footprint even when it contains harvestable resources.
		# The same report rejects the actual placement until the site is clear.
		var survey:Dictionary={}
		var test:=w.pieces.plans.inspect(parts,id,survey)
		if test.why!="" and not test.why.begins_with("Bank "):
			report.why=test.why;return report
		report.parts=test.items
		for r in test.cost:report.fee[r]=int(report.fee.get(r,0))+int(test.cost[r])
		if not survey.is_empty():
			report.clearance=survey
			report.why="Hold E to gather at %d gold marker%s"%[survey.size(),"" if survey.size()==1 else "s"]
			return report
	if not move_id and player.boons.has("builder"):
		for item in report.fittings:
			if BOOK[item.kind][1]>0:
				item.saved_timber=true
	var missing:Dictionary={}
	for r in report.fee:
		var deficit:int=report.fee[r]-w.shared.get(r,0)
		if deficit>0:missing[r]=deficit
	if not missing.is_empty():report.why="Bank "+GameData.supplies_text(missing,true)+" more"
	return report
