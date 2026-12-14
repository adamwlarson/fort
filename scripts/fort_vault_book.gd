extends RefCounted
## Distances and damage areas are in XZ on the host. The floor painter consumes
## the very same discs, annuli and rectangles, including their exact safe holes.
const ORIGIN:=Vector3(0,820,0)
const LIMIT:=16.6
const GATES:=[Vector3(32,0,-43),Vector3(-84,0,63),Vector3(120,0,119)]
const NAMES:=["The Bell King","The Thorn Queen","The Star-Eater"]
const ROOMS:=["The Cinder Cathedral","The Briar Court","The Astral Orrery"]
const SIGIL:=["bell","thorn","star"]
const LIGHT:=["ffae46","63ffb9","94d9ff"]
const ACCENT:=["ff431e","e563b5","c16cff"]
const DARK:=["451726","0b3741","20173e"]
const LORE:=[
	"An empty suit of bronze keeps tolling for a city lost to fire. Leave the hammer’s shadow. Step inside the hollow rings.",
	"The gardens grew over their keeper. Cross the lanes of thorns and stay close when the wild roses close in.",
	"The creature coiled around the moon has eaten six suns. Slip between the spokes of its turning constellation."]
const LAST:=["The Final Toll","Crown of Thorns","Total Eclipse"]
const RARE:=["cinder","bloom","scale"]
const CIRCLE:=4.45
const RELICS:=["Crown of Embers","Briarheart","Star Compass"]
const POWER:=["+10% weapon damage","Heal 5 on a hit every 6s","+8% movement speed"]
const BOONS:=["Fury","Shelter","Second wind"]
const GIFTS:=["+25% damage","30% less damage","Dodge twice as often"]
const TRIALS:=["The Lantern Path","Wardbreak","Hunt of the Sentinels"]
const ORDERS:=["Touch the golden runes in order","Strike the ward crystals","Destroy the roaming sentinels"]
const TINT:=["ffc370","78ffce","b4cfff"]

static func flat(at:Vector3)->Vector2:return Vector2(at.x,at.z)
static func at(v:Vector2,height:=0.)->Vector3:return ORIGIN+Vector3(v.x,height,v.y)
static func ring(angle:float,r:float)->Vector2:return Vector2(sin(angle),cos(angle))*r
static func disc(p:Vector2,r:float,hole:=0.)->Array:return [p,Vector2.ZERO,r,hole,0.]
static func lane(p:Vector2,direction:Vector2,half_width:float,length:=26.)->Array:
	return [p,direction.normalized(),half_width,-1.,length]
static func danger(shape:Array,pos:Vector2)->bool:
	var v:Vector2=pos-shape[0]
	if shape[3]<0:return absf(v.cross(shape[1]))<=shape[2] and absf(v.dot(shape[1]))<=shape[4]
	return v.length_squared()<=shape[2]*shape[2] and v.length_squared()>=shape[3]*shape[3]

static func clean()->Dictionary:
	return {"found":0,"depth":[0,0,0],"wins":[0,0,0],"best":[0,0,0],"relics":{},"active":{}}

static func valid(data:Variant)->bool:
	if not data is Dictionary:return false
	if data.is_empty():return true
	if not data.get("found") is int or data.found<0 or data.found>7:return false
	for field in ["depth","best","wins"]:
		if not data.get(field) is Array or data[field].size()!=3:return false
		for value in data[field]:
			if not value is int or value<0 or value>100000000:return false
	for i in 3:
		if data.depth[i]>20 or (data.depth[i]>0 and data.wins[i]==0):return false
	for field in ["relics","active"]:
		if not data.get(field) is Dictionary:return false
		for slot in data[field]:
			if not slot is int or slot<0 or slot>=GameData.MAX_PLAYERS:return false
			var v:Variant=data[field][slot]
			if not v is int or v<0 or v>(7 if field=="relics" else 2):return false
			if field=="active" and (int(data.relics.get(slot,0))&(1<<v))==0:return false
	return true

static func reward(i:int,depth:int,united:=false)->Dictionary:
	var fee:={"gold":12+depth*6,"crystal":4+depth*2}
	fee[["copper","leather","mithril"][i]]=3+depth
	fee[["iron","resin","aether"][i]]=2+depth
	if united:fee[RARE[i]]=1+int(depth/5)
	return fee

static func fortune(i:int,depth:int)->int:return 75+40*i+depth*25
