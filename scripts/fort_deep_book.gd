extends RefCounted
## Shared by the server, the room renderer and the party map. Coordinates are
## XZ metres in the local frame of the lift, including during the train ride.
const B:=preload("res://scripts/fort_vault_book.gd")
const REGIONS:=["The Lanternwood","The City Without Bells","The Glass Choir","The Red Foundry"]
const TINT:=["7fffd5","ffcc76","9fe7ff","ff994c"]
const GLOW:=["16eacd","ffa32e","a474ff","ff4b10"]
const MIST:=["164559","52344b","383561","572136"]
const SONG:=["canopy","drift","veil","caldera"]
const SEALS:=["Thistle","Sun","Moon","Star"]
const SHORT:=["TH","SU","MO","ST"]
const CLUES:=[
	["I bloom behind a coat of needles","Purple petals guard my prickles"],
	["I lengthen shadows as I fall","I chase away the morning frost"],
	["I borrow light and pull the tides","I turn from silver coin to crescent"],
	["One of many, I guide sailors home","I fall when someone makes a wish"]]
const GEM:=["5dffc1","ffd054","80ceff","ff88ca"]
const CHARMS:=["Miner’s luck","Veil of Ivara","Heart of Orrox"]
const TRAITS:=["+25% banked gold","Dodge recharges 20% faster","Every fifth strike deals double damage"]
const RAID:=["","Ivara, the Uncrowned","","Orrox, the World Kiln"]
const HAVEN:=["","The Last Refrain","","The Long Night"]
const SIZE:=21.
const SIDE:=7.7
const BRIDGE:=2.64
const END:=19
const RIDE:=15.
const TITLES:={"bells":"Echo locks","hunt":"Brood nest","wards":"Crystal quarry","treasure":"The forgotten mint","keeper":"Gilded Warden","cache":"Smugglers’ vault","raid":"Throne room"}
const TASK:={"bells":"Play the seals in order","hunt":"Hunt the skittering wardens","wards":"Shatter the amber seals","treasure":"Open the scattered coffers","keeper":"Defeat the Gilded Warden","cache":"Guard the hidden trove","raid":"Slay the sovereign"}
const SPAWN:=Vector2(0,21)
const SITE:=Vector3(-22,0,-22)
const FIRST:=Vector2(0,10)
const CRACK:=2.7

static func blank()->Dictionary:
	return {"banks":0,"clears":0,"best":0,"gear":{},"worn":{},"level":0}

static func valid(data:Variant)->bool:
	if not data is Dictionary:return false
	for k in ["banks","clears","best","level"]:
		if not data.get(k) is int or data[k]<0 or data[k]>100000000:return false
	if data.level>20 or data.clears>data.banks or data.level>data.clears:return false
	for k in ["gear","worn"]:
		if not data.get(k) is Dictionary:return false
		for id in data[k]:
			if not id is int or id<0 or id>=GameData.MAX_PLAYERS:return false
			var item:Variant=data[k][id]
			if not item is int or item<0 or item>(7 if k=="gear" else 2):return false
			if k=="worn" and (int(data.gear.get(id,0)) & (1<<item))==0:return false
	return true

static func pos(i:int)->Vector2:return Vector2(i%3-1,i/3-1)*SIZE
static func rect(q:Vector2,half:Vector2)->Rect2:return Rect2(q-half,2.*half)
static func span(a:Vector2,b:Vector2)->Rect2:
	var h:=(a-b).abs()*.5
	return rect((a+b)*.5,Vector2(maxf(BRIDGE,h.x-SIDE+.01),maxf(BRIDGE,h.y-SIDE+.01)))

static func shuffle(items:Array,g:RandomNumberGenerator)->Array:
	for i in range(items.size()-1,0,-1):
		var j:=g.randi_range(0,i)
		var tmp:Variant=items[i];items[i]=items[j];items[j]=tmp
	return items

## Grow one connected chain from the station, then cut up to two shortcuts.
## The western/eastern hidden island is unreachable until its bridge is raised.
static func layout(key:int)->Dictionary:
	var g:=RandomNumberGenerator.new();g.seed=key
	var cells:=[7,4]
	var paths:=[span(pos(7),pos(4))]
	var count:=g.randi_range(7,9)
	while cells.size()<count:
		var edges:=[]
		for i:int in cells:
			for j in 9:
				if j not in cells and pos(i).distance_to(pos(j))<SIZE+.1:edges.append([i,j])
		var choice:Array=edges[g.randi_range(0,edges.size()-1)]
		cells.append(choice[1])
		paths.append(span(pos(choice[0]),pos(choice[1])))
	for i:int in cells:
		for j in [i+1,i+3]:
			if j not in cells or pos(i).distance_to(pos(j))>SIZE+.1:continue
			var road:=span(pos(i),pos(j))
			if road not in paths and g.randf()<.42:paths.append(road)
	var islands:=[]
	var sides:=[]
	var spots:=[]
	for i:int in cells:
		islands.append(rect(pos(i),Vector2.ONE*SIDE))
		if i==7:continue
		if i%3!=1:sides.append(i)
		spots.append(pos(i)+Vector2(g.randf_range(-3.4,3.4),g.randf_range(-3.4,3.4)))
	shuffle(spots,g);shuffle(sides,g)
	var start:=pos(sides[0])
	var end:=start+Vector2(signf(start.x)*SIZE,0)
	var switch:=pos(sides[1])+Vector2(0,5.1)
	return {"islands":islands,"roads":paths,"spots":spots,"lever":switch,"end":end,"link":span(start,end)}

static func ground(map:Dictionary,secret:bool)->Array:
	var tiles:Array=map.islands+map.roads
	if secret:tiles.append(map.link);tiles.append(rect(map.end,Vector2.ONE*SIDE))
	return tiles

static func snap(q:Vector2,tiles:Array)->Vector2:
	var best:=INF
	var nearest:=Vector2.ZERO
	for tile:Rect2 in tiles:
		var point:=q.clamp(tile.position,tile.end)
		var d:=point.distance_squared_to(q)
		if d<.00001:return q
		if d<best:best=d;nearest=point
	return nearest

static func seat(n:int)->Vector3:return Vector3(0,.53,n*2.43)
static func rail(u:float)->Vector3:return Vector3(9.*sin(u*.037)+4.*sin(u*.064),5.*cos(u*.039)-u*.056,-u)
static func frame(u:float)->Transform3D:
	var q:=rail(u)
	return Transform3D(Basis.looking_at((rail(u+.25)-q).normalized(),Vector3.UP),q)

static func riddle(s:Dictionary)->bool:return (s.zone>=1 or s.hard) and s.step%2==1 and not s.reveal

static func split(i:int)->Vector2:return B.ring((i%8)*PI*.25,12.4)
static func crag(q:Vector2,broken:Array)->bool:
	for i:int in broken:
		if q.distance_squared_to(split(i))<CRACK*CRACK:return true
	return false

static func haul(coins:int,stage:int,gear:int)->Dictionary:
	var loot:={"gold":coins,"crystal":maxi(1,coins/9),"iron":stage+1}
	if stage>=4:loot.resin=1+stage/4
	if gear&1:loot.mithril=3+stage/4
	if gear&2:loot.aether=6;loot.bloom=2
	if gear&4:loot.scale=3;loot.cinder=4
	return loot
