class_name FortBalance
extends RefCounted

# Threat points, not hit points: specialists consume a larger part of each assault.
const COST := {"Raider":10,"EmberRunner":13,"Brute":30,"Ashwing":18,"Sapper":25,"Cinderlobber":30,"Bombwing":35,"FireArcher":22,"Shieldguard":24,"Prowler":16,"Hexer":32,"Briarhart":32,"Gloamwing":38,"Thornshield":31,"Thornseer":35,"Briarhound":18,"Kilnmaw":120}
const CREW := [1.0,1.75,2.6,3.5,4.45,5.45,6.5,7.6]
const FRONT_NAMES := ["SOUTH","EAST","NORTH","WEST"]
## Fort 34: the horde. Every raid brings HORDE times as many raiders as it did in Fort 33,
## each with RAIDER_HP of the health and RAIDER_DAMAGE of the bite on the first night. Both
## then climb every night (HP_GROWTH, DAMAGE_GROWTH), so by night ten a single raider is about
## as tough as it was before there were five of it. These five numbers are the whole dial.
const HORDE := 5
const RAIDER_HP := .6
const RAIDER_DAMAGE := .5
const HP_GROWTH := .05
const DAMAGE_GROWTH := .03
## Health and damage of one raider on a given night, relative to Fort 33.
static func toughness(night:int)->float:return RAIDER_HP*(1.0+HP_GROWTH*maxi(0,night-1))
static func bite(night:int)->float:return RAIDER_DAMAGE*(1.0+DAMAGE_GROWTH*maxi(0,night-1))
## The most raiders alive at once: the usual ceiling, and the ceiling against a very strong fort.
## Fort 54 brought both down from 500 and 700, which even fast machines could not draw smoothly.
const ACTIVE_LIMIT := 60*HORDE
const SURGE_LIMIT := 80*HORDE

## The introductory night: two towers' worth of stock for everyone, and extra dwarves add bodies
## more slowly than they do later.
static func opening(crew:int)->int:
	var helpers:=clampi(crew,1,GameData.MAX_PLAYERS)-1
	return 1470+375*helpers+60*helpers*helpers

## Fort 54: night two used to be three to five times night one, and the first crews to try it
## were overrun at once. It is now SECOND_NIGHT times night one, and nights two to SETTLED climb
## by an even step each time until they meet the full curve. From SETTLED on nothing changed.
const SECOND_NIGHT:=1.8
const SETTLED:=5
static func budget(night:int,hearth:int,crew:int)->int:
	if night>=SETTLED:return full_budget(night,hearth,crew)
	var first:=opening(crew)*(1+.1*(clampi(hearth,1,GameData.MAX_HEARTH)-1))
	if night<=1:return roundi(first)
	var second:=first*SECOND_NIGHT
	var settled:=float(full_budget(SETTLED,hearth,crew))
	return roundi(second*pow(settled/second,float(night-2)/(SETTLED-2)))

static func full_budget(night:int,hearth:int,crew:int)->int:
	var n:=mini(29,maxi(0,night-1))
	return roundi((70+18*n+4*n*n+maxi(0,night-30)*80)*10*CREW[clampi(crew,1,GameData.MAX_PLAYERS)-1]*(1+.1*(clampi(hearth,1,GameData.MAX_HEARTH)-1)))*HORDE

## Fort 31: how much fort the crew has built. Towers count by kind and upgrade level,
## walls, castle rooms and building pieces a little each.
const TOWER_WEIGHT := {"CookingPot":.2,"Watchtower":1.0,"Ballista":1.2,"Mender":.8,"SentryCannon":1.2,"StormSpire":2.0,"FrostMortar":2.0,"Embercoil":2.5,"GravityWell":3.0,"Sunlance":4.0}
static func strength(world:FortWorld)->float:
	var towers:=0.0;var walls:=0.0
	for d in world.defenses.values():
		if d.get("temporary",false) or FortConstruction.foundation(d):continue
		if FortPlacement.is_wall(d.kind):walls+=1.0+.5*(int(d.get("level",1))-1)
		else:towers+=10.0*float(TOWER_WEIGHT.get(d.kind,1.0))*(1.0+.5*(int(d.get("level",1))-1))
	var rooms:=0.0
	if world.castle:
		for room in world.castle.rooms.values():
			if room.complete and str(room.kind)!="Keep":rooms+=6.0
	var pieces:=minf(40.0,world.pieces.pieces.size()*.15) if world.pieces else 0.0
	return towers+minf(walls,70.0)+rooms+pieces

