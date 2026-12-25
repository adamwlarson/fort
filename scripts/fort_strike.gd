class_name FortStrike
extends RefCounted
## Fort 54 and 57: melee, from the request to the blow. The host picks the move, the timing and who
## is struck; every machine shows it, and the pause, jolt and thrown bodies are local. The moves
## themselves are in FortMoves.
## Indexed by a move's `power`, 1 to 4.
const HOLD:=[0.,.045,.075,.085,.115]
const JOLT:=[0.,.22,.42,.55,.72]
const CORPSES:=36
const REST:=6.0
const FLYING:=["Ashwing","Bombwing","Gloamwing","Emberdrake","Frostwyrm"]
## How early a request may arrive. It buys no speed: the next move still waits its full turn.
const EARLY:=.1
## A lunge ends this far from the target's body.
const GAP:=1.
static var hinted:=false
static var hint_at:=0.

## The move that light or heavy leads to right now.
static func upcoming(p:FortPlayer,clock:float,heavy:bool)->String:
	return FortMoves.next(p.chain_move if p.chain_weapon==p.weapon and clock<=p.chain_until else "",heavy)

static func rest(p:FortPlayer,move:String)->float:
	return maxf(FortMoves.rest(p.weapon,move)*FortStats.cooldown_multiplier(p),FortMoves.windup(p.weapon,move)+.1)

static func remember(p:FortPlayer,clock:float,move:String)->void:
	p.chain_move=move;p.chain_weapon=p.weapon;p.chain_until=clock+rest(p,move)+FortMoves.GRACE

static func step(p:FortPlayer,move:String)->float:
	return 3.2 if move=="signature" and p.role_id==3 else float(FortMoves.MOVES[move].step)

# ------------------------------------------------------------------ requests (host)
static func flat(value:Variant)->Vector3:
	if not value is Vector3 or not value.is_finite():return Vector3.ZERO
	var v:=Vector3(value.x,0,value.z)
	return v.normalized() if v.length()>.01 else Vector3.ZERO

static func attack(w:FortWorld,p:FortPlayer,data:Dictionary)->void:
	var dir:=flat(data.get("direction",Vector3.FORWARD))
	if dir==Vector3.ZERO or p.mounted_ballista>=0:return
	var id:=p.peer_id
	var key:="%d/attack"%id
	var ready:=float(w.cooldowns.get(key,-100.))
	if w.clock<ready-EARLY:deny(w,p);return
	var heavy:bool=data.get("heavy") is bool and data.heavy and not FortMounts.riding(p.travel_mode)
	var move:=upcoming(p,w.clock,heavy)
	var charge:=0.
	if heavy and w.clock<=p.counter_until+.2:charge=1.;p.counter_until=-1.
	elif move=="smash" and p.charge_from>=0.:
		var claim:Variant=data.get("charge",0.)
		charge=clampf(minf(float(claim) if (claim is float or claim is int) and is_finite(claim) else 0.,(w.clock-p.charge_from+EARLY)/FortMoves.CHARGE_TIME),0.,1.)
	p.charge_from=-1.
	w.cooldowns[key]=maxf(w.clock,ready)+rest(p,move)*.97
	remember(p,w.clock,move)
	var windup:=FortMoves.windup(p.weapon,move)
	if move=="signature" and p.role_id==3:p.leap_until=w.clock+windup+.15
	w.delayed_hits.append({"id":id,"direction":dir,"when":w.clock+windup,"weapon":p.weapon,"move":move,"charge":charge})
	w.broadcast("recv_move",[id,move,p.position+dir,charge,windup])

## A client that already showed this move learns where its dwarf really stands.
static func deny(w:FortWorld,p:FortPlayer)->void:
	if p.is_local_player() or not w.get_parent().has_method("send_personal_event"):return
	w.get_parent().send_personal_event(p.peer_id,"strike_denied",{"move":p.chain_move,"chain":p.chain_until-w.clock,
		"wait":maxf(0.,float(w.cooldowns.get("%d/attack"%p.peer_id,-100.))-w.clock),"dodge":maxf(0.,p.dodge_ready-w.clock)})

static func charge(w:FortWorld,p:FortPlayer,data:Dictionary)->void:
	var on:bool=data.get("on") is bool and data.on
	if on==(p.charge_from>=0.):return
	if on:
		if not FortMoves.melee(p.weapon) or p.mounted_ballista>=0 or FortMounts.riding(p.travel_mode) or not w._allow(p.peer_id,"charge",.08):return
		# Time spent finishing the last swing does not count.
		p.charge_from=maxf(w.clock,float(w.cooldowns.get("%d/attack"%p.peer_id,-100.)))
	else:p.charge_from=-1.
	w.broadcast("recv_charge",[p.peer_id,on])

