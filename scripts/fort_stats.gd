class_name FortStats
extends RefCounted

## The host owns XP, stat points, runes and the character's cache sequence.
## Level is open ended. Power is bounded by seven capped attributes and two slots.
const STATS := ["health","damage","cooldown","speed","storage","mining_speed","mining_eff"]
const NAMES := {"health":"Health","damage":"Damage","cooldown":"Cooldown","speed":"Speed","storage":"Storage","mining_speed":"Mining Speed","mining_eff":"Mining Efficiency"}
const EFFECT := {
	"health":"+12 maximum health per point",
	"damage":"+6% weapon damage per point",
	"cooldown":"-4% attack and ability cooldown per point",
	"speed":"+3% movement speed per point",
	"storage":"+3 pack capacity per point",
	"mining_speed":"-5% time between gathering swings per point",
	"mining_eff":"+10% chance of a bonus resource per point",
}
const MAX_RANK := 10
const LEGEND := 60
const MAX_XP_COST := 840
const GOLD_PER_LEVEL := 8
const CACHE_NAMES := ["Builder","Delver","Trader"]
const RUNES := {
	"stride":{"name":"Stride","level":3,"effect":"+10% move speed","tint":Color("#78ded5")},
	"roots":{"name":"Roots","level":8,"effect":"15% less time between gathers","tint":Color("#a5de8e")},
	"ember":{"name":"Ember","level":15,"effect":"+10% damage","tint":Color("#ff9c66")},
	"echo":{"name":"Echo","level":25,"effect":"8% shorter cooldowns","tint":Color("#86c1ff")},
	"spring":{"name":"Spring","level":40,"effect":"Nearby kills heal 4 HP once per 2s","tint":Color("#ff9bb9")},
	"lore":{"name":"Lore","level":50,"effect":"+1 XP per nearby kill","tint":Color("#e6aeff")},
}

static func need(level:int)->int:
	# Keep the opening levels intact, then taper the climb and stop inflating the cost.
	return mini(MAX_XP_COST,50+35*mini(8,level-1)+15*maxi(0,level-9))

static func slots(level:int)->int:return 2 if level>=LEGEND else 1
static func saga(level:int)->int:return 0 if level<LEGEND else 1+(level-LEGEND)/10
static func caches(level:int)->int:return level/5

static func available(level:int,runes:String)->bool:
	if runes.is_empty():return true
	if runes.length()>15:return false
	var keys:=runes.split(",")
	if keys.size()>slots(level) or (keys.size()==2 and keys[0]==keys[1]):return false
	for key in keys:
		if not RUNES.has(key) or level<RUNES[key].level:return false
	return true

static func toggle(p:Node,key:String)->String:
	var keys:=Array(p.rune.split(",",false))
	if key in keys:keys.erase(key)
	else:
		if keys.size()>=slots(p.level):keys.pop_front()
		keys.append(key)
	return ",".join(keys)

static func double_cache(serial:int)->bool:return serial>=LEGEND/5 and serial%2==0

static func reward(w:Node,serial:int,choice:int)->Dictionary:
	var count:=2 if double_cache(serial) else 1
	match choice:
		0:return {"wood":18*count,"stone":12*count}
		1:
			var pack:={"crystal":4*count}
			if w.hearth_level>=2:pack.iron=5*count
			if w.hearth_level>=3:pack.aether=2*count
			if w.hearth_level>=4:
				var rank:=1+posmod(serial-1,w.hearth_level-3)
				pack[w.expedition.rare(rank)]=2*count
			return pack
		2:return {"gold":45*count}
	return {}

static func claim(w:Node,id:int,serial:int,choice:int)->void:
	if not w.multiplayer.is_server() or not w.players.has(id):return
	var p:Node=w.players[id]
	if p.health<=0 or serial!=p.legacy_claims+1 or serial>caches(p.level):return
	var stock:=reward(w,serial,choice)
	if stock.is_empty():return
	p.legacy_claims=serial
	p.stats_revision+=1
	for res in stock:w.shared[res]=int(w.shared.get(res,0))+stock[res]
	if stock.has("crystal"):w.credit_crystals(stock.crystal)
	w.broadcast("recv_notice",["%s opened a %s cache   ·   %s for the crew"%[p.display_name,CACHE_NAMES[choice],GameData.supplies_text(stock,true)]])

static func rank(p:Node,stat:String)->int:return clampi(int(p.stats.get(stat,0)),0,MAX_RANK)
static func health_bonus(p:Node)->float:return 12.0*rank(p,"health")
static func damage_multiplier(p:Node)->float:return (1.0+0.06*rank(p,"damage"))*(1.10 if "ember" in p.rune else 1.)
static func cooldown_multiplier(p:Node)->float:return (1.0-0.04*rank(p,"cooldown"))*(.92 if "echo" in p.rune else 1.)
static func speed_multiplier(p:Node)->float:return (1.0+0.03*rank(p,"speed"))*(1.10 if "stride" in p.rune else 1.)
static func storage_bonus(p:Node)->int:return 3*rank(p,"storage")
static func gather_multiplier(p:Node)->float:return (1.0-0.05*rank(p,"mining_speed"))*(.8 if FortCooking.has(p,"bountiful") else 1.0)*(.85 if "roots" in p.rune else 1.)/(1.+.01*int(p.boons.get("harvest",0)))
static func bonus_chance(p:Node)->float:return 0.10*rank(p,"mining_eff")

