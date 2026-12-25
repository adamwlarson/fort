class_name FortMoves
extends RefCounted
## Fort 57: every melee move, what it does and how it chains. Light on left click, heavy on right.
##   light, light, light          three swings, the last one the hardest
##   light, heavy                 SWEEP: a wide spin that clears a crowd
##   light, light, heavy          LAUNCH: throws small raiders into the air
##   light, light, light, heavy   SIGNATURE: the finisher of the dwarf's class
##   heavy (hold)                 SMASH: the longer it is held, the harder it lands
const BLADES:=["Axe","Cleaver","Runeblade"]
const MAULS:=["Hammer","Greatmaul","Warpick"]
const LIGHTS:=["light1","light2","light3"]
## `windup` and `rest` multiply the weapon's own windup and cooldown. `rest` is the time from the
## start of this move until the next may begin. `step` is metres carried forward toward the target.
## `arc` is the lowest dot product with the aim that still connects (-1 is all round).
## `power` drives the feel: 1 light, 2 strong, 3 heavy, 4 signature.
const MOVES:={
	"light1":{"windup":1.,"rest":.84,"damage":1.,"push":1.,"targets":0,"arc":.1,"reach":0.,"step":.7,"power":1,"react":"stagger"},
	"light2":{"windup":.95,"rest":.84,"damage":1.,"push":1.,"targets":0,"arc":.1,"reach":0.,"step":.7,"power":1,"react":"stagger"},
	"light3":{"windup":1.18,"rest":1.32,"damage":1.35,"push":2.4,"targets":1,"arc":.1,"reach":.2,"step":1.3,"power":2,"react":"knock"},
	"sweep":{"windup":1.35,"rest":1.2,"damage":1.2,"push":2.6,"targets":5,"arc":-1.,"reach":.5,"step":.5,"power":3,"react":"knock"},
	"launch":{"windup":1.25,"rest":1.1,"damage":1.95,"push":1.2,"targets":2,"arc":.1,"reach":.3,"step":1.1,"power":3,"react":"launch"},
	"smash":{"windup":.8,"rest":1.3,"damage":1.25,"push":2.2,"targets":2,"arc":0.,"reach":.4,"step":1.2,"power":3,"react":"knock"},
	"signature":{"windup":1.5,"rest":1.35,"damage":2.95,"push":3.,"targets":8,"arc":-1.,"reach":1.6,"step":1.4,"power":4,"react":"launch"},
}
## A full charge doubles a smash and turns its reaction into "launch". A chain heavy struck out of a
## perfect dodge counts as charged too, for a smaller bonus. Neither ever pushes harder than SHOVE.
const CHARGE_TIME:=.9
const CHARGE_BONUS:=2.
const COUNTER_BONUS:=1.4
const COUNTER_TIME:=2.
const SHOVE:=1.4
## The next move has to start this soon after the last one could have.
const GRACE:=.55
const DODGE:={"time":.5,"safe":.36,"cooldown":.85,"distance":4.6,"strike":.4}
## Mauls and pikes used to have no harder third blow; their big moves gain a little less.
const HEAVY_SHARE:=.88
## The first blows of a hammer must not throw a raider out of reach of the next one.
const TAP:={"Hammer":.4,"Greatmaul":.72}
## What to play when a dwarf file does not have the clip.
const STAND_IN:={"Heavy_C":"Heavy_Swing","Thrust_B":"Thrust","Thrust_C":"Thrust"}
## These move the legs themselves, so the stride is not laid over them.
const WHOLE_BODY:=["Sweep","Launch","Smash","Pike_Sweep","Pike_Launch","Pike_Smash","Signature","Pike_Signature","Roll","Backstep"]
## Seconds into each clip at which the blow arrives. Playback is scaled so that this is the windup.
const CONTACT:={
	"Axe_Swing":10/24.,"Swing_B":10/24.,"Swing_C":12/24.,
	"Heavy_Swing":17/24.,"Heavy_B":17/24.,"Heavy_C":17/24.,
	"Thrust":.23,"Thrust_B":.23,"Thrust_C":9/24.,
	"Sweep":12/24.,"Launch":11/24.,"Smash":5/24.,
	"Pike_Sweep":12/24.,"Pike_Launch":11/24.,"Pike_Smash":5/24.,
	"Signature":14/24.,"Pike_Signature":14/24.,
}
## "Signature" has the same name in every dwarf file and a different performance in each.
const SIGNATURES:=["SHIELD BASH","BELL TOLL","ROCKET HAMMER","WHIRLING LEAP"]

