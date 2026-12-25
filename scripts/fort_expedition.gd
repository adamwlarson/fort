class_name FortExpedition
extends RefCounted

const BIOMES := [
	{"name":"AMBERWOOD","color":Color("#987a38"),"asset":"biome_amberwood","resources":["wood","wood","crystal","iron"],"rare":"resin"},
	{"name":"MYCELIUM HOLLOW","color":Color("#756293"),"asset":"biome_mycelium","resources":["wood","aether","crystal","aether"],"rare":"spore"},
	{"name":"CINDER WASTES","color":Color("#805546"),"asset":"biome_cinder","resources":["iron","stone","iron","aether"],"rare":"cinder"},
	{"name":"GLACIER REACH","color":Color("#8eaeb5"),"asset":"biome_glacier","resources":["crystal","iron","crystal","stone"],"rare":"frost"},
	{"name":"ANCIENT GARDENS","color":Color("#61745c"),"asset":"biome_gardens","resources":["aether","wood","stone","crystal"],"rare":"bloom"},
]
const Tales:=preload("res://scripts/fort_sky_tales.gd")
var tales:Tales
var realms:=preload("res://scripts/fort_realms.gd").new()
var world:FortWorld
var seed_value:=0
var terrain_enabled:=true
var order:Array[int]=[]
var rng:=RandomNumberGenerator.new()
var event_name:=""
var event_revision:=0
var event_time:=0.0
var event_claimed:=false
var event_node:Node3D
var boss_night:=0
## Fort 31: ranks of the five hearth boons, keyed by biome material. They only ever rise.
var attune:Dictionary={}
var bosses_defeated:=0
# One crew decision. The casting can be found before the bell cracks.
enum Bell { DORMANT, BROKEN, CASTING, RESTORED, SALVAGED }
var bell:=Bell.DORMANT
var bell_visual:Node3D
var bell_side:=0
var casting_found:=false

func find_casting()->void:
	if casting_found:return
	casting_found=true
	if bell==Bell.BROKEN:bell=Bell.CASTING
	event_revision+=1
	update_bell()

func bell_anchor()->Vector3:
	return world.castle.rooms["0:0:0"].sign

func resolve_bell(p:FortPlayer,restore:bool)->void:
	if not world.multiplayer.is_server() or world.is_night or p.health<=0:return
	if bell!=Bell.CASTING or p.position.distance_to(bell_anchor())>3.8:return
	bell=Bell.RESTORED if restore else Bell.SALVAGED
	if not restore:world.shared.wood+=24
	event_revision+=1
	update_bell()
	world.broadcast("recv_fx",[bell_anchor()+Vector3.UP*2.8,Color("#ffc16d"),"BELL RESTORED" if restore else "+24 WOOD","deposit"])
	world.broadcast("recv_notice",["Warning bell restored. Later assaults give eight seconds of warning." if restore else "Casting traded for 24 shared repair wood."])

func update_bell()->void:
	if not world.castle or bell==Bell.DORMANT:return
	if not is_instance_valid(bell_visual):
		bell_visual=FortArt.asset("beacon_bell")
		world.add_child(bell_visual)
		bell_visual.scale=Vector3.ONE*.83
		# Continue the two sign posts into the bell frame. Both sit on the same deck.
		for side in [-1,1]:
			bell_visual.add_child(Visuals.box(Vector3(.19,1.6,.25),FortArt.DARK,Vector3(.66*side,-.8,.08)))
		bell_visual.add_child(Visuals.box(Vector3(1.96,.16,.54),FortArt.TEAL,Vector3(0,-.08,0)))
		bell_visual.add_child(Visuals.box(Vector3(2,.055,.57),FortArt.TRIM,Vector3(0,-.025,0)))
		FortCastleArt.clear_chase_camera(bell_visual)
	bell_visual.position=bell_anchor()+Vector3.UP*1.32
	bell_visual.visible=bell!=Bell.SALVAGED
	bell_visual.get_node("Restored").visible=bell==Bell.RESTORED

var maw:FortKilnmaw
const CACHE_POS:=Vector3(14,0,-14)

