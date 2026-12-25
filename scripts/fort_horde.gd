class_name FortHorde
extends RefCounted

# Fort 34: how the ground raid thinks and moves.
#
# Every raider decides what to do about three times a second (never all on the same frame) and
# in between only walks. What it decides:
#   * Dwarves come first. A raider goes for the nearest dwarf it can path to, and only turns on
#     a wall, a tower or a building piece when that thing stands in its way.
#   * One raider in four is a looter: it makes for the hearth and fights only a dwarf who gets
#     close. Ember Runners always run for the hearth.
#   * Brutes and Sappers go straight at their target and break whatever blocks the line.
#   * A dwarf nobody can reach (up a tower, on an upper floor) is given up on for a while.
# On open ground a raider is moved by plain arithmetic; the physics engine is only asked once
# it is beside something built.
const THINK:=.3
const MELEE:=1.6
const ELBOW:=1.35
const ELBOW_BIG:=1.55
const HEARTH_REACH:=2.45
const MOVE:=0
const PREY:=1
const HEARTH:=2
const WALL:=3
const HEARTH_POINT:=Vector3(0,FortCastle.BASE,0)

var world:FortWorld
var field:FortField
var heroes:Array=[]
var buckets:Dictionary={}
var buckets_at:=0.0
var fx_at:=0.0
var thinks:=0
var busy:=0
## Thinking is paced on the raid's own time, so it still happens when a test holds the world clock.
var now:=0.0
var slow:Array=[]

func _init(owner_world:FortWorld)->void:
	world=owner_world;field=FortField.new(world)

## Host, every frame, before the raiders move.
func tick(raid:bool,delta:float)->void:
	now+=delta
	heroes=world.players.values()
	# Raiders left over at dawn (or put there by a test) still need a dwarf to chase.
	raid=raid or busy>0;busy=0
	field.tick(1500 if raid else 2500,raid,delta)
	if now>=buckets_at:
		buckets_at=now+.1
		buckets={}
		for e in world.enemies.values():
			var pos:Vector3=e.node.position
			var cell:=Vector2i(floori(pos.x/1.5),floori(pos.z/1.5))
			var list:Variant=buckets.get(cell)
			if list==null:buckets[cell]=[pos]
			else:list.append(pos)

static func looter(id:int,e:Dictionary)->bool:
	return e.kind=="EmberRunner" or (id%4==1 and e.get("elite","")=="")

func leash(id:int,e:Dictionary)->int:
	if e.kind=="EmberRunner":return -1
	return 130 if looter(id,e) or e.kind=="Sapper" else FortField.LEASH

func simulate(id:int,e:Dictionary,delta:float)->void:
	var body:CharacterBody3D=e.node
	busy+=1
	if now>=float(e.get("think_at",0.0)):
		e.think_at=now+minf(THINK,1.0/float(e.speed))*randf_range(.85,1.15)
		_think(id,e,body)
	if e.has("swing_target") and e.act!=PREY and e.act!=HEARTH:e.erase("swing_target")
	match int(e.get("act",MOVE)):
		MOVE:_move(e,body,e.dir,delta)
		PREY:_fight(e,body,delta)
		HEARTH:_raid_hearth(e,body)
		WALL:_batter(e,body,delta)