static func melee(weapon:String)->bool:
	return weapon in BLADES or weapon in MAULS or weapon=="Pike"

## What pressing light or heavy leads to after `last` ("" when no chain is running).
static func next(last:String,heavy:bool)->String:
	if not heavy:
		var at:=LIGHTS.find(last)
		return LIGHTS[(at+1)%3]
	return {"light1":"sweep","light2":"launch","light3":"signature"}.get(last,"smash")

static func clip(weapon:String,move:String)->String:
	var at:=LIGHTS.find(move)
	if at>=0:
		if weapon=="Pike":return ["Thrust","Thrust_B","Thrust_C"][at]
		return (["Heavy_Swing","Heavy_B","Heavy_C"] if weapon in MAULS else ["Axe_Swing","Swing_B","Swing_C"])[at]
	return ("Pike_" if weapon=="Pike" else "")+move.capitalize()

static func charge_clip(weapon:String)->String:
	return "Pike_Charge" if weapon=="Pike" else "Charge"

static func windup(weapon:String,move:String)->float:
	# Mauls already wind up slowly, so their special moves take a little less of it.
	var base:=float(GameData.WEAPONS[weapon].windup)
	if not move in LIGHTS:base=clampf(base,.26,.46)
	return base*float(MOVES[move].windup)

static func rest(weapon:String,move:String)->float:
	return maxf(float(GameData.WEAPONS[weapon].cooldown)*float(MOVES[move].rest),windup(weapon,move)+.12)

## How hard a move hits, against one plain blow of the same weapon.
static func damage(weapon:String,move:String,charge:=0.)->float:
	var bonus:=lerpf(1.,CHARGE_BONUS if move=="smash" else COUNTER_BONUS,clampf(charge,0.,1.))
	return float(MOVES[move].damage)*(1. if weapon in BLADES or move in ["light1","light2"] else HEAVY_SHARE)*bonus

## How far it sends a raider, in the units of _damage_enemy.
static func push(weapon:String,move:String,charge:=0.)->float:
	var base:=float(GameData.WEAPONS[weapon].get("knockback",3. if weapon=="Hammer" else .45))
	if move in ["light1","light2"]:return base*float(TAP.get(weapon,1.))
	# Anything but a tap moves a raider, even from a light axe.
	if not move in LIGHTS:base=maxf(base,.65)
	return minf(base*float(MOVES[move].push),maxf(base,3.4))*lerpf(1.,SHOVE,clampf(charge,0.,1.))

static func reach(weapon:String,move:String)->float:
	return float(GameData.WEAPONS[weapon].range)+float(MOVES[move].reach)

## Pike thrusts are long and narrow; everything else sweeps.
static func arc(weapon:String,move:String)->float:
	return .9 if weapon=="Pike" and move in LIGHTS else float(MOVES[move].arc)

static func targets(weapon:String,move:String)->int:
	var base:=int(GameData.WEAPONS[weapon].get("targets",5 if weapon=="Hammer" else 3))
	return base if move in LIGHTS and not weapon in BLADES else base+int(MOVES[move].targets)

## The clip this dwarf really has for a move, today's swings standing in for missing ones.
static func playable(anim:AnimationPlayer,weapon:String,move:String,riding:=false)->String:
	var want:=clip(weapon,move)
	if riding and anim.has_animation("Ride_"+want):return "Ride_"+want
	if riding or not anim.has_animation(want):
		want=str(STAND_IN.get(want,want))
		if riding or not anim.has_animation(want):
			if weapon=="Pike":want="Thrust"
			elif weapon in MAULS:want="Heavy_B" if move in ["light2","sweep"] else "Heavy_Swing"
			else:want={"light2":"Swing_B","sweep":"Swing_B","light1":"Axe_Swing","smash":"Heavy_Swing"}.get(move,"Swing_C")
		if riding:
			if not anim.has_animation("Ride_"+want):want=clip(weapon,"light1")
			if anim.has_animation("Ride_"+want):return "Ride_"+want
	return want