func _init(w:FortWorld)->void:
	world=w;maw=FortKilnmaw.new(w);tales=Tales.new(w);rng.randomize();seed_value=rng.randi();configure(seed_value)
func configure(value:int)->void:
	seed_value=value;rng.seed=value;order=[0,1,2,3,4]
	if world.director and not world.is_night and world.multiplayer.is_server():world.director.forecast()
	for i in range(4,0,-1):
		var j:=rng.randi_range(0,i);var old:=order[i];order[i]=order[j];order[j]=old
	# The land depends on the seed; rebuild it at once rather than on the next frame.
	if world and world.castle and world.hud:FortGround.ensure(world)
func state()->Dictionary:
	return {"tales":tales.progress.duplicate(),"wonders":realms.marks.keys(),"bell":bell,"casting":casting_found,"bell_side":bell_side,"seed":seed_value,"terrain_enabled":terrain_enabled,"event":event_name,"revision":event_revision,"time":event_time,"claimed":event_claimed,"boss_night":boss_night,"bosses_defeated":bosses_defeated,"attune":attune.duplicate(),"maw":maw.fate}
func receive(data:Dictionary)->void:
	if data.is_empty():return
	terrain_enabled=bool(data.get("terrain_enabled",true))
	if seed_value!=int(data.seed):configure(int(data.seed))
	for kind in data.get("attune",{}):
		if kind in GameData.RARE:attune[kind]=maxi(int(attune.get(kind,0)),clampi(int(data.attune[kind]),0,FortAttune.MAX_RANK))
	if int(data.revision)<event_revision:return
	maw.fate=clampi(int(data.get("maw",0)),0,FortKilnmaw.BEATEN)
	realms.read_marks(data)
	tales.receive(data.get("tales",{}))
	var prior_bell:=bell
	bell=clampi(int(data.get("bell",0)),0,Bell.SALVAGED)
	bell_side=clampi(int(data.get("bell_side",0)),0,3)
	casting_found=data.get("casting",false)
	if prior_bell!=bell:update_bell()
	event_revision=data.revision;event_name=data.event;event_time=data.time;event_claimed=data.claimed
	boss_night=data.boss_night;bosses_defeated=data.bosses_defeated;event_visual()
func biome(level:int)->Dictionary:return BIOMES[order[clampi(level-4,0,4)]]
## The material of the nth outer biome this expedition opens (rank 1 is the hearth 4 ring).
func rare(rank:int)->String:return str(biome(clampi(rank,1,5)+3).rare)
## Which rank a material is in this expedition, 1 to 5.
func rare_rank(kind:String)->int:
	for rank in range(1,6):
		if rare(rank)==kind:return rank
	return 0
func has_rare(kind:String)->bool:
	var rank:=rare_rank(kind)
	return rank>0 and world.hearth_level>=rank+3
## What the next hearth tier costs here: from tier 5 on it also wants the last biome's material.
func upgrade_cost(level:int)->Dictionary:
	var cost:=hearth_cost(level)
	if level>=4:cost[rare(level-3)]=8+(level-4)*4
	return cost
func region_name(pos:Vector3)->String:
	if terrain_enabled and world.hearth_level>=2 and FortTerrain.reserved(pos,seed_value):return "Hollowback Ridge / Cavern & Summit"
	var distance:=Vector2(pos.x,pos.z).length()
	return FortLandscape.region_name(pos) if distance<=243 else biome(clampi(4+int((distance-243)/80),4,8)).name