# ------------------------------------------------------------------ deciding
func _think(id:int,e:Dictionary,body:CharacterBody3D)->void:
	thinks+=1
	# Mid-way through breaking something the map did not show: keep at it.
	if int(e.get("act",MOVE))==WALL and e.get("rammed",false) and world.clock<float(e.wall_until):return
	var pos:=body.position
	var prey:FortPlayer=null;var gap:=INF
	for p:FortPlayer in heroes:
		if p.health<=0:continue
		var dx:float=p.position.x-pos.x;var dz:float=p.position.z-pos.z
		var d:=dx*dx+dz*dz
		if d<gap:gap=d;prey=p
	gap=sqrt(gap)
	e.near=gap<45.0
	# A taunt (Ground Slam) drags a raider onto that dwarf for a few seconds.
	var taunted:bool=world.clock<float(e.get("taunt_until",0.0)) and world.players.has(int(e.taunt)) and world.players[int(e.taunt)].health>0
	if taunted:
		prey=world.players[int(e.taunt)];gap=Vector2(prey.position.x-pos.x,prey.position.z-pos.z).length()
	var reach:=leash(id,e)
	if taunted:reach=FortField.FAR
	var c:=field.index(pos) if field.ready else -1
	var hunting:=false
	if prey and reach>0 and world.clock>=float(e.get("spurn_until",0.0)):
		var path:=field.cost(c,true) if c>=0 else FortField.FAR
		# Off the map, or standing on something the map calls solid (a staircase): judge by eye.
		if c>=0 and (path<FortField.FAR or field.kind[c]==FortField.FREE):hunting=path<reach
		else:hunting=gap<reach*.1
	# The shared map is the ground floor. A dwarf upstairs is hunted by way of the castle's real
	# staircases: the map leads to the foot of the right one, and the flight is climbed here.
	var storey:=FortHorde.storey(pos.y)
	var target:=prey.position if hunting else HEARTH_POINT
	var stair:Array=[]
	if storey>0 or (hunting and FortHorde.storey(target.y)>0 and gap<40.0):
		if hunting and gap<MELEE and absf(target.y-pos.y)<2.5:
			e.act=PREY;e.prey=prey.peer_id;e.moving=false;return
		stair=_staircase(pos,target)
		var climb:=Vector3.INF
		if not stair.is_empty():
			var near:Vector3=stair[0];var far:Vector3=stair[1]
			var along:=signf(far.z-near.z)
			# The floor in front of the first step: a flight is entered squarely, never from the side.
			var lead:=near-Vector3(0,0,along*1.4)
			if absf(pos.x-near.x)<1.0 and (pos.z-near.z)*along>-1.7 and (pos.z-far.z)*along<.8:
				# On the flight: straight along it, drifting to the middle.
				climb=Vector3(near.x-pos.x,0,along*2.5)
			elif storey>0 or Vector2(pos.x-lead.x,pos.z-lead.z).length()<2.6:climb=lead-pos
		elif storey>0:climb=FortSiege.route(world,e,target)
		if climb.is_finite():
			e.dir=Vector3(climb.x,0,climb.z).normalized();e.act=MOVE;e.grid=false;e.climbing=true;e.think_at=now+.04;return
	# Close enough to swing?
	if hunting and gap<MELEE:
		if absf(prey.position.y-pos.y)<2.5:
			e.act=PREY;e.prey=prey.peer_id;e.moving=false;return
		if stair.is_empty():
			# Right underneath, and no way up: lose interest for a while.
			e.frustration=int(e.get("frustration",0))+1
			if int(e.frustration)>=4:e.frustration=0;e.spurn_until=world.clock+10.0;hunting=false
	elif hunting:e.frustration=0
	var goal:=prey.position if hunting else HEARTH_POINT
	# Sappers keep their trade: a work site or a tower nearby is worth more than the hearth.
	var siege:=-1
	if e.kind=="Sapper" and not hunting:
		if world.clock>=float(e.get("siege_at",0.0)):e.siege_at=world.clock+.6;e.siege=FortSiege.priority(world,e)
		siege=int(e.get("siege",-1))
		if world.defenses.has(siege):
			goal=world.defenses[siege].node.position
			if Vector2(goal.x-pos.x,goal.z-pos.z).length()<1.9:_target_wall(e,siege,goal);return
		else:siege=-1
	if not hunting and siege<0 and Vector2(pos.x,pos.z).length()<HEARTH_REACH and absf(HEARTH_POINT.y-pos.y)<2.5:
		e.act=HEARTH;e.moving=false;return
	e.climbing=false
	var stuck:=_stalled(e,pos)
	var aim:=goal;var grid:=false
	if c>=0:
		grid=true
		var direct:=false
		if hunting and gap<12.0 and field.line(pos,goal):
			direct=true
			# Prowlers hook across an open flank for one second, then commit.
			# Solid cells and player taunts always take priority over circling.
			if e.kind=="Prowler" and gap>3. and not taunted:
				if now>float(e.get("hook_until",-6.))+4.:e.hook_until=now+1.
				if now<float(e.get("hook_until",0.)):
					var arc:=goal+pos.direction_to(goal).cross(Vector3.UP)*(3. if id%2 else -3.)
					if field.line(pos,arc):aim=arc
		elif e.kind=="Brute" or e.kind=="Sapper":
			# Breachers do not look for the gate.
			var block:=field.first_block(pos,goal,30.0)
			if block>=0 and field.kind[block]==FortField.BREAK and field.owner.has(block):
				_target_wall(e,int(field.owner[block]),field.centre(block));return
			direct=block<0 and Vector2(goal.x-pos.x,goal.z-pos.z).length()<30.0
		if not direct:
			var next:=field.step(c,hunting)
			if next<0:
				# Nothing planned from here (an island, or the plan is still coming).
				grid=false
			elif field.kind[next]==FortField.BREAK and field.owner.has(next):
				_target_wall(e,int(field.owner[next]),field.centre(next));return
			else:
				# Look a few cells down the path and cut the corner when the ground is open.
				aim=field.centre(next)
				var far:=next;var mid:=-1
				for i in 6:
					var onward:=field.step(far,hunting)
					if onward<0 or field.kind[onward]!=FortField.FREE:break
					far=onward
					if i==2:mid=far
				if far!=next and field.line(pos,field.centre(far)):aim=field.centre(far)
				elif mid>=0 and mid!=far and field.line(pos,field.centre(mid)):aim=field.centre(mid)
	# The shared flow map can take several frames after a room changes. Use
	# the exposed ramp in that gap, or a runner can jam on its outer lip.
	if not grid and not hunting and siege<0 and world.castle:
		aim=world.castle.approach(pos,goal)
	var direction:=Vector3(aim.x-pos.x,0,aim.z-pos.z)
	direction=direction.normalized() if direction.length_squared()>.0004 else Vector3.ZERO
	if not grid:direction=world._steer_around_scenery(body,direction,id,e)
	if stuck:
		if _ram(e,body):return
		# Nothing to break: sidestep whatever it is.
		direction=direction.rotated(Vector3.UP,(1.2 if id%2==0 else -1.2))
		e.think_at=now+.55
	direction+=_crowd(pos)*.7
	e.dir=direction.normalized() if direction.length_squared()>.0001 else Vector3.ZERO
	e.act=MOVE;e.grid=grid