static func dodge(w:FortWorld,p:FortPlayer,data:Dictionary)->void:
	if p.mounted_ballista>=0 or FortMounts.riding(p.travel_mode):return
	if w.clock<p.dodge_ready-EARLY:deny(w,p);return
	var dir:=flat(data.get("direction"))
	var back:bool=dir==Vector3.ZERO or (data.get("back") is bool and data.back)
	if dir==Vector3.ZERO:dir=-p.visual_root.basis.z
	p.dodge_ready=maxf(w.clock,p.dodge_ready)+float(FortMoves.DODGE.cooldown)
	p.dodge_until=w.clock+float(FortMoves.DODGE.safe)
	break_off(w,p)
	w.broadcast("recv_dodge",[p.peer_id,dir,back])

## Host: a dodge takes back a blow that has not landed and frees the arms early.
static func break_off(w:FortWorld,p:FortPlayer)->void:
	p.dodge_paid=false;p.charge_from=-1.;p.leap_until=-1.
	p.chain_until=-1.
	if GameData.ranged(p.weapon):return
	for hit in w.delayed_hits.duplicate():
		if hit.id==p.peer_id and not GameData.ranged(hit.weapon):w.delayed_hits.erase(hit)
	w.cooldowns["%d/attack"%p.peer_id]=w.clock+float(FortMoves.DODGE.strike)

## Host: does this blow pass through a dodge? The first one each time earns the counter.
static func slips(w:FortWorld,p:FortPlayer)->bool:
	if w.clock<p.dodge_until:evade(w,p);return true
	return w.clock<p.leap_until

static func evade(w:FortWorld,p:FortPlayer)->void:
	if p.dodge_paid:return
	p.dodge_paid=true
	w.broadcast("recv_evaded",[p.peer_id])

# ------------------------------------------------------------------ the blow (host)
static func resolve(w:FortWorld,p:FortPlayer,direction:Vector3,weapon:String,move:String,charged:float)->void:
	var spec:Dictionary=FortMoves.MOVES[move]
	if move=="signature" and p.role_id==1:
		for ally:FortPlayer in w.players.values():
			if ally.health>0 and ally.health<ally.max_health and p.position.distance_to(ally.position)<8.:w._set_health(ally.peer_id,minf(ally.max_health,ally.health+12.))
	if w.vaults.inside(p.peer_id):
		w.vaults.strike(p,direction,weapon,false,move,charged);return
	var reach:=FortMoves.reach(weapon,move)
	var arc:=FortMoves.arc(weapon,move)
	var near:=[]
	for id in w.enemies_near(p.position,reach):
		if not w.enemies.has(id):continue
		var offset:Vector3=w.enemies[id].node.position-p.position
		if absf(offset.y)>2.2:continue
		offset.y=0
		var gap:=offset.length()
		if gap<reach and (gap<.3 or arc<=-1. or direction.dot(offset/gap)>arc):near.append([gap,int(id)])
	near.sort_custom(func(a,b):return a[0]<b[0])
	var limit:=FortMoves.targets(weapon,move)
	var struck:=[]
	var at:=p.position+direction*minf(reach*.6,2.2)+Vector3.UP*.9
	var blow:=(float(GameData.WEAPONS[weapon].damage)+(13. if p.role_id==0 else 0.)+(28. if weapon=="Hammer" and "Embermaul" in p.relics else 0.))*FortMoves.damage(weapon,move,charged)*p.weapon_power(weapon)
	var shove:=FortMoves.push(weapon,move,charged)
	var lift:=1.2 if move=="launch" or (move=="smash" and charged>=.99) else 0.
	for row in near:
		if struck.size()>=limit:break
		var id:int=row[1]
		if not w.enemies.has(id):continue
		var e:Dictionary=w.enemies[id]
		var pos:Vector3=e.node.position
		if not FortSiege.clear(w,p.position,pos):continue
		if struck.is_empty():at=pos+Vector3.UP*(1.4 if e.big else .9)
		if weapon=="Hammer" and "Embermaul" in p.relics:e.stun=maxf(e.stun,1.5)
		if weapon in ["Hammer","Greatmaul","Warpick","Runeblade"]:e.stun=maxf(e.stun,.2 if e.kind=="Colossus" else .75)
		if move=="signature" and p.role_id==0:
			e.stun=maxf(e.stun,.2 if e.kind=="Colossus" else 2.2);e.taunt=p.peer_id;e.taunt_until=w.clock+6.
		# A blow that goes all the way round throws them outward.
		var away:Vector3=direction if arc>=0. or row[0]<.3 else (direction*.35+(Vector3(pos.x-p.position.x,0,pos.z-p.position.z)/row[0])).normalized()
		# The lift only matters to a body: FortReel throws the living.
		w._damage_enemy(id,blow*(1.5 if weapon=="Warpick" and e.kind=="Shieldguard" else 1.),away*shove+Vector3.UP*lift)
		struck.append(id)
	if move=="signature" and p.role_id==2:_rocket(w,p,p.position+direction*2.2,blow*.4,struck)
	if not struck.is_empty():
		w.vaults.heal_on_hit(p)
		var living:=struck.filter(func(id):return w.enemies.has(id))
		if not living.is_empty():FortReel.react(w,living,"launch" if move=="smash" and charged>=.99 else str(spec.react),p.position,float(spec.power)*lerpf(1.,1.4,charged))
	w.broadcast("recv_landed",[p.peer_id,move,struck,at,charged])
	if weapon in ["Hammer","Greatmaul"]:w.broadcast("recv_fx",[p.position+direction*1.8,Color("#d4b47c"),"","hammer"])