# Filter once by radius. A deposit in an earlier ring may have been moved
# to dry land, so include its actual position in the clearance check.
func ring_plan(level:int)->Dictionary:
	var outer:=243.0+(level-3)*80;var inner:=outer-80
	var positions:=PackedVector3Array()
	var random:=RandomNumberGenerator.new();random.seed=seed_value+level*91
	for i in 72:
		var angle:float=(i+.5)*TAU/72;var position:=Vector3(sin(angle),0,cos(angle))*random.randf_range(inner+12,outer-12)
		for attempt in 48:
			if not FortEncounters.reserved(position,level,seed_value):break
			position=position.rotated(Vector3.UP,.025)
		positions.append(position)
	var nearby_points:=positions.duplicate()
	for r in world.resource_nodes.values():
		var at:Vector3=r.node.position
		if Vector2(at.x,at.z).length_squared()>=pow(inner+4.,2):nearby_points.append(at)
	var transforms:Array[Transform3D]=[]
	for i in 112:
		var angle:=i*TAU/112;var point:=Vector3(sin(angle),0,cos(angle))*random.randf_range(inner+10,outer-10)
		if absf(point.x)<5 or absf(point.z)<5:continue
		if FortEncounters.reserved(point,level,seed_value):continue
		var clear:=true
		for nearby in nearby_points:
			if nearby.distance_squared_to(point)<36:clear=false;break
		if clear:transforms.append(Transform3D(Basis(Vector3.UP,angle).scaled(Vector3.ONE*random.randf_range(.8,1.4)),point))
	return {"positions":positions,"transforms":transforms,"state":random.state}

func build_ring(parent:FortFrontier,level:int)->void:
	var spec:=biome(level);var outer:=243.0+(level-3)*80;var inner:=outer-80
	var grove:=Node3D.new();grove.name="BiomeTier%d"%level;parent.add_child(grove)
	var plan:=ring_plan(level)
	for i in 72:
		var angle:float=(i+.5)*TAU/72
		var position:Vector3=plan.positions[i]
		var kind:String=spec.resources[i%4]
		# One node in six is the biome's own material, found nowhere else.
		if i%6==5:kind=str(spec.rare)
		var node:=Node3D.new();node.position=position;world.resource_root.add_child(node)
		var tree:String="birch_tree" if spec.rare=="resin" else ("elder_oak" if spec.rare=="bloom" else "pine_tree")
		var model:=realms.ore(kind) if kind in GameData.RARE else FortArt.asset({"wood":tree,"stone":"stone_outcrop_b","crystal":"crystal_vein","iron":"iron_ore","aether":"aether_geode"}[kind])
		node.add_child(model);node.rotation.y=angle
		var animator:=FortPlayer.find_animation(model)
		if animator and animator.has_animation("Idle"):animator.get_animation("Idle").loop_mode=Animation.LOOP_LINEAR;animator.play("Idle")
		if kind=="wood":
			FortSolids.trunk(node,model,tree)
		world.resource_nodes[1000+level*100+i]={"kind":kind,"amount":6 if kind in ["crystal","aether"] or kind in GameData.RARE else 12,"node":node,"animation":animator,"respawn":0.0}
		if kind in GameData.RARE:world.resource_nodes[1000+level*100+i].merge({"capacity":6,"species":GameData.resource_name(kind)})
	var transforms:Array[Transform3D]=plan.transforms
	var living_grove:bool=spec.name in ["AMBERWOOD","MYCELIUM HOLLOW"]
	var batches:Array[MultiMeshInstance3D]=[]
	if not living_grove:
		# Ground batches sink underwater decoration. Leave the same openings
		# in the collision field for wading players, on guests and hosts alike.
		for i in range(transforms.size()-1,-1,-1):
			var at:=transforms[i].origin
			if FortGround.height(at.x,at.z)<FortGround.WATER:transforms.remove_at(i)
		batches=FortLandscape.instance_asset(grove,realms.asset(spec.rare,"grove"),transforms)
		for batch in batches:batch.material_override=FortArt.kiln_buildings
	for index in transforms.size():
		var pose:Transform3D=transforms[index]
		if living_grove:
			for j in 3:
				var tree_pose:=Transform3D(pose.basis.scaled(Vector3.ONE*(1.0 if j==0 else .75)),pose*Vector3([0,-1.8,1.6][j],0,[0,-.5,.4][j]))
				if FortEncounters.reserved(tree_pose.origin,level,seed_value):continue
				FortForestry.add_tree(world,20000+level*1000+index*3+j,"amber" if spec.name=="AMBERWOOD" else ("starcap" if j==0 else "mooncap"),tree_pose)
			continue
		var obstacle:=Node3D.new();obstacle.transform=pose;grove.add_child(obstacle);FortGround.ground(obstacle)
		world.scenery_keepouts.append({"pos":pose.origin,"radius":4.0,"clearable":true,"node":obstacle,"batches":batches,"index":index})
		if spec.name=="ANCIENT GARDENS":
			for x in [-2,2]:FortArt.box_collider(obstacle,Vector3(.8,4.2,.8),Vector3(x,2.1,0))
			FortArt.box_collider(obstacle,Vector3(5,.5,.9),Vector3(0,4.1,0))
		else:FortSolids.outcrop(obstacle,spec.rare)
	realms.populate(world,grove,level,spec.rare)
	if DisplayServer.get_name()=="headless":return
	parent.dress(grove,level,plan.state)
	FortFoliage.populate(grove,world,inner+2,outer-2,seed_value+level*121,spec.name)
	for i in 4:
		var point:=Vector3(sin(i*PI/2),0,cos(i*PI/2))*(inner+40)
		var label:=Visuals.label_3d(spec.name+" / HEARTH %d"%level,Color("#e2cf9c"),4);label.position+=FortGround.on(point);label.visibility_range_end=70;grove.add_child(label)
