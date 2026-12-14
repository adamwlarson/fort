extends RefCounted
## The works ledger uses stable numeric IDs. All prices are for the whole
## project. A crew can pay one course at a time from the shared stockpile.
const KINDS:=["hall","row","forge","market","spire","vault","aqueduct","span","idol","station","mine","city"]
const NAME:=["Great Hall","Lantern Row","Crown Smithy","Silk Market","Dawn Cathedral","King’s Treasury","High Aqueduct","Stone Causeway","The First King","Mountain Railway","Deepstone Mine","City of Auralis"]
const LORE:=[
	"A public hall with room for two residents and a gallery for your crew’s trophies.",
	"Three houses with four more beds. Each resident goes home when the sun sets.",
	"A working forge. Mount Orrox above the hall to fire its lava crucible.",
	"Attract a traveling trader with a new offer every dawn. Unlocks the silk guild.",
	"Raise a bell spire over the rooftops. A dawn blessing restores 15 extra health.",
	"Protect the realm’s income. Earn an extra gold for each resident at dawn.",
	"Channel mountain water over the streets. Water the gardens for resin at dawn.",
	"A walkable viaduct. Line up spans over valleys to connect distant quarters.",
	"Raise the founder above the skyline. His monument draws the legendary mason.",
	"Restore the old king’s line. Ride the rails into the mountain beneath the keep.",
	"Reopen the buried ore works. Hire miners and break fresh seams on the lower platform.",
	"Rebuild the lost city. Reopen its illuminated terraces and bring enchanted stone home."]
const PRICE:=[
	{"wood":22,"stone":14},{"wood":30,"stone":18},{"wood":23,"stone":30,"iron":5},
	{"wood":32,"stone":14,"gold":6},{"stone":66,"wood":28,"crystal":9},
	{"stone":52,"iron":8,"gold":14},{"stone":42,"wood":12,"crystal":6},{"stone":18,"wood":8},
	{"stone":154,"copper":16,"gold":42,"crystal":16},
	{"wood":96,"stone":84,"iron":19,"crystal":14},
	{"wood":108,"stone":90,"copper":22,"iron":24},
	{"stone":224,"mithril":16,"aether":8,"gold":120}]
const LEVEL:=[1,1,1,1,2,2,1,1,2,2,2,3]
const PERKS:=["+2 beds   /   Trophy gallery","+4 beds   /   Homes","Smiths   /   Dragon armor","Trades   /   Mercantile guild","+15 dawn healing","Gold per resident","+3 resin each dawn","Connects at both ends","Master mason","Opens Auralis line","Ore seams   /   Mining guild","+2 aether every dawn"]
const PAINT:=["Hearthstone","Verdigris","Bell bronze","Rose court","Starfall","Ghost glass","Dragonfire"]
const DYE:=["bb3441","208783","e28623","c75085","5953cb","58c5f1","441f35"]
const LIGHT:=["ffc04a","fff09b","ff5c24","9bffb9","b3a4ff","79fff3","ff501b"]
const BOSS:=["The Bell King","The Thorn Queen","The Star-Eater","Ivara","Orrox"]
const SUPPLY:=[{"iron":2},{"bloom":1},{"aether":1},{"crystal":4},{"cinder":2}]
const PHASE:=["Foundations","Frame","Crowning","Complete"]
const NAMES:=["Bryn Stonehand","Nella Bough","Torvi Ash","Orrin Vale","Sif Brightpick","Edda Flint","Nori Amber","Tove Slate","Dain Redcap","Asta Ironheart","Mira Silk","Ulf Goldvein","Yrsa the Elder","Kell Starbinder"]
const LINE:=[
	"Give me a good beam and I’ll have that roof singing before dusk.",
	"I planted a pear tree under every window. The goats have opinions.",
	"The iron tells you when it’s ready. Listen between the strikes.",
	"I know three roads to Bramblewick. Only one is dry today.",
	"The richest seam in Auralis sings in the dark.",
	"Some dwarves count sheep. I count the pegs in a truss.",
	"Save a seat for me at the feast. I’ve baked enough for the street.",
	"A crooked nail is just an excuse to light the forge.",
	"No map? Follow the smell of cinnamon to my stall.",
	"My grandmother laid these rails. That curve was her signature.",
	"Two coins for the cloth. The gossip is free.",
	"Keep a lantern above the gate for the last shift.",
	"I remember the founder’s oath. A hall belongs to everyone.",
	"The old city held the stars in its walls. I can teach you how."]