## The Engineer's finisher bursts in front of the hammer.
static func _rocket(w:FortWorld,p:FortPlayer,center:Vector3,damage:float,struck:Array)->void:
	for id in w.enemies_near(center,3.4).duplicate():
		if not w.enemies.has(id):continue
		var offset:Vector3=w.enemies[id].node.position-center
		if offset.length()>3.4 or not FortSiege.clear(w,p.position,w.enemies[id].node.position):continue
		offset.y=0
		w._damage_enemy(int(id),damage,offset.normalized()*1.6)
		if not int(id) in struck:struck.append(int(id))

# ------------------------------------------------------------------ the lunge (the striker's machine)
## The raider a swing leans into: near where the player aims, and close enough to step to.
## {"key":what to follow,"at":where it is,"body":its radius}, or empty.
static func quarry(w:FortWorld,p:FortPlayer,aim:Vector3,move:String)->Dictionary:
	var reach:=FortMoves.reach(p.weapon,move)+step(p,move)+1.5
	var best:={};var score:=INF
	if w.vaults.local():
		for body in w.vaults.bodies():
			var worth:=_worth(p,aim,body.at,body.body,reach)
			if worth<score:score=worth;best=body
		return best
	for id in w.enemies_near(p.position,reach):
		if not w.enemies.has(id):continue
		var e:Dictionary=w.enemies[id]
		var at:Vector3=e.node.position
		if absf(at.y-p.position.y)>2.2:continue
		# Wildlife minds its own business unless it is what the player points at.
		var worth:=_worth(p,aim,at,.4,reach)+(2. if e.get("fauna",false) else 0.)
		if worth>=score or not FortSiege.clear(w,p.position,at):continue
		score=worth;best={"key":int(id),"at":at,"body":maxf(.3,FortNavigation.width(e.node)-.12)}
	return best

static func _worth(p:FortPlayer,aim:Vector3,at:Vector3,body:float,reach:float)->float:
	var offset:=Vector3(at.x-p.position.x,0,at.z-p.position.z)
	var gap:=offset.length()
	if gap>reach+body or gap<.05:return INF
	var facing:=aim.dot(offset/gap)
	# The cone opens up for someone already in the dwarf's face.
	if facing<(.45 if gap-body<2. else .8):return INF
	return gap+(1.-facing)*6.

## Where a followed target is now, or INF once it is gone.
static func whereabouts(w:FortWorld,target:Dictionary)->Vector3:
	if target.key is int:return w.enemies[target.key].node.position if w.enemies.has(target.key) else Vector3.INF
	return target.at

## Is there ground to stand on there? A lunge never leaves a wall or a platform.
static func footing(w:FortWorld,at:Vector3)->bool:
	if FortGround.height(at.x,at.z)>at.y-.7 and at.y<200.:return true
	var hit:=w.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*.6,at-Vector3.UP*.7,1))
	return not hit.is_empty()

# ------------------------------------------------------------------ what everyone sees
## The blow landed. The striker and whoever was struck hang for a few frames.
static func landed(w:FortWorld,id:int,struck:Array,strength:int)->void:
	if not w.players.has(id):return
	strength=clampi(strength,1,4)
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
	# A new world starts its clock again.
	if not hinted and (w.clock>=hint_at or w.clock<hint_at-1.):_hint(w)
	while not w.fallen.is_empty():
		var body:Variant=w.fallen[0]
		if is_instance_valid(body) and w.clock<float(body.get_meta("until",0.)):return
		w.fallen.pop_front()
		if is_instance_valid(body):bury(body)

## Once per sitting, when the first raider comes close: the buttons that are new to this fight.
static func _hint(w:FortWorld)->void:
	hint_at=w.clock+.5
	var p:=w.local_player()
	if not p or p.health<=0 or w.vaults.local() or not FortMoves.melee(p.weapon) or FortMounts.riding(p.travel_mode):return
	var near:=w._nearest_enemy(p.position,13.)
	if near<0 or FortEncounters.is_wild(int(w.enemies[near].get("camp",-1))):return
	hinted=true
	w.show_toast("Right click: heavy blow, hold to charge   ·   Q: dodge   ·   Left, left, right: launch",7.)