static func hearth_cost(level:int)->Dictionary:
	if level<=2:return FortFrontier.COSTS[level-1]
	return {"wood":90+(level-2)*35,"stone":70+(level-2)*30,"crystal":18+(level-2)*8,"iron":30+(level-3)*25,"aether":12+(level-3)*12}
func day_start()->void:
	if bell==Bell.DORMANT:
		bell=Bell.CASTING if casting_found or world.encounters.sites.get(101,{}).get("phase","")=="claimed" else Bell.BROKEN
		bell_side=posmod(world.director.lane_base+1,4)
		update_bell()
	event_revision+=1;event_time=0;event_claimed=false;event_name=""
	if world.wave>0 and rng.randf()<.55:event_name=["Bountiful Dawn","Supply Caravan","Warband Scouts"][rng.randi_range(0,2)]
	if (world.wave+1)%10==0:world.broadcast("recv_notice",["DAY %d / A Colossus approaches tonight. Prepare heavy weapons!"%(world.wave+1)])
	elif maw.warn():pass
	elif not event_name.is_empty():world.broadcast("recv_notice",["DAY EVENT / "+event_name+". "+event_description()])
	event_visual()
func event_description()->String:
	match event_name:
		"Bountiful Dawn":return "Double gathering until dusk. Send your pets out!"
		"Supply Caravan":return "Supplies delivered to the crew." if event_claimed else "E at the golden chest northeast of the hearth for shared supplies."
		"Warband Scouts":return "The warband has arrived. Defend the hearth." if event_claimed else "Warband from the east in %ds. Prepare!"%maxi(0,ceili(30-event_time))
	return ""
func night_start()->void:
	event_name="";event_revision+=1;event_visual()
	maw.night_start()
	if world.wave%10!=0 or boss_night==world.wave:return
	for e in world.enemies.values():
		if e.kind=="Colossus":return
	boss_night=world.wave
	var hp:float=1800.0*FortBalance.colossus_multiplier(world.players.size())*(1.0+.3*(world.wave/10-1))*(1+.22*(world.hearth_level-1))*world.retry.mercy()
	world.broadcast("recv_enemy",[900000+world.wave,"Colossus",FortGround.on(Vector3(0,0,maxf(52,world.build_radius()+18))),hp,-10])
	world.broadcast("recv_notice",["NIGHT %d / THE RUNEFORGED COLOSSUS. It will not retreat at dawn!"%world.wave])
func event_visual()->void:
	var visible_cache:=event_name=="Supply Caravan" and not event_claimed
	if visible_cache and not is_instance_valid(event_node):
		event_node=FortArt.asset("treasure_chest");world.add_child(event_node);event_node.position=CACHE_POS
		var label:=Visuals.label_3d("CARAVAN / E FOR SHARED SUPPLIES",Color("#ffdb82"),2);event_node.add_child(label)
	if is_instance_valid(event_node):event_node.visible=visible_cache