static func storey(y:float)->int:
	return maxi(0,floori((y-FortCastle.BASE+.3)/FortCastle.HEIGHT))

## The staircase between here and a goal on another storey: [end to enter by, far end], or [].
func _staircase(pos:Vector3,goal:Vector3)->Array:
	var level:=FortHorde.storey(pos.y);var goal_level:=FortHorde.storey(goal.y)
	if level==goal_level:return []
	var castle:=world.castle
	var ascending:=goal_level>level
	var stair_floor:=level if ascending else level-1
	var best:Array=[];var score:=INF
	for r in castle.rooms.values():
		if not r.complete or r.task!="" or r.kind!="Stairs" or int(r.floor)!=stair_floor:continue
		if not castle.rooms.get(castle.key(r.x,r.z,stair_floor+1),{}).get("complete",false):continue
		var center:=FortCastle.position(r);var lane:=6.0 if stair_floor%2==0 else -6.0
		var foot:=center+Vector3(lane,0,-5.7);var top:=center+Vector3(lane,FortCastle.HEIGHT,5.7)
		var entry:=foot if ascending else top
		var distance:=pos.distance_to(entry)+entry.distance_to(goal)*.25
		if distance<score:score=distance;best=[entry,top if ascending else foot]
	return best

func _target_wall(e:Dictionary,who:int,point:Vector3,rammed:=false)->void:
	e.act=WALL;e.wall=who;e.wall_point=point;e.wall_until=world.clock+6.0;e.rammed=rammed

