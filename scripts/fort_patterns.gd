extends RefCounted
## Immutable catalogue. Item IDs are set * 9 + slot and persist in saves.
const SLOT:=["Helm","Chest","Boots","Gloves","Pack","Tool","Ring","Amulet","Tack"]
const PART:=["helm","coat","boots","gloves","pack","tool","ring","amulet","tack"]
const SETS:=["Master Builder","Deepdelver","Stormcaller","Frostwalker","Dragonlord","Wildkeeper"]
const PREFIX:=["Oak","Copper","Storm","Rime","Drake","Grove"]
const COLORS:=["ffc164","ff9a57","bd9aff","7fe6ff","ff7545","8be69a"]
const DYES:=["Original","Oxblood","Ocean","Emerald","Violet","Ivory"]
const TONES:=["ffffff","d73749","267fee","27bc7c","994bd6","f6e3c1"]
const GLYPHS:=["None","Haste","Endurance","Harvest","Wings"]
const MAGIC:=["No enchantment","+3% movement","+5 maximum health","+4% bonus harvest","+3% mounted speed"]
const RARITY:=["Common","Fine","Rare","Epic","Legendary"]
const STATIONS:=["Bench","Smithy","Smelter","Tannery","Enchanter","Alchemy","Jeweler","Saddlery"]
const NAMES:=["Workbench","Blacksmith","Smelter","Tannery","Enchanting table","Alchemy lab","Jeweler","Saddlery"]
const SHOP:=[1,1,1,0,3,0,6,6,7]
const GATES:=["Known from day one","Rescue Bramblewick","Rescue Coppercross","Finish Sleep of Giants","Defeat a siege boss","Rescue Starfall"]
const TWO:=["+20% construction work","+1 mineral per strike","+7% movement","+15% mounted speed","25% less incoming flame damage","+1 wood per strike"]
const FOUR:=["Save 1 timber per furnishing or station","Ore finder and lantern","Sprint to blink through open ground","Freeze a path across lakes","Double dragon lift and faster climb","25% faster mount recovery and wildlife truce"]
const PERK:=["health","guard","speed","work","space","harvest","find","focus","ride"]
const STEP:=[10,4,4,12,7,6,6,4,6]
const LABEL:=["maximum health","damage reduction","movement speed","construction work","pack capacity","gather speed","bonus harvest chance","ability recovery","mounted speed"]
const HAND:=[{"wood":6,"stone":2},{"wood":8,"stone":4},{"wood":5,"stone":2},{"wood":4,"stone":2},{"wood":7,"stone":2},{"wood":4,"stone":4},{"stone":4,"crystal":1},{"wood":3,"crystal":1},{"wood":6,"stone":3}]
const MATERIAL:=[{},{"copper":2,"iron":3},{"iron":5,"aether":2},{"frost":2,"iron":3},{"scale":1,"cinder":2},{"resin":2,"leather":1}]
const REFINED:=["copper","leather","mithril","scale","pigment"]
const PROCESS:=[
	["Copper ingots",2,{"stone":6,"wood":2},"copper",4,"Fire copper-bearing rock in a charcoal crucible."],
	["Mithril ingots",2,{"iron":6,"aether":2,"crystal":2},"mithril",3,"Recover the ancient formula at Stormglass Sanctum."],
	["Tanned leather",3,{"meat":1,"wood":2},"leather",3,"Cure the hides from small game."],
	["Stag leather",3,{"venison":1,"wood":1},"leather",4,"Cure the hide from a woodland hunt."],
	["Mineral dyes",5,{"crystal":1,"stone":2},"pigment",4,"One pigment recolours a piece. Restore its original colour for free."],
	["Glowspore dyes",5,{"spore":1},"pigment",10,"A luminous harvest for the dye pots."],
	["Sunbloom cordial",5,{"bloom":1,"crystal":1},"cordial",1,"Drink at the lab to restore 60 health and run faster for 90 seconds."],
	["Dragon scales",2,{"cinder":3,"iron":5,"aether":2},"scale",2,"Reforge shed scales once your crew has defeated a boss."]]
const ENCHANT_COST:=[{},{"aether":2,"crystal":2},{"iron":4,"crystal":2},{"spore":2,"resin":1},{"bloom":2,"aether":2}]
const HELP:={
	"wood":"Harvest trees around the Hearth.","stone":"Gather from rock outcrops.","crystal":"Mine blue crystal veins in the Marchlands.",
	"iron":"Head east into Rustscar at Hearth 2.","aether":"Mine north in Stormglass at Hearth 3.",
	"copper":"Smelt stone and wood at the Smelter.","leather":"Cure game meat or venison at the Tannery.",
	"mithril":"Recover the formula at Stormglass, then visit a Smelter.","scale":"Loot a dragon camp, defeat a boss or use a master Smelter.",
	"pigment":"Brew mineral dyes at the Alchemy lab.","meat":"Hunt rabbits in the Marchlands.","venison":"Hunt deer in the woods."}

static func slot(id:int)->int:return id%SLOT.size()
static func family(id:int)->int:return id/SLOT.size()
static func item_name(id:int)->String:return PREFIX[family(id)]+" "+SLOT[slot(id)]
static func valid_id(id:int)->bool:return id>=0 and id<SETS.size()*SLOT.size()
static func rarity(id:int,level:int)->int:
	return mini(4,[0,1,2,2,3,2][family(id)]+level-1)

static func perk(id:int,level:int)->String:
	var k:=slot(id)
	return "+%d%s %s"%[STEP[k]*level,"" if k in [0,4] else "%",LABEL[k]]

static func station_index(kind:String)->int:return STATIONS.find(kind)

static func price(id:int,rank:int)->Dictionary:
	var k:=slot(id)
	var fee:Dictionary=HAND[k].duplicate()
	if rank==1:fee={"copper":2,"iron":3,"crystal":2}
	elif rank==2:fee={"mithril":2,"aether":2}
	if rank==0:fee.merge(MATERIAL[family(id)],true)
	if rank==1 and k in [2,3,4,8]:fee.leather=2
	return fee

static func shop_price(rank:int)->Dictionary:
	return {"stone":8,"copper":2,"crystal":2} if rank==1 else {"iron":8,"mithril":2,"aether":2}

static func unlocked(w:FortWorld,f:int)->bool:
	match f:
		0:return true
		1:return w.roads.level(6)>0
		2:return w.roads.level(7)>0
		3:return w.expedition.tales.done(4)
		4:return w.expedition.bosses_defeated>0
		5:return w.roads.level(8)>0
	return false

static func ancient(w:FortWorld)->bool:
	return "Stormstring" in w.progression.unlocked or (w.progression.sites.has(4) and w.progression.sites[4].opened)

static func material_hint(w:FortWorld,key:String)->String:
	if key in GameData.RARE:
		var tier:=w.expedition.rare_rank(key)+3
		return "Hearth %d   ·   %s"%( [tier,w.expedition.biome(tier).name] )
	return HELP.get(key,"Deposit materials at the Hearth.")

static func supplies(fee:Dictionary)->String:
	var words:=PackedStringArray()
	for key in fee:words.append("%d %s"%[fee[key],GameData.resource_name(key)])
	return "Free" if words.is_empty() else "   ·   ".join(words)

static func missing(w:FortWorld,fee:Dictionary)->Dictionary:
	var need:={}
	for key in fee:
		var shortfall:=int(fee[key])-int(w.shared.get(key,0))
		if shortfall>0:need[key]=shortfall
	return need
