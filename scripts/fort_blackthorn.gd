extends RefCounted
## One campaign per expedition. The encounter registry owns discovery, reset,
## crew scaling, terrain, and treasure. Only the host advances the campaign.
const Art=preload("res://scripts/fort_blackthorn_scene.gd")
const KEEP:=202
const MARSHAL:=2000000+KEEP*16
const KINDS:=["Thornshield","Thornseer","Briarhound","Vargan"]
const NAMES:=["Thornshield","Thornseer","Briarhound","VARGAN   /   THE RED MARSHAL"]
const HP:=[159.,83.,63.,860.]
const SPEED:=[2.43,2.87,4.9,2.96]
const HEIGHT:=[2.39,2.14,1.46,3.83]
const POSTS:=[Vector3(-2.,0.,3.4),Vector3(1.,0.,2.),Vector3(2.4,0.,3.),Vector3(-2.,0.,-2.),Vector3(3.,0.,-3.4),Vector3(-3.5,0.,-3.),Vector3(2.,0.,0.),Vector3(0.,0.,-2.),Vector3(-2.,0.,0.)]
var w:FortWorld
var art:=Art.new()
var rank:=0
var freed:=false
var stormed:=false
var held:=false
var rallied:=false
var alarm:Dictionary={}

func _init(world:FortWorld)->void:w=world
func state()->Dictionary:return {"rank":rank,"freed":freed,"stormed":stormed,"held":held,"rallied":rallied}
static func valid(data:Variant)->bool:
	if not data is Dictionary:return false
	if data.is_empty():return true
	if not data.get("rallied",false) is bool:return false
	return data.get("rank") is int and data.rank>=0 and data.rank<=2 and data.get("freed") is bool and data.get("stormed") is bool and data.get("held") is bool and (not data.held or (data.freed and data.stormed))

func receive(data:Dictionary)->void:
	rank=data.get("rank",0);freed=data.get("freed",false)
	stormed=data.get("stormed",false);held=data.get("held",false);rallied=data.get("rallied",false)

func keep()->Dictionary:return w.encounters.sites.get(KEEP,{})

## The old outpost was open where the keep now has towers and ramparts.
## Move only old actors whose saved coordinates intersect a new solid.
func legacy_position(pos:Vector3)->Vector3:
	var site:=keep()
	if site.is_empty() or site.get("razed",false):return pos
	var base:Vector3=site.node.position
	var q:=pos-base
	if absf(q.y)>11. or maxf(absf(q.x),absf(q.z))>9.:return pos
	var dx:=absf(q.x);var dz:=absf(q.z)
	var tower:=Vector2(dx-6.,dz-6.).length()<2.51
	var wall:bool=(absf(dx-6.)<1.46 and dz>1.16) or (absf(dz-6.)<1.58 and dx>1.16)
	var cage:=absf(q.x-Art.PRISON.x)<1.58 and absf(q.z-Art.PRISON.z)<1.58
	if tower or wall or cage or (absf(q.z-6.)<1.46 and q.y>1.5):
		return base+Vector3(0.,.16,8.4)
	return pos

func refresh()->void:
	var site:=keep()
	if not site.is_empty():art.refresh(site,freed,held,rank)

func objective(p:FortPlayer)->String:
	var site:=keep()
	if site.is_empty() or site.get("razed",false) or p.position.distance_to(site.node.position)>27.:return ""
	if held:return "BRIARWATCH   ·   Hearth territory   /   +3 iron each dawn"
	if site.phase=="claimed":return ""
	if site.phase=="cleared":return "BRIARWATCH   ·   Raise the banner at the north chest"
	var boss:Dictionary=w.enemies.get(MARSHAL,{})
	if boss.get("kind")=="Vargan":
		var cue:="Break the reserves" if rallied and not freed else "Dodge the red ground"
		if art.warnings.has(MARSHAL):cue=art.warnings[MARSHAL].get_meta("cue")
		return "VARGAN   /   %d%%     ✦     %s"%[ceili(boss.hp/boss.max_hp*100),cue]
	if stormed:return "BRIARWATCH   ·   Clear the last of the guard"
	return "BRIARWATCH   /   %s"%("Break the patrol" if freed else "Rescue Mira or challenge the patrol")
func changed()->void:
	w.encounters.revision+=1
	refresh()