static func value_text(p:Node,stat:String)->String:
	match stat:
		"health":return "%d%s"%[int(p.max_health),FortGlyphs.g("hp")]
		"damage":return "x%.2f"%p.weapon_power(p.weapon)
		"cooldown":return "%d%%"%roundi(cooldown_multiplier(p)*100)
		"speed":return "%.1f m/s"%(float(GameData.class_data(p.class_id).speed)*speed_multiplier(p))
		"storage":return "%d slots"%p.carry_limit
		"mining_speed":return "%.2fs / swing"%(0.78*gather_multiplier(p))
		"mining_eff":return "+%d%% bonus"%roundi(bonus_chance(p)*100)
	return ""

## Host only. Grants experience and resolves level-ups.
static func award(world:Node,id:int,amount:int)->void:
	if amount<=0 or not world.multiplayer.is_server() or not world.players.has(id):return
	var p:Node=world.players[id]
	var before:int=p.level
	p.xp+=amount
	while p.xp>=need(p.level):
		var cost:=need(p.level)
		if cost==MAX_XP_COST:
			p.level+=int(p.xp/cost)
			p.xp%=cost
			break
		p.xp-=cost
		p.level+=1
	p.stats_revision+=1
	var gained:int=p.level-before
	if gained<=0:return
	var room:int=STATS.size()*MAX_RANK-p.stat_points
	for stat in STATS:room-=rank(p,stat)
	var points:=clampi(room,0,gained)
	p.stat_points+=points
	var gold:int=(gained-points)*GOLD_PER_LEVEL
	if gold>0:world.shared.gold=int(world.shared.get("gold",0))+gold
	var news:=PackedStringArray()
	if points:news.append("+%d point%s"%[points,"" if points==1 else "s"])
	if gold:news.append("+%d crew gold"%gold)
	if before<LEGEND and p.level>=LEGEND:news.append("Two rune slots")
	for key in RUNES:
		if before<RUNES[key].level and p.level>=RUNES[key].level:news.append(RUNES[key].name+" rune")
	if caches(p.level)>caches(before):news.append("Cache ready")
	world.personal(id,"Level %d    ·    %s    ·    TAB"%[p.level,"   /   ".join(news)])
	world.broadcast("recv_fx",[p.position+Vector3.UP*1.2,Color("#7fe0c0"),"LEVEL %d"%p.level,"ability"])

## Shared kill experience for every living dwarf near the fight.
static func award_kill(world:Node,enemy:Dictionary)->void:
	var amount:=maxi(3,int(FortBalance.COST.get(enemy.kind,14))/2)
	if enemy.get("elite","")!="":amount*=3
	# A raider of the horde is a fifth of the fight, and a fifth of the experience.
	elif int(enemy.get("camp",-1))<0 and not FortEncounters.is_wild(int(enemy.get("camp",-1))):amount=maxi(1,roundi(float(amount)/FortBalance.HORDE))
	if enemy.kind=="Colossus" or enemy.kind in FortEncounters.DRAGONS:amount=90
	elif enemy.kind=="Kilnmaw":amount=70
	elif enemy.kind=="Chieftain":amount=45
	for id in world.players:
		var p:Node=world.players[id]
		if p.health<=0 or p.position.distance_to(enemy.node.position)>=34:continue
		award(world,int(id),amount+(1 if "lore" in p.rune else 0))
		if "spring" in p.rune and p.health<p.max_health and world._allow(id,"spring",2.):
			world._set_health(id,minf(p.max_health,p.health+4.))

static func spend(world:Node,id:int,stat:String)->void:
	if not world.multiplayer.is_server() or not world.players.has(id):return
	var p:Node=world.players[id]
	# Requests specify the full desired loadout or a sequential cache token.
	# Replaying a click cannot toggle the rune off or claim the next reward.
	if stat.begins_with("rune/"):
		var keys:=stat.trim_prefix("rune/")
		if keys!=p.rune and available(p.level,keys):
			p.rune=keys
			p.stats_revision+=1
		return
	if stat.begins_with("cache/") and stat.length()<=32:
		var parts:=stat.split("/")
		if parts.size()==3 and parts[1].is_valid_int() and parts[2].is_valid_int():
			claim(world,id,int(parts[1]),int(parts[2]))
		return
	if stat not in STATS:return
	if p.stat_points<=0:world.personal(id,"No stat points left. Earn experience by fighting, building and gathering.");return
	if rank(p,stat)>=MAX_RANK:world.personal(id,NAMES[stat]+" is already at its maximum of %d."%MAX_RANK);return
	p.stats[stat]=rank(p,stat)+1;p.stat_points-=1;p.stats_revision+=1
	p.apply_progression(p.backpack_level,p.relics,p.armor,p.progression_revision)
	if stat=="health":world._set_health(id,p.health+12)

static func state(p:Node)->Dictionary:
	return {"xp":p.xp,"level":p.level,"points":p.stat_points,"stats":p.stats.duplicate(),"stats_revision":p.stats_revision,"rune":p.rune,"legacy_claims":p.legacy_claims}

static func apply(p:Node,data:Dictionary)->void:
	if int(data.get("stats_revision",-1))<p.stats_revision:return
	var changed:bool=int(data.get("stats_revision",0))!=p.stats_revision
	p.xp=maxi(0,int(data.get("xp",0)))
	p.level=maxi(1,int(data.get("level",1)))
	p.legacy_claims=clampi(int(data.get("legacy_claims",0)),0,caches(p.level))
	var keys:=str(data.get("rune",""))
	p.rune=keys if available(p.level,keys) else ""
	var room:=STATS.size()*MAX_RANK
	p.stats={}
	var raw:Dictionary=data.get("stats",{})
	for stat in STATS:
		if raw.has(stat):p.stats[stat]=clampi(int(raw[stat]),0,MAX_RANK)
		room-=rank(p,stat)
	p.stat_points=clampi(int(data.get("points",0)),0,room)
	p.stats_revision=int(data.get("stats_revision",0))
	if changed:p.apply_progression(p.backpack_level,p.relics,p.armor,p.progression_revision)