## Not getting anywhere while trying to walk?
func _stalled(e:Dictionary,pos:Vector3)->bool:
	var was:Vector3=e.get("was",Vector3.INF)
	e.was=pos
	if int(e.get("act",MOVE))!=MOVE or not was.is_finite() or not e.get("physical",false):e.stall=0;return false
	if Vector2(pos.x-was.x,pos.z-was.z).length()>float(e.speed)*THINK*.25:e.stall=0;return false
	e.stall=int(e.get("stall",0))+1
	if int(e.stall)<3:return false
	e.stall=0;return true

## Blocked by something the map did not explain: break it if it can be broken.
func _ram(e:Dictionary,body:CharacterBody3D)->bool:
	var pos:=body.position
	var forward:=Vector3(sin(body.rotation.y),0,cos(body.rotation.y))
	var space:=world.get_world_3d().direct_space_state
	for angle in [0.0,.5,-.5]:
		var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(pos+Vector3.UP*.7,pos+Vector3.UP*.7+forward.rotated(Vector3.UP,angle)*2.6,1,[body.get_rid()]))
		if hit.is_empty():continue
		var id:=FortSiege.obstacle_id(hit.collider)
		if id>=0 and world.defenses.has(id) and not FortGates.passable(world.defenses[id]):
			_target_wall(e,id,hit.position,true);return true
		var piece:=FortPieces.piece_of(hit.collider)
		if piece>=0 and world.pieces.pieces.has(piece):
			_target_wall(e,-piece-1,hit.position,true);return true
	return false

func _crowd(pos:Vector3,least:=.01)->Vector3:
	var push:=Vector3.ZERO
	var cx:=floori(pos.x/1.5);var cz:=floori(pos.z/1.5)
	for x in range(cx-1,cx+2):
		for z in range(cz-1,cz+2):
			var list:Variant=buckets.get(Vector2i(x,z))
			if list==null:continue
			for other in list:
				var ax:float=pos.x-other.x;var az:float=pos.z-other.z
				var d:=ax*ax+az*az
				if d>least and d<.8 and absf(pos.y-other.y)<2.0:
					var scale:=.8/sqrt(d)
					push.x+=ax*scale;push.z+=az*scale
	return push.limit_length(1.6)

# ------------------------------------------------------------------ doing
## Walk one frame. Shared with the ranged raiders.
func _move(e:Dictionary,body:CharacterBody3D,direction:Vector3,delta:float,pace:=-1.0)->void:
	var speed:float=(float(e.speed) if pace<0.0 else pace)*(.45 if float(e.slow)>0.0 else 1.0)
	if e.has("tailwind_until") and world.clock<e.tailwind_until:speed*=FortRaidcraft.Vale.TAILWIND
	var pos:=body.position
	# A capsule already pressed against an immovable face cannot advance until
	# its heading or the obstacle changes. Recheck within 80 ms even on a
	# stationary wall. Knockback, stairs and changes to the fort wake it now.
	if now<float(e.get("pinned_until",0.0)) and e.pin_at==pos and e.pin_dir==direction and e.pin_revision==world.navigation_revision:
		return
	var ix:=floori(pos.x)+field.half;var iz:=floori(pos.z)+field.half
	if e.get("grid",false) and ix>0 and iz>0 and ix<field.size-1 and iz<field.size-1 and field.open[ix+iz*field.size]==1:
		# Open ground: no collisions to resolve, only the land to stand on.
		pos.x+=direction.x*speed*delta;pos.z+=direction.z*speed*delta
		var ground:=FortGround.height(pos.x,pos.z)
		pos.y=ground if pos.y<ground+.5 else maxf(ground,pos.y-9.0*delta)
		body.position=pos;body.velocity=Vector3(direction.x*speed,0,direction.z*speed)
		e.physical=false
	else:
		body.velocity.x=direction.x*speed;body.velocity.z=direction.z*speed
		body.velocity.y-=22*delta
		# Only a raider that was held up last frame needs to look for a step to climb.
		if e.get("bumped",false) or e.get("climbing",false):FortRecovery.step_up(body,Vector3(body.velocity.x,0,body.velocity.z)*delta)
		FortGround.walk(body)
		var gone_x:=body.position.x-pos.x;var gone_z:=body.position.z-pos.z
		var wanted:=speed*delta*.6
		var advanced:=gone_x*gone_x+gone_z*gone_z
		e.bumped=advanced<wanted*wanted;e.physical=true
		if advanced<.000001 and absf(pos.y-body.position.y)<.001 and not e.get("climbing",false) and FortGround.standing(body):
			e.pin_at=body.position;e.pin_dir=direction;e.pin_revision=world.navigation_revision
			e.pinned_until=now+.08
	if direction.x!=0.0 or direction.z!=0.0:
		var yaw:=atan2(direction.x,direction.z)
		if absf(angle_difference(body.rotation.y,yaw))>.002:body.rotation.y=lerp_angle(body.rotation.y,yaw,delta*8)
	e.moving=speed>.05 and direction!=Vector3.ZERO