func dawn()->void:
	var site:=keep()
	if site.is_empty():return
	if held:
		w.shared.iron+=3
		w.broadcast("recv_loot",["Mira’s supply train",{"iron":3},[],{}])
	elif not site.get("razed",false) and not stormed and not freed and rank<2 and site.phase!="claimed":
		rank+=1;changed()

func prompt(p:FortPlayer)->String:
	var site:=keep()
	if site.is_empty() or site.get("razed",false) or held:return ""
	if not freed and site.phase!="claimed" and p.position.distance_to(site.node.position+Art.PRISON)<2.85:
		return "E   Free Mira   ·   Heal the crew" if rallied else "E   Free Mira   ·   Stop reinforcements"
	if p.position.distance_to(site.chest.global_position)<3.:
		if site.phase=="cleared" and stormed:return "E   Raise the Hearth banner   ·   +3 iron each dawn"
		if site.phase=="active":return "Defeat Vargan and his guard to take Briarwatch"
	return ""

func rescue(p:FortPlayer)->bool:
	var site:=keep()
	if freed or site.is_empty() or site.get("razed",false) or site.phase=="claimed":return false
	if p.health<=0 or p.position.distance_to(site.node.position+Art.PRISON)>=2.85:return false
	freed=true;changed()
	w.broadcast("recv_fx",[p.position,Art.JADE,"MIRA FREED","ability"])
	for ally in w.players.values():
		if ally.health>0 and ally.position.distance_to(site.node.position)<30:
			w._set_health(ally.peer_id,minf(ally.max_health,ally.health+35.))
	w.broadcast("recv_notice",["MIRA   /   Stand together! I’ve healed your crew." if rallied else "MIRA   /   I cut the signal ropes. No reinforcements!"])
	return true

func claim()->void:
	held=true;freed=true;rank=0
	changed()
	w.broadcast("recv_fx",[keep().node.position,Art.JADE,"BRIARWATCH RECLAIMED","crown_complete"])

func roster(id:int,crew:int)->Array[String]:
	var list:Array[String]=[]
	if id==KEEP and stormed:return ["Vargan"]
	for i in 1+crew:
		list.append(["Thornshield","Thornseer","Briarhound"][(i if id!=102 else i*2)%3])
	return list

func reinforcements(site:Dictionary)->Array[String]:
	var list:Array[String]=[]
	if not freed:
		for i in 1+rank+int((site.crew-1)/3):list.append("Briarhound" if i%2==0 else "Thornseer")
	return list

func garrison(site:Dictionary,first:int,units:Array[String])->void:
	var crew:int=site.crew
	var id:int=site.spec.id
	for i in units.size():
		var kind:=units[i]
		var index:=KINDS.find(kind)
		var hp:float=HP[index]*(1.+.12*(site.spec.tier-2))
		if kind=="Vargan":hp*=1.+(crew-1)*.52
		else:hp*=1.+(crew-1)*.085
		var slot:=first+i
		var pos:Vector3=site.node.position+POSTS[slot%POSTS.size()]
		if kind=="Vargan":pos=site.node.position+Vector3(0,0,-1.8)
		w.broadcast("recv_enemy",[2000000+id*16+slot,kind,pos,hp,-1000-id])
		var e:Dictionary=w.enemies[2000000+id*16+slot]
		e.post=slot%4
		if units[0]=="Thornshield":e.leader=2000000+id*16+first

func challenge(site:Dictionary)->bool:
	if stormed:return false
	stormed=true
	var list:Array[String]=["Vargan"]
	garrison(site,0,list)
	changed()
	w.broadcast("recv_notice",["VARGAN   /   Step inside the jade ring. Evade the red shockwave!"])
	w.broadcast("recv_fx",[site.node.position,Art.RED,"THE RED MARSHAL","ability"])
	return true

func muster()->void:
	var site:=keep()
	if site.is_empty() or site.phase!="active" or rallied:return
	var reserves:=reinforcements(site)
	var count:=0
	for other in w.enemies.values():
		if other.camp<=-1000 and not other.get("fauna",false):count+=1
	reserves.resize(mini(reserves.size(),maxi(0,24-count)))
	rallied=true;changed()
	if reserves.is_empty():return
	garrison(site,1,reserves)
	w.broadcast("recv_notice",["BLACKTHORN   /   Vargan called the reserves!"])