const JOB:=["Builder","Gardener","Blacksmith","Merchant","Miner","Builder","Gardener","Blacksmith","Merchant","Miner","Merchant","Miner","Master mason","Starbinder"]
const SHOP:=[0,0,2,3,10,0,0,2,3,10,3,10,8,11]
const PAY:=[{"wood":3},{"resin":2},{"iron":3},{"gold":6},{"copper":4},{"wood":3},{"glowcap":3},{"iron":3},{"gold":6},{"mithril":2},{"gold":6},{"crystal":4},{"stone":12},{"aether":3}]
const RUMOR:=["There’s a loose stone after every clear until you find the regional vault.","A caravan carries just three lots. We restock at first light.","Two different dwarves breaking wards in four seconds earn a harmony bonus.","The bell king left a crown of bronze. It can light a whole street."]
const DEAL:=[[{"gold":6},{"iron":5}],[{"wood":14},{"gold":8}],[{"gold":9},{"crystal":6}],[{"gold":13},{"mithril":3}],[{"gold":15},{"aether":2}]]
const MINE:=Vector3(0,425,0)
const INSIDE:=[Vector2i(-1,0),Vector2i(1,0)]
const MAX_LOTS:=48
const RAD:=20.
static func q(cell:Vector2i)->Vector3:return Vector3(cell.x*RAD,0.,cell.y*RAD)
static func at(site:Dictionary)->Vector3:return q(site.cell)+(MINE if site.k>=10 else Vector3.ZERO)
static func sign_offset(k:int)->Vector3:return Vector3(-8.,0,3.18) if k==7 else Vector3(-2.52,0,7.68)
static func pole(site:Dictionary)->Vector3:return at(site)+sign_offset(site.k).rotated(Vector3.UP,site.face*PI*.5)
static func need(k:int)->int:return 4 if k==0 else (5 if k<8 else (14 if k<10 else 22))
static func fee(k:int,phase:int)->Dictionary:
	var fee_:={}
	for key in PRICE[k]:
		var cost:int=PRICE[k][key]
		var n:=floori((phase+1)*cost/3.)-floori(phase*cost/3.)
		if n:fee_[key]=n
	return fee_
static func missing(site:Dictionary)->Dictionary:
	var due:=fee(site.k,site.step)
	for key in site.paid:
		due[key]-=site.paid[key]
		if due[key]==0:due.erase(key)
	return due
static func bill(i:int)->Dictionary:
	if i==0:return {}
	return {"gold":4+i*2} if i<12 else {"gold":54,"crystal":12}
static func blank()->Dictionary:
	return {"rev":0,"plots":[],"people":{},"honors":0,"trade":0,"seams":0,"day":0}

static func valid(data:Variant)->bool:
	if not data is Dictionary:return false
	if data.is_empty():return true
	for key in ["rev","honors","trade","seams","day"]:
		if not data.get(key) is int or data[key]<0 or data[key]>100000000:return false
	if data.honors>31 or data.trade>3 or data.seams>63:return false
	if not data.get("plots") is Array or data.plots.size()>MAX_LOTS:return false
	var unique:={};var beds:=0;var taken:=[]
	for site in data.plots:
		if not site is Dictionary or not site.get("cell") is Vector2i or not site.get("paid") is Dictionary:return false
		for key in ["k","face","step","style","labor"]:
			if not site.get(key) is int or site[key]<0:return false
		var k:int=site.k
		if k!=0 and unique.get(0)!=3:return false
		if k>=KINDS.size() or site.face>=4 or site.step>3 or site.style>=PAINT.size() or site.labor>=need(k):return false
		if k>=10:
			if site.cell!=INSIDE[k-10] or unique.get(k-1)!=3:return false
		elif site.cell==Vector2i.ZERO or Vector2(site.cell).length()>38. or site.cell in taken:return false
		else:taken.append(site.cell)
		if k not in [1,4,6,7] and unique.has(k):return false
		if site.step==3:
			if site.labor or not site.paid.is_empty():return false
			beds+=2 if k==0 else (4 if k==1 else 0)
		else:
			var cost:=fee(k,site.step)
			for key in site.paid:
				if not cost.has(key) or not site.paid[key] is int or site.paid[key]<1 or site.paid[key]>cost[key]:return false
			if site.labor>0 and not missing(site).is_empty():return false
		unique[k]=site.step
	if (data.honors and unique.get(0)!=3) or (data.trade and unique.get(3)!=3):return false
	if data.seams and (unique.get(10)!=3 or (data.seams>7 and unique.get(11)!=3)):return false
	if not data.get("people") is Dictionary or data.people.size()>beds:return false
	if unique.get(0)==3 and not data.people.has(0):return false
	for id in data.people:
		if not id is int or id<0 or id>=NAMES.size():return false
		var home:Variant=data.people[id]
		if not home is int or home<0 or home>=data.plots.size():return false
		var site:Dictionary=data.plots[home]
		if site.k not in [0,1] or site.step!=3 or data.people.values().count(home)>(2 if site.k==0 else 4):return false
		if unique.get(SHOP[id])!=3:return false
	return true