## The raid grows with the fort. A modest fort for its hearth tier is free; beyond that every
## 400 points of strength is another full raid, up to two and a quarter times the base.
static func pressure(fort_strength:float,hearth:int)->float:
	return 1.0+clampf((fort_strength-(60.0+60.0*hearth))/400.0,0.0,1.25)

static func active_cap(night:int,crew:int)->int:
	crew=clampi(crew,1,GameData.MAX_PLAYERS)
	return mini(ACTIVE_LIMIT,_crowd(night,crew))

static func _crowd(night:int,crew:int)->int:
	return mini(100*HORDE,roundi(22+(crew-1)*12+maxi(0,night-1)*(3+crew*.5))*HORDE)

## Where the smaller ceiling holds a late raid back, each raider counts for more instead: this
## much more health, bite and threat than one of the old, larger crowd.
static func mass(night:int,crew:int,power:=1.0)->float:
	if night<SETTLED:return 1.0
	crew=clampi(crew,1,GameData.MAX_PLAYERS)
	var surge:=1.0+(power-1.0)*.4
	return maxf(1.0,minf(140.0*HORDE,_crowd(night,crew)*surge)/minf(SURGE_LIMIT,active_cap(night,crew)*surge))

static func fronts(night:int,crew:int)->int:
	return mini(4,clampi(crew,1,4)+(1 if crew==1 and night>=6 else 0))

static func category(kind:String)->String:
	return "bombard" if kind in ["Cinderlobber","Bombwing","FireArcher"] else kind

static func special_cap(kind:String,night:int,crew:int)->int:
	match category(kind):
		# One to learn from on the night they first appear.
		"Briarhart":return 1 if night<=2 else mini(5,crew+1)
		"Gloamwing":return mini(3,crew)
		"Hexer":return crew*HORDE
		"Shieldguard":return (crew+2)*HORDE
		"Sapper":return crew*HORDE
		"bombard":return ((1 if night<7 else 2) if crew==1 else crew+1)*HORDE
		"Brute":return (crew+1+int(night/4))*HORDE
		"Ashwing":return (crew+1+int(night/3))*HORDE
	return SURGE_LIMIT

static func pool(night:int)->Array[String]:
	var result:Array[String]=["Raider","Raider","Raider","Raider","Raider","Raider","Raider","Raider","EmberRunner","EmberRunner"]
	if night>=2:result.append_array(["Brute","Brute","Ashwing","Ashwing","Briarhart"])
	if night>=3:result.append_array(["Sapper","Cinderlobber","FireArcher","Gloamwing"])
	if night>=4:result.append("Bombwing")
	if night>=6:result.append("Prowler")
	if night>=8:result.append("Shieldguard")
	if night>=12:result.append("Hexer")
	return result

static func camp(tier:int,crew:int)->Dictionary:
	crew=clampi(crew,1,GameData.MAX_PLAYERS)
	return {"crew":crew,"escorts":crew,"boss_hp":(650.0+tier*100)*(.65+.35*(crew-1)),"guard_hp":(100.0+tier*20)*(1+.08*(crew-1))}

static func wilderness_multiplier(crew:int)->float:return [1.0,1.3,1.65,2.0,2.35,2.7,3.05,3.4][clampi(crew,1,GameData.MAX_PLAYERS)-1]
static func colossus_multiplier(crew:int)->float:return [.8,1.25,1.7,2.2,2.7,3.2,3.7,4.2][clampi(crew,1,GameData.MAX_PLAYERS)-1]

static func work_multiplier(crew:int)->float:return 1.25 if crew==1 else 1.0