func dress(e:Dictionary)->void:
	var index:=KINDS.find(e.kind)
	e.speed=SPEED[index]
	e.aim_height=HEIGHT[index]*.49
	e.label.text=NAMES[index]
	e.label.position.y=HEIGHT[index]
	e.label.visibility_range_end=48. if index==3 else 17.
	e.label.font_size=21 if index==3 else 15
	e.label.modulate=Color("ffd887") if index==3 else Color("f2c7ae")
	e.legion=true

# Reserve a group from the same pulse budget, with no additional spawn slots.
# One unit is the pivot for each group. Saved IDs keep these links on reload.
func packet(d:FortRaidDirector,counts:Dictionary,due:int)->bool:
	if d.night<3 or d.pulse<1 or d.pulse_spent>0 or (held and d.night%3!=0):return false
	if d.pulse!=1 and (rank<2 or d.pulse!=d.pulses-1):return false
	var units:=["Thornshield","Thornseer","Briarhound"]
	if d.night>=6:units.append("Briarhound")
	var cost:=0
	for kind in units:cost+=int(FortBalance.COST[kind])
	if d.allowance<cost or counts.all+units.size()>w.raid_cap():return false
	if due<cost:return true
	var lanes:=d.lanes()
	# Pressure a less defended announced front, never an unannounced one.
	var lane:int=lanes[d.sequence%lanes.size()]
	var best:=INF
	for n in lanes:
		var cover:=0.
		for def in w.defenses.values():
			if FortSiegeIndicators.sector(def.node.position)==n:cover+=1.+float(def.get("level",1))
		if cover<best:best=cover;lane=n
	var angle:=lane*PI*.5+d.rng.randf_range(-.31,.31)
	var leader:=w.next_enemy_id
	for i in units.size():
		var kind:String=units[i]
		var spread:float=[0.,.041,-.115,.118][i]
		if not w._spawn_enemy(kind,angle+spread):break
		var e:Dictionary=w.enemies[w.next_enemy_id-1]
		e.leader=leader;e.flank=1 if i==2 else -1
		var price:int=FortBalance.COST[kind]
		d.pulse_spent+=price;d.spent+=price;d.sequence+=1
		d.metrics.spent_threat=d.spent;d.metrics.spawned+=1
	if w.enemies.has(leader):
		w.broadcast("recv_notice",["BLACKTHORN   /   %s   ·   Break their shield to scatter the pack"%FortBalance.FRONT_NAMES[lane]])
	return true

func fallen(id:int,e:Dictionary)->void:
	if e.kind not in ["Thornshield","Vargan"]:return
	for n in w.enemies_near(e.node.position,14.):
		if not w.enemies.has(n) or n==id:continue
		var ally:Dictionary=w.enemies[n]
		if not ally.has("legion") or ally.camp!=e.camp or ally.get("leader",id)!=id or ally.kind=="Vargan":continue
		if ally.node.position.distance_to(e.node.position)>14.:continue
		interrupt(n,ally)
		ally.flee=w.clock+2.7;ally.danger=e.node.position;ally.think_next=0.
		ally.erase("swing_target")
	w.broadcast("recv_fx",[e.node.position+Vector3.UP,Art.JADE,"RANKS BROKEN","ability"])

func covered(e:Dictionary)->bool:
	if e.kind!="Thornseer":return false
	for n in w.enemies_near(e.node.position,5.):
		var ally:Dictionary=w.enemies.get(n,{})
		if ally.is_empty() or ally.kind!="Thornshield" or ally.camp!=e.camp or ally.stun>0 or ally.hp<=0:continue
		if ally.node.position.distance_squared_to(e.node.position)<20.25 and FortSiege.clear(w,ally.node.position,e.node.position):return true
	return false

func interrupt(id:int,e:Dictionary)->void:
	if e.has("briar_cast"):
		w.broadcast("recv_briar",[id,"",Vector3.ZERO,0.])
		e.erase("briar_cast")
		e.cool=w.clock+1.3
		e.attack=0.
	e.erase("bite_id")

func start_cast(id:int,e:Dictionary,kind:String,point:Vector3,heading:=0.)->void:
	var delay:float=Art.SHAPES[kind][2]
	e.briar_heading=heading
	e.briar_cast=kind;e.briar_point=point;e.briar_at=w.clock+delay
	e.moving=false;e.node.velocity=Vector3.ZERO
	e.erase("swing_target")
	w.broadcast("recv_briar",[id,kind,point,delay,heading])

