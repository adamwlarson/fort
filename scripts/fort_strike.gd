class_name FortStrike
extends RefCounted
## Fort 54: what a melee blow feels like. The host decides which step of a chain a swing is and what
## it hits; every machine plays the same clip, and the pause, jolt and thrown bodies are local.
## Seconds into each clip at which the blade arrives. Playback is scaled so that this moment is the
## weapon's windup, which is when the host resolves the hit.
const CONTACT:={"Axe_Swing":10/24.,"Swing_B":10/24.,"Swing_C":12/24.,"Heavy_Swing":17/24.,"Heavy_B":17/24.,"Thrust":.23}
const CHAINS:={
	"Axe":["Axe_Swing","Swing_B","Swing_C"],
	"Cleaver":["Axe_Swing","Swing_B","Swing_C"],
	"Runeblade":["Axe_Swing","Swing_B","Swing_C"],
	"Hammer":["Heavy_Swing","Heavy_B"],
	"Greatmaul":["Heavy_Swing","Heavy_B"],
	"Warpick":["Heavy_Swing","Heavy_B"],
	"Pike":["Thrust"],
}
## The next swing has to start this soon after the last one could have.
const GRACE:=.5
## The third blow of a light weapon lands later, hits harder and throws smaller raiders.
const FINISHER:={"windup":1.18,"damage":1.35,"knockback":2.4,"targets":1}
const HOLD:=[0.,.045,.075,.085]
const JOLT:=[0.,.22,.42,.55]
const CORPSES:=36
const REST:=6.0
const FLYING:=["Ashwing","Bombwing","Gloamwing","Emberdrake","Frostwyrm"]

static func light(weapon:String)->bool:
	return (CHAINS.get(weapon,[]) as Array).size()==3

static func finisher(weapon:String,step:int)->bool:
	return light(weapon) and step==2

## Host: which step this swing is, and remember it for the next.
static func advance(p:FortPlayer,clock:float,cooldown:float)->int:
	var chain:Array=CHAINS.get(p.weapon,[])
	var step:=0
	if chain.size()>1 and p.chain_weapon==p.weapon and clock<=p.chain_until:step=(p.chain_step+1)%chain.size()
	p.chain_weapon=p.weapon;p.chain_step=step;p.chain_until=clock+cooldown+GRACE
	return step

static func windup(weapon:String,step:int)->float:
	return float(GameData.WEAPONS[weapon].windup)*(FINISHER.windup if finisher(weapon,step) else 1.)

static func clip(weapon:String,step:int)->String:
	var chain:Array=CHAINS.get(weapon,["Axe_Swing"])
	return chain[clampi(step,0,chain.size()-1)]

static func power(weapon:String,step:int)->int:
	if finisher(weapon,step):return 2
	return 3 if weapon in ["Hammer","Greatmaul","Warpick"] else 1

## Everyone: the blow landed. The striker and whoever was struck hang for a few frames.
static func landed(w:FortWorld,id:int,struck:Array,strength:int)->void:
	if not w.players.has(id):return
	strength=clampi(strength,1,3)
	var p:FortPlayer=w.players[id]
	if not FortGraphics.shake:return
	p.hold=HOLD[strength]
	for enemy in struck:
		if w.enemies.has(enemy):w.enemies[enemy].hold=w.clock+HOLD[strength]*1.25
	if p.is_local_player():p.jolt(JOLT[strength]+.05*mini(struck.size(),4))

## Shake from something in the world, fading with distance.
static func quake(w:FortWorld,at:Vector3,strength:float,reach:float)->void:
	var p:=w.local_player()
	if not p or not FortGraphics.shake:return
	var near:=1.-clampf(p.position.distance_to(at)/reach,0.,1.)
	if near>0.:p.jolt(strength*near*near)

## Which way a raider goes down: onto its face if struck from behind, off its feet if the blow was
## heavy enough, otherwise onto its back. Arrows and towers barely push, so those are mixed.
static func death(anim:AnimationPlayer,facing:Vector3,push:Vector3,id:int)->String:
	push.y=0.
	if push.length()>9. and anim.has_animation("Death_C"):return "Death_C"
	if not anim.has_animation("Death_B"):return "Death"
	if push.length()<.6:return "Death_B" if id%2 else "Death"
	return "Death_B" if push.dot(facing)>0. else "Death"

## The fallen lie where they were thrown for a few seconds, then sink away. `push` is the last
## blow, so a hammer sends a small raider sliding and a giant simply drops.
static func fall(w:FortWorld,e:Dictionary,push:Vector3)->void:
	var body:Node3D=e.node
	for child in body.get_children():
		if child!=e.visual and child is Node3D:child.hide()
	# The scale a hit was still squashing goes back before the body comes to rest.
	var visual:Node3D=e.visual
	if visual.has_meta("hit_tween"):
		var squash:Tween=visual.get_meta("hit_tween")
		if squash and squash.is_valid():squash.kill()
		visual.scale=visual.get_meta("hit_scale",visual.scale)
	FortFire.restore(e,INF)
	if DisplayServer.get_name()=="headless":
		w.get_tree().create_timer(1.15).timeout.connect(body.queue_free)
		return
	for part in visual.find_children("*","GeometryInstance3D",true,false):part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for puffs in e.get("smoke",[]):puffs.visible=false
	push.y=0.
	var rest:=body.position+push.limit_length(16.)*.13
	if push.length_squared()>.05 and not FortSiege.clear(w,body.position,rest):rest=body.position
	var floor_y:=body.position.y
	var airborne:bool=e.kind in FLYING
	if airborne or rest.distance_squared_to(body.position)>.01:
		floor_y=w.castle.floor_at(Vector3(rest.x,body.position.y,rest.z)) if w.castle else FortGround.height(rest.x,rest.z)
		if not airborne and absf(floor_y-body.position.y)>.6:
			rest=body.position;floor_y=body.position.y
	var slide:=body.create_tween().set_parallel()
	slide.tween_property(body,"position:x",rest.x,.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	slide.tween_property(body,"position:z",rest.z,.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	slide.tween_property(body,"position:y",floor_y,clampf(sqrt(maxf(0.,body.position.y-floor_y)*.1),.1,.7) if airborne else .2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	w.fallen.append(body)
	body.set_meta("until",w.clock+REST)
	if e.get("big",false):body.set_meta("depth",3.2)
	if w.fallen.size()>(CORPSES if FortGraphics.level("shadows")>1 else CORPSES/3):bury(w.fallen.pop_front())

static func bury(body:Node3D)->void:
	if not is_instance_valid(body):return
	var sink:=body.create_tween()
	var depth:=float(body.get_meta("depth",1.1))
	sink.tween_property(body,"position:y",body.position.y-depth,maxf(1.1,depth*.6)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	sink.tween_callback(body.queue_free)

static func tick(w:FortWorld)->void:
	while not w.fallen.is_empty():
		var body:Variant=w.fallen[0]
		if is_instance_valid(body) and w.clock<float(body.get_meta("until",0.)):return
		w.fallen.pop_front()
		if is_instance_valid(body):bury(body)