func _face(body:CharacterBody3D,point:Vector3)->void:
	var dx:=point.x-body.position.x;var dz:=point.z-body.position.z
	if dx*dx+dz*dz>.01:
		var yaw:=atan2(dx,dz)
		if absf(angle_difference(body.rotation.y,yaw))>.002:body.rotation.y=lerp_angle(body.rotation.y,yaw,.2)

# The attack timer already travels in each swarm packet. Its first .35s drive
# the attack pose. Damage only lands if the original target is still in reach.
func _impact(e:Dictionary,target:int)->bool:
	if e.has("swing_target"):
		if int(e.swing_target)!=target:e.erase("swing_target");return false
		if e.attack>.85:return false
		e.erase("swing_target")
		return true
	if e.attack<=0:
		e.attack=1.2
		e.swing_target=target
	return false

## Fighting distance: nobody stands inside the dwarf it is hitting, and those side by side spread
## out around it. Slower than a dwarf walks, so pressing in on a raider still works.
func _keep_off(e:Dictionary,body:CharacterBody3D,away:Vector3,delta:float)->void:
	var room:=ELBOW_BIG if e.kind=="Brute" else ELBOW
	var gap:=away.length()
	# The list of positions is a tenth of a second old: do not flee from oneself.
	var shift:=_crowd(body.position,.05)*.6
	if gap>.05:
		var out:=away/gap
		# Round the dwarf, never further off than the ring.
		shift-=out*shift.dot(out)
		if gap<room:shift+=out*minf(1.,(room-gap)*4.)
	if shift.length_squared()<.02:return
	_move(e,body,shift.limit_length(1.),delta,1.9)

func _fight(e:Dictionary,body:CharacterBody3D,delta:float)->void:
	var p:FortPlayer=world.players.get(int(e.prey))
	if not p or p.health<=0:e.erase("swing_target");e.act=MOVE;e.dir=Vector3.ZERO;e.think_at=0.0;return
	var dx:=p.position.x-body.position.x;var dz:=p.position.z-body.position.z
	if dx*dx+dz*dz>(MELEE+.35)*(MELEE+.35) or absf(p.position.y-body.position.y)>=2.5:
		e.erase("swing_target");e.act=MOVE;e.dir=Vector3(dx,0,dz).normalized();e.think_at=0.0;return
	_keep_off(e,body,Vector3(-dx,0,-dz),delta)
	e.moving=false;_face(body,p.position)
	if e.kind=="Sapper":world.raiders.arm(e);return
	if _impact(e,p.peer_id):
		world._set_health(p.peer_id,p.health-(19.0 if e.kind=="Brute" else 9.0)*float(e.get("might",1.0))*FortBalance.bite(world.wave)*float(e.get("mass",1.0)))