static func inside_cast(kind:String,offset:Vector3,heading:float)->bool:
	var shape:Array=Art.SHAPES[kind]
	if absf(offset.y)>2.45:return false
	if kind=="cross":
		var q:=offset.rotated(Vector3.UP,-heading)
		return minf(absf(q.x),absf(q.z))<=Art.HALF_WIDTH and maxf(absf(q.x),absf(q.z))<=shape[1]
	var radius:=Vector2(offset.x,offset.z).length()
	return radius>=shape[0] and radius<=shape[1]

func land(e:Dictionary)->void:
	var kind:String=e.briar_cast
	var point:Vector3=e.briar_point
	var boss:bool=e.kind=="Vargan"
	e.erase("briar_cast")
	e.cool=w.clock+((1.52 if e.hp<e.max_hp*.5 else 2.32) if boss else 3.5)
	e.attack=1.18
	for p:FortPlayer in w.players.values():
		if p.health<=0 or not inside_cast(kind,p.position-point,e.briar_heading):continue
		if not FortNavigation.clear(w,e.node.position,p.position,.12):continue
		var hit:=25. if boss else 13.
		w._set_health(p.peer_id,p.health-hit*(FortBalance.bite(w.wave) if e.camp==-1 else 1.))
	if kind=="cross":
		for j in 4:
			var ray:=Vector3.BACK.rotated(Vector3.UP,e.briar_heading+j*PI*.5)
			w.broadcast("recv_fx",[point,Art.RED,"","wild_impact",point+ray*8.9])
	else:w.broadcast("recv_fx",[e.node.position,Art.RED,"","wild_impact",point])

func direct(e:Dictionary,p:FortPlayer)->void:
	var pos:Vector3=e.node.position
	var d:float=pos.distance_to(p.position)
	var axis:Vector3=p.position-pos;axis.y=0.;axis=axis.normalized()
	var side:Vector3=axis.cross(Vector3.UP)*e.get("flank",1)
	e.focus=p.peer_id;e.dest=p.position
	if e.kind=="Vargan":
		if d>=8.8 and d<21. and w.clock>=float(e.get("cool",0.)):
			start_cast(e.node.get_meta("enemy_id"),e,"thorn",p.position)
		elif d<8.8 and w.clock>=float(e.get("cool",0.)):
			var cast:String=e.get("last_pattern","")
			var next:="crown"
			if cast=="crown" and d<5.5:next="quake"
			if e.hp<=e.max_hp*.5 and (cast=="quake" or (cast=="crown" and d>=5.5)):next="cross"
			e.last_pattern=next
			start_cast(e.node.get_meta("enemy_id"),e,next,pos,atan2(axis.x,axis.z))
		elif d<2.6:e.dest=pos
	elif e.kind=="Thornseer":
		if d<15. and w.clock>=float(e.get("cool",0.)):
			var point:=p.position
			point.y=maxf(point.y,FortGround.height(point.x,point.z))
			start_cast(e.node.get_meta("enemy_id"),e,"thorn",point)
		elif d<5.:e.dest=pos-axis*2.75+side*1.2
		elif d<13.:
			e.dest=pos
			var shield:Dictionary=w.enemies.get(e.get("leader",-1),{})
			if not shield.is_empty() and shield.kind=="Thornshield" and shield.node.position.distance_to(pos)<6.:
				e.dest=shield.node.position-axis*2.35
	elif e.kind=="Briarhound" and d>3.2 and d<13.:
		# Arc around the occupied side, then commit. Don't endlessly circle a running hero.
		if not e.has("pounce") or w.clock>e.pounce+3.5:e.pounce=w.clock+1.23
		if w.clock<e.pounce:e.dest=p.position+side*minf(4.,d*.58)+axis*1.1

