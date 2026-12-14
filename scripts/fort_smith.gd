class_name FortSmith
extends RefCounted
## Persistent per-dwarf ownership. Only the host pays a recipe and advances
## its revision. Send changes on the reliable channel, never per physics tick.
const C:=preload("res://scripts/fort_patterns.gd")
const Wear:=preload("res://scripts/fort_wear.gd")
const EMPTY:={"rev":0,"owned":{},"wear":{}}
var w:FortWorld
var profiles:Dictionary={}

func _init(world:FortWorld)->void:w=world

func book(p:FortPlayer)->Dictionary:return profiles.get(p.class_id,EMPTY)
func state()->Dictionary:return profiles.duplicate(true)

static func valid(data:Variant)->bool:
	if not data is Dictionary or data.size()>GameData.MAX_PLAYERS:return false
	for slot in data:
		if not slot is int or slot<0 or slot>=GameData.MAX_PLAYERS:return false
		var b:Variant=data[slot]
		if not b is Dictionary or not b.get("rev") is int or b.rev<0 or b.rev>2147483647:return false
		if not b.get("owned") is Dictionary or not b.get("wear") is Dictionary:return false
		if b.owned.size()>C.SETS.size()*C.SLOT.size() or b.wear.size()>C.SLOT.size():return false
		for id in b.owned:
			if not id is int or not C.valid_id(id):return false
			var item:Variant=b.owned[id]
			if not item is Array or item.size()!=3:return false
			for n in 3:
				if not item[n] is int or item[n]<0 or item[n]>=[4,C.GLYPHS.size(),C.DYES.size()][n]:return false
			if item[0]==0:return false
		for k in b.wear:
			if not k is int or not b.wear[k] is int or not b.owned.has(b.wear[k]) or C.slot(b.wear[k])!=k:return false
	return true

func receive(data:Dictionary)->void:
	if not valid(data):return
	for slot in data:
		if profiles.has(slot) and profiles[slot].rev>=data[slot].rev:continue
		var dress_changed:bool=not profiles.has(slot) or profiles[slot].wear!=data[slot].wear or profiles[slot].owned!=data[slot].owned
		profiles[slot]=data[slot].duplicate(true)
		if not dress_changed:continue
		for p in w.players.values():
			if p.class_id==slot:apply(p)

static func stats(b:Dictionary)->Dictionary:
	var result:={}
	var counts:=[0,0,0,0,0,0]
	for k in b.wear:
		var id:int=b.wear[k]
		var item:Array=b.owned[id]
		counts[C.family(id)]+=1
		var field:String=C.PERK[k]
		result[field]=int(result.get(field,0))+C.STEP[k]*item[0]
		if item[1]>0:
			var effect:String=["","speed","health","find","ride"][item[1]]
			result[effect]=int(result.get(effect,0))+[0,3,5,4,3][item[1]]
	for i in counts.size():
		if counts[i]>=2:
			var effect:String=["work","ore","speed","ride","resist","timber"][i]
			result[effect]=int(result.get(effect,0))+[20,1,7,15,25,1][i]
		if counts[i]>=4:result[["builder","lantern","blink","ice","dragon","wild"][i]]=true
	return result

func apply(p:FortPlayer)->void:
	if not profiles.has(p.class_id):return
	var b:=book(p)
	p.boons=stats(b)
	p.apply_progression(p.backpack_level,p.relics,p.armor,p.progression_revision)
	p.health=minf(p.health,p.max_health)
	Wear.dress(p,b)

func station(fid:int)->int:
	if fid==0:return -1
	if not w.home.items.has(fid):return -2
	return C.station_index(w.home.items[fid].kind)

func tier(fid:int)->int:
	return int(w.home.items[fid].get("rank",1)) if w.home.items.has(fid) else 1

func close(p:FortPlayer,fid:int)->bool:
	if fid==0:return p.position.distance_to(FortHearthGrowth.workshop(w))<3.2
	return fid>0 and station(fid)>=0 and w.home.in_reach(p,fid)

func nearest(p:FortPlayer,shop:int,within_reach:=true)->int:
	var best:=-1
	var distance:=INF
	for fid in w.home.items:
		if station(fid)!=shop or (within_reach and not close(p,fid)):continue
		var dist:=p.position.distance_squared_to(w.home.items[fid].pos)
		if dist<distance:best=fid;distance=dist
	return best

func resolve(p:FortPlayer,shop:int,preferred:int,starter:bool)->int:
	if preferred>=0 and close(p,preferred) and (station(preferred)==shop or (preferred==0 and starter)):return preferred
	var fid:=nearest(p,shop)
	if fid<0 and starter and close(p,0):return 0
	return fid