func _raid_hearth(e:Dictionary,body:CharacterBody3D)->void:
	e.moving=false;_face(body,HEARTH_POINT)
	if e.kind=="Sapper":world.raiders.arm(e);return
	if Vector2(body.position.x,body.position.z).length()>HEARTH_REACH+.15 or absf(body.position.y-HEARTH_POINT.y)>=2.5:
		e.erase("swing_target");e.think_at=0.0;return
	world.director.reach(e)
	if _impact(e,-1):
		world.damage_fort((24.0 if e.kind=="EmberRunner" else 11.0)*float(e.get("might",1.0))*FortBalance.bite(world.wave)*float(e.get("mass",1.0)))
		if world.clock>=fx_at:
			fx_at=world.clock+.2;world.broadcast("recv_fx",[body.position+Vector3.UP,Color("#ef9a64"),"","hit"])
		if world.fort_health<=0:world.broadcast("recv_end",[false])

func _batter(e:Dictionary,body:CharacterBody3D,delta:float)->void:
	var who:int=e.wall
	var standing:bool=world.defenses.has(who) and not FortGates.passable(world.defenses[who]) if who>=0 else world.pieces.pieces.has(-who-1)
	if not standing or world.clock>float(e.wall_until):
		e.act=MOVE;e.dir=Vector3.ZERO;e.think_at=0.0;return
	var point:Vector3=e.wall_point
	var dx:=point.x-body.position.x;var dz:=point.z-body.position.z
	var d:=dx*dx+dz*dz
	if d>1.45*1.45 and not (d<2.5*2.5 and e.get("bumped",false)):
		e.grid=false
		_move(e,body,Vector3(dx,0,dz).normalized(),delta);return
	e.moving=false;body.velocity=Vector3.ZERO;_face(body,point)
	if e.kind=="Sapper":world.raiders.arm(e);return
	if float(e.attack)<=0.0:
		e.attack=1.8;e.strike_at=world.clock+(.65 if e.kind=="Brute" else .4);e.wall_until=world.clock+6.0
		if e.kind=="Brute":world.broadcast("recv_fx",[body.position+Vector3.UP,Color("#efb384"),"BREACH","siege_warning"])
	if float(e.get("strike_at",0.0))>0.0 and world.clock>=float(e.strike_at):
		e.strike_at=0.0
		if world.clock>=fx_at:
			fx_at=world.clock+.12;world.broadcast("recv_fx",[point+Vector3.UP*.6,Color("#be9b75"),"","hammer"])
		if who>=0:
			world._damage_defense(who,(42.0 if e.kind=="Brute" else 10.0)*FortBalance.bite(world.wave)*float(e.get("mass",1.0)))
			if e.kind=="EmberRunner":FortFire.ignite(world,who)
		else:world.pieces.damage(-who-1,(38.0 if e.kind=="Brute" else 13.0)*FortBalance.bite(world.wave)*float(e.get("mass",1.0)))

# ------------------------------------------------------------------ ranged raiders
## Direction for a raider that wants to get within range of a point, along the shared paths.
## Returns Vector3.INF when the next step is something to shoot down first; e.shell_point says what.
func approach(id:int,e:Dictionary,body:CharacterBody3D,goal:Vector3,hunting:bool)->Vector3:
	if now<float(e.get("think_at",0.0)):return e.get("dir",Vector3.ZERO)
	e.think_at=now+THINK*randf_range(.85,1.15)
	var pos:=body.position
	var c:=field.index(pos) if field.ready else -1
	var aim:=goal;var grid:=false
	e.shell_point=Vector3.INF
	if c>=0 and not field.line(pos,goal):
		var next:=field.step(c,hunting and field.cost(c,true)<FortField.FAR)
		if next>=0:
			grid=true;aim=field.centre(next)
			if field.kind[next]==FortField.BREAK:
				e.shell_point=aim;e.dir=Vector3.INF;return Vector3.INF
	elif c>=0:grid=true
	var direction:=Vector3(aim.x-pos.x,0,aim.z-pos.z).normalized()
	if not grid:direction=world._steer_around_scenery(body,direction,id,e)
	if _stalled(e,pos):direction=direction.rotated(Vector3.UP,(1.2 if id%2==0 else -1.2))
	direction+=_crowd(pos)*.7
	e.dir=direction.normalized();e.grid=grid;e.act=MOVE
	return e.dir