func think(id:int,e:Dictionary)->void:
	e.think_next=w.clock+.19+float(id%5)*.013
	var pos:Vector3=e.node.position
	var raid:bool=e.camp==-1
	var origin:Vector3=Vector3.ZERO if raid else w.encounters.sites[-1000-e.camp].node.position
	if not e.has("flank"):e.flank=-1 if id%2 else 1
	e.focus=-1;e.dest=pos;e.march=false
	if w.clock<float(e.get("flee",0.)):
		e.dest=pos+pos.direction_to(e.danger)*-3.5
		return
	var radius:=16. if raid else (22. if e.kind=="Vargan" else 12.)
	var player:FortPlayer
	var group:int=e.get("leader",id) if raid else e.camp
	var call:Dictionary=alarm.get(group,{})
	if not call.is_empty() and call.expires<=w.clock:alarm.erase(group);call={}
	# Squadmates investigate the last sighting without seeing through walls.
	var closest:=radius
	for p:FortPlayer in w.players.values():
		if p.health<=0 or (not raid and p.position.distance_to(origin)>32.):continue
		var d:=pos.distance_to(p.position)
		if d>closest:continue
		if not FortNavigation.clear(w,pos,p.position,.19):continue
		player=p;closest=d
	if player:
		if not raid:alarm[group]={"point":player.position,"expires":w.clock+4.}
		direct(e,player)
	elif not call.is_empty() and not raid:e.dest=call.point
	elif raid:
		e.march=true
		var leader:Dictionary=w.enemies.get(group,{})
		if e.kind=="Thornseer" and not leader.is_empty():
			var slot:Vector3=leader.node.position+Vector3(leader.node.position.x,0.,leader.node.position.z).normalized()*2.65
			if slot.distance_to(pos)<7. and FortNavigation.clear(w,pos,slot):
				e.march=false;e.dest=slot
	elif e.kind=="Vargan":e.dest=origin
	else:
		# Travel via actual entrances. Different sentries alternate crossing the court.
		var shift:float=float(e.get("post",id%4))*PI*.5
		var patrol:=[Vector3(0,0,3.2),Vector3(0,0,9.),Vector3(0,0,1.2),Vector3(3.,0,0),Vector3(9.,0,0),Vector3(2.,0,0)]
		var step:int=e.get("patrol",0)
		var goal:Vector3=origin+patrol[step].rotated(Vector3.UP,shift)
		if FortGround.flat(pos,goal)<1.1:e.patrol=(step+1)%patrol.size()
		e.dest=goal
	if not raid and FortGround.flat(pos,origin)>29.:e.dest=origin;e.focus=-1

func simulate(id:int,e:Dictionary,dt:float)->void:
	var body:CharacterBody3D=e.node
	if e.kind=="Vargan" and e.hp<=e.max_hp*.5 and not rallied:muster()
	if e.has("briar_cast"):
		if w.clock>=e.briar_at:land(e)
		return
	if w.clock>=e.get("think_next",0.) or not e.has("dest"):
		think(id,e)
		if e.has("briar_cast"):return
	if e.march:
		e.erase("bite_id")
		w.horde.simulate(id,e,dt);return
	e.erase("swing_target")
	var p:FortPlayer=w.players.get(e.focus)
	if e.has("bite_id"):
		if e.attack>.85:return
		if p and e.bite_id==p.peer_id and p.health>0 and body.position.distance_to(p.position)<2.42 and FortNavigation.clear(w,body.position,p.position,.1):
			var damage:=9. if e.kind=="Briarhound" else 13.
			w._set_health(p.peer_id,p.health-damage*(FortBalance.bite(w.wave) if e.camp==-1 else 1.))
		e.erase("bite_id")
	if p and p.health>0 and body.position.distance_to(p.position)<1.84 and e.kind in ["Briarhound","Thornshield"]:
		e.moving=false;w.horde._face(body,p.position)
		if w.clock>=e.get("cool",0.):
			e.bite_id=p.peer_id;e.attack=1.23;e.cool=w.clock+1.83
		return
	var dir:Vector3=e.dest-body.position;dir.y=0.
	if dir.length_squared()>.49:
		if w.clock>=float(e.get("route_next",0.)) or not e.has("briar_dir"):
			e.route_next=w.clock+.16
			if FortNavigation.clear(w,body.position,e.dest,FortNavigation.width(body)):e.briar_dir=dir.normalized()
			else:e.briar_dir=FortNavigation.direction(w,body,e,e.dest)
		dir=e.briar_dir;dir.y=0.;dir=dir.normalized()
	else:dir=Vector3.ZERO
	var speed:float=e.speed*(.45 if e.slow>0 else 1.)
	if e.focus==-1 and e.camp<0 and w.clock>=e.get("flee",0.):speed*=.68
	body.velocity=dir*speed+Vector3.UP*maxf(body.velocity.y-22.*dt,-14.)
	FortGround.walk(body);e.moving=dir.length_squared()>.1
	if e.moving:w.horde._face(body,body.position+dir)
	elif p:w.horde._face(body,p.position)