func interact(id:int)->bool:
	if realms.claim(world,id):return true
	if event_name!="Supply Caravan" or event_claimed or world.players[id].position.distance_to(CACHE_POS)>3:return false
	event_claimed=true;event_revision+=1
	var received:Dictionary={}
	for resource in GameData.BASIC:
		var amount:=12 if resource in ["wood","stone"] else (4 if resource=="crystal" or world.hearth_level>=3 else 0)
		world.shared[resource]+=amount
		if resource=="crystal":world.credit_crystals(amount)
		if amount>0:received[resource]=amount
	world.broadcast("recv_loot",["Supply Caravan",received,[],{}])
	world.broadcast("recv_full",[world.full_state()]);world.broadcast("recv_notice",["Caravan supplies delivered to the shared stockpile."]);event_visual();return true
func gather_multiplier()->int:return 2 if event_name=="Bountiful Dawn" and not world.is_night else 1
func tick(delta:float)->void:
	if world.is_night:return
	event_time+=delta
	if event_name=="Warband Scouts" and not event_claimed and event_time>=30:
		event_claimed=true;event_revision+=1
		for i in 3+world.players.size():world._spawn_enemy("Prowler" if i%3==0 else "Raider",PI/2+i*.035)
		world.broadcast("recv_notice",["WAR BAND / Raiders approaching from the east!"])
func boss_killed()->void:
	bosses_defeated+=1;event_revision+=1
	world.shared["scale"]=int(world.shared.get("scale",0))+5
	world.shared.iron+=25;world.shared.aether+=12;world.shared.crystal+=10;world.credit_crystals(10)
	for p in world.players.values():
		if "Runeblade" not in p.owned_weapons:
			var owned:PackedStringArray=p.owned_weapons.duplicate();owned.append("Runeblade")
			world.broadcast("recv_loadout",[p.peer_id,owned,p.weapon,p.loadout_revision+1])
	world.broadcast("recv_notice",["COLOSSUS DEFEATED / Dawnbreaker, Dragonlord patterns and 5 scales for the crew!"])
	world.broadcast("recv_full",[world.full_state()])
func simulate(e:Dictionary,delta:float)->bool:
	if e.kind=="Hexer" and world.clock>=float(e.get("heal_at",0)):
		e.heal_at=world.clock+7
		for ally in world.enemies.values():
			if ally!=e and ally.node.position.distance_to(e.node.position)<8 and ally.hp<ally.max_hp:
				ally.hp=minf(ally.max_hp,ally.hp+22);world.broadcast("recv_fx",[e.node.position+Vector3.UP,Color("#ba9bea"),"","mend",ally.node.position+Vector3.UP])
	if e.kind!="Colossus":return false
	var body:CharacterBody3D=e.node
	var goal:=world.raiders.target(e);var offset:Vector3=goal-body.position;offset.y=0
	if world.clock<float(e.get("slam_at",0)):
		e.moving=false;return true
	if float(e.get("slam_at",0))>0:
		e.slam_at=0;world.raiders.blast(e.get("slam_pos",body.position),6,150);e.attack=4.5
	if offset.length()<5:
		e.moving=false
		if e.attack<=0:
			e.slam_at=world.clock+1.8;e.slam_pos=goal;e.attack=6.3
			world.broadcast("recv_fx",[goal,Color("#ffbd6b"),"","boss_slam"])
	else:
		var direction:=FortSiege.route(world,e,goal);var breach:int=e.get("breach",-1)
		if world.defenses.has(breach) and body.position.distance_to(world.defenses[breach].node.position)<5:
			if e.attack<=0:e.attack=6.3;e.slam_at=world.clock+1.8;e.slam_pos=world.defenses[breach].node.position;world.broadcast("recv_fx",[e.slam_pos,Color("#ffbd6b"),"","boss_slam"])
		else:
			body.velocity=direction*2.5;body.velocity.y=-3;FortGround.walk(body);e.moving=true
	if offset.length()>.1:body.rotation.y=lerp_angle(body.rotation.y,atan2(offset.x,offset.z),delta*3)
	return true