func requirement(cmd:String,id:int,arg:int,b:Dictionary,fid:int)->String:
	var shop:=station(fid)
	var rank:=tier(fid)
	match cmd:
		"improve":
			if shop<0:return "Place a specialist station"
			if rank!=arg:return "Station level changed"
			if rank>=3:return "Master station"
			if w.hearth_level<rank+1:return "Needs Hearth %d"%(rank+1)
		"process":
			var row:Array=C.PROCESS[id]
			if shop!=row[1]:return "Visit the "+C.NAMES[row[1]]
			if id==1 and not C.ancient(w):return "Open Stormglass Sanctum"
			if id==7 and w.expedition.bosses_defeated<1:return "Defeat a siege boss"
			if id==7 and rank<3:return "Needs master Smelter"
		"craft":
			var family:=C.family(id)
			if not C.unlocked(w,family):return C.GATES[family]
			var level:int=b.owned.get(id,[0])[0]
			if arg!=level:return "Item level changed"
			if level>=3:return "Fully upgraded"
			var required:int=C.SHOP[C.slot(id)]
			if shop!=required and not (fid==0 and level==0 and family==0):return "Visit the "+C.NAMES[required]
			if rank<level+1:return "Needs station rank %d"%(level+1)
		"dye","enchant":
			if not b.owned.has(id):return "Craft this piece first"
			if shop!=(4 if cmd=="enchant" else 5):return "Visit the "+("Enchanting table" if cmd=="enchant" else "Alchemy lab")
			if cmd=="enchant" and arg>=3 and rank<2:return "Needs station rank 2"
			if b.owned[id][1 if cmd=="enchant" else 2]==arg:return "Already applied"
	return ""

static func cost(cmd:String,id:int,arg:int,rank:=1)->Dictionary:
	match cmd:
		"craft":return C.price(id,arg)
		"process":return C.PROCESS[id][2]
		"improve":return C.shop_price(arg)
		"enchant":
			var fee:Dictionary=C.ENCHANT_COST[arg].duplicate()
			if rank==3:
				for key in fee:fee[key]=ceili(fee[key]*.5)
			return fee
		"dye":return {"pigment":1} if arg else {}
	return {}

func action(peer:int,data:Dictionary)->void:
	if not w.multiplayer.is_server() or not w.players.has(peer) or w.ended:return
	var p:FortPlayer=w.players[peer]
	if p.health<=0 or p.mounted_ballista>=0:return
	for key in ["id","arg","fid","rev"]:
		if not data.get(key) is int:return
	if not data.get("cmd") is String:return
	var cmd:String=data.cmd
	var id:int=data.id
	var arg:int=data.arg
	var fid:int=data.fid
	var b:=book(p)
	if b.rev!=data.rev or not w._allow(peer,"smith",.12):return
	match cmd:
		"process":
			if id<0 or id>=C.PROCESS.size():return
			if id==6 and p.health>=p.max_health and FortCooking.has(p,"fleet"):return
		"improve":
			if fid<=0 or station(fid)<0:return
		"craft","equip","remove","dye","enchant":
			if not C.valid_id(id):return
			if cmd=="dye" and (arg<0 or arg>=C.DYES.size()):return
			if cmd=="enchant" and (arg<0 or arg>=C.GLYPHS.size()):return
		_:return
	if cmd in ["equip","remove"]:
		if not b.owned.has(id):return
		if (b.wear.get(C.slot(id),-1)==id)!=(cmd=="remove"):return
	else:
		if not close(p,fid):w.personal(peer,"Move closer to the station.");return
		var why:=requirement(cmd,id,arg,b,fid)
		if why!="":w.personal(peer,why);return
	var fee:=cost(cmd,id,arg,tier(fid))
	var need:=C.missing(w,fee)
	if not need.is_empty():w.personal(peer,"Missing "+C.supplies(need));return
	# From here on, all checks have passed. Nothing below can yield.
	b=b.duplicate(true)
	b.rev+=1
	for k in fee:w.shared[k]-=fee[k]
	var notice:=""
	match cmd:
		"process":
			var row:Array=C.PROCESS[id]
			if row[3]=="cordial":
				p.buffs["fleet"]=90.
				w._set_health(peer,minf(p.max_health,p.health+60.))
				notice="Sunbloom cordial   ·   Fleet for 90 seconds"
			else:
				w.shared[row[3]]=int(w.shared.get(row[3],0))+row[4]+tier(fid)-1
				notice="+%d %s for the crew"%[row[4]+tier(fid)-1,GameData.resource_name(row[3])]
		"improve":
			var item:=w.home.record(w.home.items[fid])
			item.rank=arg+1
			w.home.install(fid,item);w.home.sync([fid])
			notice=C.NAMES[station(fid)]+"   ·   Rank %d"%(arg+1)
		"craft":
			if arg==0:b.owned[id]=[1,0,0]
			else:b.owned[id][0]+=1
			b.wear[C.slot(id)]=id
			notice=C.item_name(id)+"   ·   Rank %d equipped"%(arg+1)
		"equip":b.wear[C.slot(id)]=id
		"remove":b.wear.erase(C.slot(id))
		"dye","enchant":
			b.owned[id][1 if cmd=="enchant" else 2]=arg
			notice=C.item_name(id)+"   ·   "+(C.GLYPHS[arg] if cmd=="enchant" else C.DYES[arg])
	profiles[p.class_id]=b
	if cmd not in ["process","improve"]:apply(p)
	if w.players.size()>1:w.broadcast("recv_smith",[{p.class_id:b.duplicate(true)}])
	if not notice.is_empty():
		w.personal(peer,notice)
		var at:Vector3=w.home.items[fid].pos if fid else FortHearthGrowth.workshop(w)
		w.broadcast("recv_fx",[at+Vector3.UP*1.36,FortInterface.GOLD,"","build"])
