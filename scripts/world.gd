class_name FortWorld
extends Node3D

signal return_to_menu(reason: String)

const DAY_LENGTH := 150.0
const NIGHT_LENGTH := 85.0
const FINAL_WAVE := 10
const PlayerScript = preload("res://scripts/player.gd")
const HUDScript = preload("res://scripts/fort_hud.gd")
const SoundScript = preload("res://scripts/fort_sound.gd")

var players: Dictionary = {}
var resource_nodes: Dictionary = {}
var tree_burst_count := 0
var enemies: Dictionary = {}
var defenses: Dictionary = {}
var navigation_revision:=0
## Something that blocks the way appeared or went at this spot: tell the raid's map.
func nav_changed(pos:Vector3,radius:=4.5)->void:
	navigation_revision+=1
	if horde:horde.field.mark(pos,radius)
## Always holds every material, whatever dictionary is assigned (older saves, packets and
## fixtures know only the first five).
var shared:Dictionary=GameData.stock({"wood":48,"stone":28}):
	set(value):shared=GameData.stock(value)
var lifetime_crystal := 0
var workshop_level := 1
var fort_health := 1000.0
var fort_max_health := 1000.0
var hearth_level := 1
var frontier: FortFrontier
var raid_spawned := 0
const Roads:=preload("res://scripts/fort_roads.gd")
var roads:Roads
const Home:=preload("res://scripts/fort_home.gd")
var home:Home
var smith:FortSmith
const Kingdom:=preload("res://scripts/fort_kingdom.gd")
var kingdom:Kingdom
var vaults:FortVaults
var progression:FortProgression
var construction:FortConstruction
var gates:FortGates
var battlements:FortBattlements
var raiders:FortRaidcraft
var director:FortRaidDirector
var reduced_flash:=false
var kiln:=preload("res://scripts/fort_kiln.gd").new()
var initial_seed:=-1
var expedition:FortExpedition
var pets:FortPets
var encounters:FortEncounters
var castle:FortCastle
var pieces:FortPieces
var wildlife:FortWildlife
var horde:FortHorde
## 0 towers, 1 gatehouse page, 2+ the building-piece categories.
var build_tab:=0
var saved_characters:Dictionary={}
var autosave_enabled:=not "--fort-test" in OS.get_cmdline_user_args()
var save_status:=""
var solo_rescue_wave:=-1
var is_night := false
var wave := 0
var phase_time := DAY_LENGTH
var next_enemy_id := 1
var next_defense_id := 1
var snapshot_timer := 0.0
var defense_timer := 0.0
var defense_phase := 0
var ended := false
var local_build_mode := false
var selected_build := 0
var menu_open := false
var forge_open := false
var mouse_sensitivity := 0.0025
var build_rotation := 0.0
var build_position := Vector3.ZERO
var preview: Node3D
var preview_kind := ""
var preview_valid := false
var toast_text := ""
var toast_time := 0.0
var clock := 0.0
var cooldowns: Dictionary = {}
var delayed_hits: Array[Dictionary] = []
## Bodies still lying where they fell, oldest first.
var fallen:Array=[]
var fx_frame:=-1
var fx_count:=0
var fx_numbers:=0
var ready_votes: Dictionary = {}
var revive_progress: Dictionary = {}
var environment: Environment
var sun: DirectionalLight3D
var player_root: Node3D
var enemy_root: Node3D
var defense_root: Node3D
var resource_root: Node3D
var scenery_keepouts: Array[Dictionary] = []
var hud: FortHUD
var sound: FortSound
var focused_resource := -1
var focus_ring: MeshInstance3D
var focus_label: Label3D
var readability:FortReadability
## Frame-time accounting for tests/perf34_probe.gd: microseconds per section while `profiling`.
const Crowd=preload("res://scripts/fort_crowd.gd")
var crowd:=Crowd.new()
var profiling:=false
var perf:Dictionary={}
func _lap(key:String,since:int)->int:
	if not profiling:return 0
	var now:=Time.get_ticks_usec();perf[key]=int(perf.get(key,0))+now-since;return now

var staged:=false
var entry_meadow:FortFoliage
func _ready()->void:
	if staged:return
	for i in 7:build_stage(i)

func build_stage(index:int)->void:
	match index:
		0:_prepare_land()
		1:FortArt.make_landscape(self);FortArt.make_fort(self)
		2:_build_resources()
		3:entry_meadow=FortLandscape.populate(self,staged)
		4:_build_sites()
		5:_build_controls()
		6:_finish_world()

func _prepare_land()->void:
	kiln.prepare(self)
	player_root = _root("Players")
	enemy_root = _root("Enemies")
	defense_root = _root("Defenses")
	resource_root = _root("Resources")
	# The seed shapes the land, so the expedition exists before any of it is built.
	expedition=FortExpedition.new(self)
	if initial_seed>=0:expedition.configure(initial_seed)

func _build_sites()->void:
	frontier = FortFrontier.new()
	pets=FortPets.new(self)
	add_child(frontier)
	progression=FortProgression.new(self)
	roads=Roads.new(self)
	construction=FortConstruction.new(self)
	gates=FortGates.new(self)
	battlements=FortBattlements.new(self)
	raiders=FortRaidcraft.new(self)
	director=FortRaidDirector.new(self)
	progression.unlock_zones(1)
	encounters=FortEncounters.new(self)
	encounters.unlock(1)
	castle=FortCastle.new(self)
	castle.rebuild()
	pieces=FortPieces.new(self)
	home=Home.new(self)
	smith=FortSmith.new(self)
	kingdom=Kingdom.new();add_child(kingdom)
	vaults=FortVaults.new(self)
	wildlife=FortWildlife.new(self)
	horde=FortHorde.new(self)

func _build_controls()->void:
	var ring_mesh:=TorusMesh.new()
	ring_mesh.inner_radius=0.87
	ring_mesh.outer_radius=0.92
	ring_mesh.rings=32
	ring_mesh.ring_segments=6
	focus_ring=Visuals.mesh_node(ring_mesh,Color("#edca7b"))
	focus_ring.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(focus_ring.material_override as StandardMaterial3D).shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	add_child(focus_ring)
	focus_label=Visuals.label_3d("",Color("#edca7b"),0)
	focus_label.font_size=24
	focus_label.pixel_size=0.007
	focus_label.no_depth_test=true
	add_child(focus_label)
	focus_ring.hide()
	focus_label.hide()
	FortGlyphs.install()
	sound = SoundScript.new()
	add_child(sound)
	hud = HUDScript.new()
	add_child(hud)
	readability=FortReadability.new();readability.world=self;add_child(readability)

func _finish_world()->void:
	_build_environment()
	FortVista.build_horizon(self)
	FortGround.ensure(self)
	vaults.setup()
	kingdom.setup(self)
	FortGraphics.apply(get_viewport(),self)
	show_toast("Hold E to gather   ·   B to build   ·   O for Home   ·   Y for Kingdom",7)

func _exit_tree() -> void:
	# Release sky resources held in statics so nothing outlives the renderer.
	if horde:horde.field.finish()
	FortVista.release(self)
	FortGround.release(self)

func _root(title: String) -> Node3D:
	var node:=Node3D.new()
	node.name=title
	add_child(node)
	return node

func _build_environment() -> void:
	var env:=WorldEnvironment.new()
	environment=Environment.new()
	environment.background_mode=Environment.BG_SKY
	environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color=Color("#b2c3d1")
	environment.ambient_light_energy=0.3
	environment.tonemap_mode=Environment.TONE_MAPPER_LINEAR
	environment.fog_enabled=true
	environment.fog_density=0.003
	env.environment=environment
	add_child(env)
	sun=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-48,-32,0)
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=90
	sun.light_angular_distance=0.8
	add_child(sun)
	FortVista.build_sky(self)

func _build_resources() -> void:
	var rng:=RandomNumberGenerator.new()
	rng.seed=884422
	var id:=0
	for kind in ["wood","stone","crystal"]:
		var count:=48 if kind=="wood" else (24 if kind=="stone" else 18)
		for i in count:
			var pos:=FortLandscape.resource_position(rng,kind,i,count,resource_nodes)
			var node:=Node3D.new()
			node.position=pos
			resource_root.add_child(node)
			var anim:AnimationPlayer
			if kind=="wood":
				var species:String=["elder_oak","pine_tree","birch_tree"][i%3]
				var tree:Node3D=FortArt.asset(species)
				var height:=rng.randf_range(.84,1.38)
				var breadth:=height*(.97+.15*sin(7.74*i))
				tree.scale=Vector3(breadth,height,breadth)
				tree.rotation.y=rng.randf_range(0,TAU)
				node.add_child(tree)
				anim=FortPlayer.find_animation(tree)
				if anim:
					anim.get_animation("Idle").loop_mode=Animation.LOOP_LINEAR
					anim.play("Idle")
					anim.seek(rng.randf_range(0,2))
					anim.animation_finished.connect(func(clip):
						if clip=="Hit":anim.play("Idle",0.15))
				if i%3!=0:_tint_tree(tree)
				FortSolids.trunk(node,tree,species)
			elif kind=="stone":
				node.add_child(FortArt.asset(["stone_outcrop_a","stone_outcrop_b","stone_outcrop_c"][i%3]))
				node.rotation.y=float(i)*2.399
			else:
				node.add_child(FortArt.asset("crystal_vein"))
				node.rotation.y=float(i)*2.399
			resource_nodes[id]={"kind":kind,"amount":12 if kind!="crystal" else 6,"node":node,"animation":anim,"respawn":0.0}
			if kind=="wood":resource_nodes[id].species=["Elder Oak","March Pine","Silver Birch"][i%3]
			id+=1

func _tint_tree(node:Node)->void:
	if node is MeshInstance3D:
		for i in node.mesh.get_surface_count():
			var source:Material=node.mesh.surface_get_material(i)
			if source is StandardMaterial3D and "Leaves" in source.resource_name:
				var mat:StandardMaterial3D=source.duplicate()
				mat.albedo_color=Color("#567b52") if source.resource_name=="MAT_Leaves" else (Color("#839951") if source.resource_name.ends_with("Light") else Color("#365d4b"))
				node.set_surface_override_material(i,mat)
	for child in node.get_children():_tint_tree(child)

# Network packets travel through Main, which exists before any world loads.
# Only acknowledged peers receive broadcasts, and dispatch has a fixed allowlist.
func broadcast(method:String,args:Array=[]) -> void:
	if get_parent().has_method("broadcast_world"):
		get_parent().broadcast_world(method,args)
	else:
		receive(method,args)

func receive(method:String,args:Array) -> void:
	if method=="recv_briar":encounters.legion.art.warning.callv([self]+args);return
	if method=="recv_kingdom":kingdom.receive(args[0]);return
	if method=="recv_vault":vaults.receive(args[0]);return
	if method=="recv_vault_step":vaults.dodge(args[0]);return
	if method=="recv_vault_hit":vaults.theatre.flash.callv(args);return
	if method=="recv_strike":FortStrike.landed.callv([self]+args);return
	if method=="recv_smith":smith.receive(args[0]);return
	if method=="recv_revelry":home.social.event.callv(args);return
	if method in ["recv_fittings","recv_harvest","recv_party"]:
		if multiplayer.is_server():return
		if method=="recv_fittings":home.apply_rows.callv(args)
		elif method=="recv_harvest":home.life.receive(args[0])
		else:home.social.receive(args[0])
		return
	if method=="recv_gain":readability.gain.callv(args);return
	if method=="recv_loot":sound.play("chest",-9);readability.loot.callv(args);return
	if method=="recv_roads":roads.receive(args[0]);return
	if method=="recv_chime":sound.play_at("deposit",args[1],-6.,[.84,1.06,1.26][args[0]],48.);return
	if method=="recv_bundle":pieces.plans.receive(args[0]);return
	if method=="recv_castle":castle.receive(args[0]);return
	if method in ["recv_piece","recv_piece_gone","recv_piece_hp","recv_drop"]:pieces.callv(method,args);return
	if method not in ["recv_player","recv_remove_player","recv_snapshot","recv_full","recv_resource","recv_defense","recv_remove_defense","recv_enemy","recv_enemy_hit","recv_enemy_dead","recv_action","recv_fx","recv_notice","recv_warning","recv_phase","recv_health","recv_teleport","recv_mount","recv_end","recv_loadout"]:return
	callv(method,args)

func request_action(kind:String,data:Dictionary={}) -> void:
	if ended:return
	if multiplayer.is_server():server_action(multiplayer.get_unique_id(),kind,data)
	else:get_parent().submit_action.rpc_id(1,kind,data)

func send_movement(pos:Vector3,yaw:float,motion:Vector3) -> void:
	if multiplayer.is_server():return
	if get_parent().has_method("submit_movement"):
		get_parent().submit_movement.rpc_id(1,pos,yaw,motion,Time.get_ticks_msec(),local_player().warp)

func accept_movement(id:int,pos:Vector3,yaw:float,motion:Vector3,stamp:=-1,warp:=-1) -> void:
	if not players.has(id) or not pos.is_finite() or not motion.is_finite() or not is_finite(yaw):return
	var p:FortPlayer=players[id]
	if p.health<=0 or p.mounted_ballista>=0:return
	if warp>=0 and warp!=p.warp:return
	if pos.distance_squared_to(p.position)>25.:
		# After a long transport stall, recover an over-limit rider once.
		# Leaving the client ahead would cause every later move to fail too.
		if warp>=0 and stamp>p.motion.latest and _allow(id,"motion_sync",.75):
			broadcast("recv_teleport",[id,p.position,false])
		return
	if Vector2(pos.x,pos.z).length()>frontier_radius()+1 or not vaults.valid_move(p,pos):return
	var now:=Time.get_ticks_msec()
	p.remote_pose(stamp if stamp>=0 else now,pos,yaw,motion.limit_length(35),now)

func add_network_player(id:int,info:Dictionary) -> void:
	recv_player(id,info)

func prepare_network_player(id:int,info:Dictionary) -> void:
	recv_player(id,info)

func recv_player(id:int,info:Dictionary) -> void:
	if players.has(id):return
	var player:=PlayerScript.new()
	player.name=str(id)
	player.setup(id,info)
	player_root.add_child(player)
	player.position.y=maxf(player.position.y,FortCastle.BASE+.1)
	player.target_position=player.position
	players[id]=player
	if multiplayer.is_server():FortSave.restore_player(self,player)
	smith.apply(player)
	if multiplayer.is_server() and progression:progression.grant_loot(player)
	if multiplayer.is_server() and encounters:encounters.grant_loot(player)
	if multiplayer.is_server() and expedition and expedition.bosses_defeated>0:
		var owned:PackedStringArray=player.owned_weapons.duplicate()
		if "Runeblade" not in owned:owned.append("Runeblade")
		recv_loadout(id,owned,player.weapon,player.loadout_revision+1)

func remove_network_player(id:int) -> void:
	broadcast("recv_remove_player",[id])

func recv_remove_player(id:int) -> void:
	if players.has(id):
		if multiplayer.is_server():
			pieces.plans.settle(id)
			saved_characters[players[id].class_id]=FortSave.player_state(players[id])
			vaults.depart(id,true)
			kingdom.depart(id,true)
		if multiplayer.is_server():
			for d in defenses.values():
				if d.get("work_owner",-1)==id:d["owner_class"]=players[id].class_id
		players[id].queue_free()
		players.erase(id)
	ready_votes.erase(id)
	for d in defenses.values():
		if d.occupant==id:d.occupant=-1

func local_player() -> FortPlayer:
	return players.get(multiplayer.get_unique_id())

func snapshot(with_swarm:=true) -> Dictionary:
	var roster:Dictionary={}
	for id in players:
		var p:FortPlayer=players[id]
		roster[id]={"pos":p.position,"yaw":p.visual_root.rotation.y,"velocity":p.velocity,"health":p.health,"carry":p.carrying.duplicate(),"travel":p.travel_mode,"ability":p.ability_cooldown,"down":p.down_time,"mount":p.mounted_ballista,"rally":p.rally_time}
		roster[id].merge({"weapon":p.weapon,"owned":p.owned_weapons,"loadout_revision":p.loadout_revision})
		roster[id].merge({"weapon_levels":p.weapon_levels,"weapon_revision":p.weapon_revision})
		roster[id].merge({"pack_level":p.backpack_level,"relics":p.relics,"armor":p.armor,"progression_revision":p.progression_revision})
		roster[id].merge(FortStats.state(p))
		roster[id]["buffs"]=p.buffs.duplicate()
		roster[id].warp=p.warp
		roster[id].stamp=Time.get_ticks_msec() if id==1 else maxi(0,p.motion.latest)
	var swarm:Dictionary={}
	for id in enemies if with_swarm else []:
		var e:Dictionary=enemies[id]
		swarm[id]={"pos":e.node.position,"yaw":e.node.rotation.y,"hp":e.hp,"attack":e.attack}
		if e.kind=="Sapper":swarm[id]["armed"]=float(e.get("fuse_at",0))>0
	var buildings:Dictionary={}
	for id in defenses:
		buildings[id]={"hp":defenses[id].hp,"max_hp":defenses[id].max_hp,"level":defenses[id].get("level",1)}
		buildings[id].merge(FortConstruction.state(defenses[id]))
		buildings[id].merge(FortGates.state(defenses[id]))
		buildings[id].merge({"position":defenses[id].node.position,"rotation":defenses[id].node.rotation.y})
		buildings[id].merge({"burning":defenses[id].get("burning",0.0),"charred":defenses[id].get("charred",false)})
		buildings[id]["aim"]=defenses[id].get("aim",Vector3.FORWARD.rotated(Vector3.UP,defenses[id].node.rotation.y))
	return {"vault_pulse":vaults.pulse(),"players":roster,"enemies":swarm,"defenses":buildings,"shared":shared.duplicate(),"level":workshop_level,"crystals":lifetime_crystal,"fort":fort_health,"night":is_night,"wave":wave,"time":phase_time,"votes":ready_votes.size(),"hearth_level":hearth_level,"raid_spawned":raid_spawned,"progression":progression.state(),"raid":director.state(with_swarm),"solo_rescue_wave":solo_rescue_wave,"expedition":expedition.state(),"pets":pets.state(),"encounters":encounters.state()}

func full_state() -> Dictionary:
	var state:=snapshot()
	state["castle"]=castle.state()
	state["pieces"]=pieces.state()
	state["roads"]=roads.state()
	state["home"]=home.state()
	state["smith"]=smith.state()
	state["vaults"]=vaults.state()
	state["kingdom"]=kingdom.state()
	var resources:Dictionary={}
	for id in resource_nodes:resources[id]=resource_nodes[id].amount
	state["resources"]=resources
	var buildings:Array=[]
	for id in defenses:
		var d:Dictionary=defenses[id]
		buildings.append([id,d.kind,d.node.position,d.node.rotation.y,d.max_hp,d.temporary])
	state["buildings"]=buildings
	var swarm:Array=[]
	for id in enemies:
		var e:Dictionary=enemies[id]
		swarm.append([id,e.kind,e.node.position,e.max_hp,e.get("camp",-1),e.get("elite","")])
		if e.has("briar_cast"):
			if not state.has("briar_warnings"):state.briar_warnings=[]
			state.briar_warnings.append([id,e.briar_cast,e.briar_point,e.briar_at-clock,e.briar_heading])
		if e.has("vale_cast"):
			if not state.has("vale_warnings"):state.vale_warnings=[]
			state.vale_warnings.append([id,e.vale_cast,e.node.position,e.get("vale_finish",e.node.position),e.vale_at-clock])
	state["swarm"]=swarm
	state["ended"]=ended
	state["victory"]=fort_health>0
	return state

func recv_full(state:Dictionary) -> void:
	expedition.receive(state.get("expedition",{}))
	set_hearth_level(int(state.get("hearth_level",1)))
	for args in state.buildings:callv("recv_defense",args)
	pieces.receive(state.get("pieces",{}))
	for args in state.swarm:callv("recv_enemy",args)
	for id in state.resources:
		recv_resource(int(id),int(state.resources[id]),false)
	vaults.receive(state.get("vaults",{}))
	kingdom.receive(state.get("kingdom",{}))
	smith.receive(state.get("smith",{}))
	recv_snapshot(state)
	if not multiplayer.is_server():roads.receive(state.get("roads",{}))
	if not multiplayer.is_server():home.receive(state.get("home",{}))
	if not multiplayer.is_server():FortRaidcraft.Vale.sync_warnings(self,state.get("vale_warnings",[]))
	if not multiplayer.is_server():
		for args in state.get("briar_warnings",[]):receive("recv_briar",args)
	if state.ended:recv_end(state.victory,director.summary)

func recv_snapshot(state:Dictionary) -> void:
	vaults.follow(state.get("vault_pulse",{}))
	castle.receive(state.get("castle",{}))
	expedition.receive(state.get("expedition",{}))
	if not multiplayer.is_server():pets.receive(state.get("pets",{}))
	set_hearth_level(int(state.get("hearth_level",1)))
	raid_spawned = int(state.get("raid_spawned",0))
	if not multiplayer.is_server():director.receive(state.get("raid",{}))
	solo_rescue_wave=maxi(solo_rescue_wave,int(state.get("solo_rescue_wave",-1)))
	progression.receive(state.get("progression",{}))
	encounters.unlock(hearth_level)
	encounters.receive(state.get("encounters",{}))
	shared=GameData.stock(state.shared);workshop_level=state.level;lifetime_crystal=state.crystals
	fort_health=state.fort;is_night=state.night;wave=state.wave;phase_time=state.time
	for raw_id in state.players:
		var id:=int(raw_id)
		if not players.has(id):continue
		var data:Dictionary=state.players[raw_id]
		var p:FortPlayer=players[id]
		if not multiplayer.is_server() and not p.is_local_player() and p.warp==data.get("warp",0):
			# A late inventory snapshot must never pull a moving dwarf backwards.
			var now:=Time.get_ticks_msec()
			if p.motion.latest<0 or now-p.motion.arrived>220:
				p.remote_pose(data.get("stamp",now),data.pos,data.yaw,data.velocity,now)
		p.health=data.health;p.carrying=data.carry.duplicate();p.set_travel_mode(data.travel)
		if data.has("stats_revision") and not multiplayer.is_server():FortStats.apply(p,data)
		if not multiplayer.is_server():p.buffs=data.get("buffs",{}).duplicate()
		p.ability_cooldown=data.ability;p.down_time=data.down;p.mounted_ballista=data.mount;p.rally_time=data.rally
		recv_loadout(id,data.get("owned",PackedStringArray(["Axe"])),data.get("weapon","Axe"),data.get("loadout_revision",0))
		p.apply_weapon_levels(data.get("weapon_levels",{}),int(data.get("weapon_revision",0)))
		p.apply_progression(data.get("pack_level",0),data.get("relics",PackedStringArray()),data.get("armor",false),data.get("progression_revision",0))
	for raw_id in state.enemies:
		var id:=int(raw_id)
		if not enemies.has(id):continue
		var data:Dictionary=state.enemies[raw_id]
		enemies[id].target=data.pos;enemies[id].yaw=data.yaw;enemies[id].hp=data.hp;enemies[id].attack=data.attack
		enemies[id].warning_armed=bool(data.get("armed",false))
	for raw_id in state.defenses:
		var id:=int(raw_id)
		if defenses.has(id):
			var data:Dictionary=state.defenses[raw_id]
			if int(data.get("level",1))<int(defenses[id].get("level",1)):continue
			if int(data.get("work_revision",0))<int(defenses[id].get("work_revision",0)):continue
			if int(data.get("gate_revision",0))<int(defenses[id].get("gate_revision",0)) or int(data.get("gate_sequence",0))<int(defenses[id].get("gate_sequence",0)):
				data=data.duplicate();data.merge(FortGates.state(defenses[id]),true)
			defenses[id].merge(data,true)
			if data.has("position"):defenses[id].node.position=data.position;defenses[id].node.rotation.y=data.rotation
			construction.visual(defenses[id])
			progression.defense_visual(defenses[id])
			if not local_player() or local_player().mounted_ballista!=id:FortBattlements.pose(defenses[id])

## Host: the raid's positions for the other machines, 17 bytes a raider in packets of 64.
## Raiders near a dwarf go out every time; the rest take turns, every other time.
const SWARM_RECORD:=17
var swarm_tick:=0
func enemy_packets()->Array[PackedByteArray]:
	swarm_tick+=1
	var packets:Array[PackedByteArray]=[]
	var buffer:=PackedByteArray();buffer.resize(64*SWARM_RECORD);var count:=0
	for id in enemies:
		var e:Dictionary=enemies[id]
		if (int(id)+swarm_tick)%2==1 and not e.get("near",true):continue
		var pos:Vector3=e.node.position
		var at:=count*SWARM_RECORD
		buffer.encode_u32(at,int(id))
		buffer.encode_s16(at+4,clampi(roundi(pos.x*32.0),-32768,32767));buffer.encode_s16(at+6,clampi(roundi(pos.y*32.0),-32768,32767));buffer.encode_s16(at+8,clampi(roundi(pos.z*32.0),-32768,32767))
		buffer.encode_u8(at+10,roundi(fposmod(e.node.rotation.y,TAU)/TAU*255.0))
		buffer.encode_float(at+11,e.hp)
		buffer.encode_u8(at+15,clampi(roundi(e.attack*20.0),0,255))
		buffer.encode_u8(at+16,1 if e.kind=="Sapper" and float(e.get("fuse_at",0))>0 else 0)
		count+=1
		if count==64:packets.append(buffer.duplicate());count=0
	if count>0:packets.append(buffer.slice(0,count*SWARM_RECORD))
	return packets

func recv_enemy_packet(packet:PackedByteArray)->void:
	for at in range(0,packet.size()-SWARM_RECORD+1,SWARM_RECORD):
		var e:Variant=enemies.get(packet.decode_u32(at))
		if e==null:continue
		var pos:=Vector3(packet.decode_s16(at+4),packet.decode_s16(at+6),packet.decode_s16(at+8))/32.0
		# Walk to the new spot at the pace that gets there as the next report is due.
		var since:=clampf(clock-float(e.get("heard",clock-.1)),.06,.4)
		e.heard=clock;e.pace=(e.node as Node3D).position.distance_to(pos)/since
		e.target=pos;e.yaw=packet.decode_u8(at+10)/255.0*TAU;e.hp=packet.decode_float(at+11);e.attack=packet.decode_u8(at+15)/20.0
		e.warning_armed=packet.decode_u8(at+16)==1

func recv_enemy_snapshot(state:Dictionary)->void:
	for raw_id in state:
		var id:=int(raw_id)
		if not enemies.has(id):continue
		var data:Dictionary=state[raw_id]
		enemies[id].target=data.pos;enemies[id].yaw=data.yaw;enemies[id].hp=data.hp;enemies[id].attack=data.attack
		enemies[id].warning_armed=bool(data.get("armed",false))

func _process(delta:float) -> void:
	var lap:=Time.get_ticks_usec() if profiling else 0
	construction.draw_range()
	clock+=delta
	toast_time=maxf(0,toast_time-delta)
	_update_lighting(delta)
	FortGround.ensure(self)
	FortVista.follow(self)
	_update_preview()
	battlements.tick(delta)
	gates.tick(delta)
	pieces.tick(delta)
	roads.trails.art.animate(delta)
	expedition.tales.animate(delta)
	_update_resource_focus()
	lap=_lap("scene",lap)
	_animate_enemies(delta)
	raiders.visual_tick()
	FortStrike.tick(self)
	if ended or not multiplayer.is_server():crowd.draw()
	lap=_lap("animate",lap)
	if ended:return
	pets.tick(delta)
	home.tick(delta)
	vaults.tick(delta)
	kingdom.tick(delta)
	if not vaults.running():phase_time=maxf(0,phase_time-delta)
	if not multiplayer.is_server():return
	expedition.tick(delta)
	castle.tick()
	progression.tick()
	roads.tick()
	encounters.tick()
	raiders.tick()
	wildlife.tick()
	FortFire.tick(self,delta)
	for id in players:
		var p:FortPlayer=players[id]
		if p.health<=0 and p.down_time<=0 and not vaults.inside(id):_respawn(int(id))
		# Glowspore Salve and hearty meals: a slow, steady mend for every dwarf on their feet.
		elif p.health>0 and p.health<p.max_health and FortAttune.regeneration(self)+FortCooking.regeneration(p)>0.0 and clock>=float(p.get_meta("salve_at",0.0)):
			p.set_meta("salve_at",clock+1.0);_set_health(int(id),minf(p.max_health,p.health+FortAttune.regeneration(self)+FortCooking.regeneration(p)))
		FortCooking.tick(self,p,delta)
	for hit in delayed_hits.duplicate():
		if clock>=hit.when:
			delayed_hits.erase(hit)
			_resolve_hit(hit.id,hit.direction,hit.get("weapon","Axe"),int(hit.get("step",0)))
	if phase_time<=0 and not vaults.running():_advance_phase()
	if ended:
		crowd.draw();return
	if is_night:
		director.tick(delta)
	lap=_lap("host",lap)
	_simulate_enemies(delta)
	lap=_lap("enemies",lap)
	crowd.draw()
	lap=_lap("crowd",lap)
	defense_timer-=delta
	if defense_timer<=0:
		defense_timer=0.1;defense_phase=(defense_phase+1)%8
		_tick_defenses(defense_phase)
	for id in defenses.keys():
		var d:Dictionary=defenses[id]
		if d.temporary:
			d.life-=delta
			if d.life<=0:broadcast("recv_remove_defense",[id])
	for id in resource_nodes:
		var r:Dictionary=resource_nodes[id]
		if r.amount<=0:
			r.respawn-=delta
			if r.respawn<=0 and resource_respawn_clear(r):
				broadcast("recv_resource",[id,FortForestry.capacity(r),false])
			elif r.respawn<=0:r.respawn=5.0
	if clock>=float(get_meta("vista_check",0.0)):
		set_meta("vista_check",clock+1.0);FortVista.cull_buried(self)
	lap=_lap("upkeep",lap)
	snapshot_timer-=delta
	if snapshot_timer<=0:
		snapshot_timer=0.08
		if players.size()>1 and get_parent().has_method("broadcast_snapshot"):get_parent().broadcast_snapshot(snapshot(false),enemy_packets())
	lap=_lap("snapshot",lap)

func _update_lighting(delta:float)->void:
	var t:=1.0-clampf(phase_time/(night_length(wave) if is_night else day_length()),0,1)
	FortVista.update_light(self,delta,t)

func _advance_phase()->void:
	ready_votes.clear()
	if is_night:
		director.finish()
		director.forecast()
		for id in enemies.keys():
			if int(enemies[id].get("camp",-1))<0 and not FortEncounters.is_wild(int(enemies[id].get("camp",-1))) and enemies[id].kind not in ["Colossus","Kilnmaw"]:broadcast("recv_enemy_dead",[id])
		expedition.maw.dawn()
		broadcast("recv_phase",[false,wave,day_length()])
		expedition.day_start()
		roads.dawn()
		kingdom.dawn()
		encounters.legion.dawn()
		for p in players.values():
			if p.health>0:_set_health(p.peer_id,minf(p.max_health,p.health+(50 if kingdom.has(4) else 35)))
		var report:=director.summary
		broadcast("recv_notice",["DAWN   ·   %d defeated   ·   %d wood spent on repairs   ·   %d%% hearth left"%[report.get("kills",0),report.get("wood",0),roundi(fort_health/fort_max_health*100)]])
		if autosave_enabled:save_expedition("autosave")
	else:
		for peer in kingdom.visits.keys():kingdom.depart(peer)
		raid_spawned=0
		broadcast("recv_phase",[true,wave+1,night_length(wave+1)])
		director.start()
		expedition.night_start()

func recv_warning(index:int,pulses:int,heading:String,lane:int,seconds:int)->void:
	show_toast("ASSAULT %d / %d    ·    %s    ·    %ds"%[index,pulses,heading,seconds],seconds)
	var bearing:=Vector3.BACK.rotated(Vector3.UP,lane*PI/2)
	sound.play_at("night",bearing*14,-8.0,1.15,90.0)
	if seconds>3:sound.play("deposit",-4)

func recv_phase(night:bool,new_wave:int,seconds:float)->void:
	is_night=night;wave=new_wave;phase_time=seconds
	get_node("/root/Buildcade").phase(night,new_wave)
	if kingdom and night:
		kingdom.ui.close();kingdom.art.population.refresh()
	show_toast("NIGHT %d · Defend the hearth!"%wave if night else "DAWN · The swarm retreats. Heal, gather, rebuild.",5)
	sound.play("night" if night else "dawn",-10)
	create_tween().tween_callback(func():
		if local_player():sound.voice(local_player(),"night" if night else "dawn")).set_delay(2.4)

func night_length(night:int)->float:
	var base:=NIGHT_LENGTH+mini(29,maxi(0,night-1))*5.0+(hearth_level-1)*15.0
	return base if hearth_level<=3 else maxf(base,(maxf(52,build_radius()+15)-8)/1.8+74)

func day_length()->float:return DAY_LENGTH+(hearth_level-1)*30.0

func resource_respawn_clear(r:Dictionary)->bool:
	if kingdom and kingdom.covers(r.node.position,2.3):return false
	if castle and castle.blocks_resource(r.node.position):return false
	# Use the same setback as a new foundation, including across cell seams.
	if pieces:
		var pos:Vector3=r.node.position
		for x in range(ceili((pos.x-2.7)/4.),floori((pos.x+2.7)/4.)+1):
			for z in range(ceili((pos.z-2.7)/4.),floori((pos.z+2.7)/4.)+1):
				if pieces.pieces.has(FortPieces.key(0,x,z,0)) and Vector2(x*4.-pos.x,z*4.-pos.z).length()<2.7:return false
	for d in defenses.values():
		var offset:Vector3=(r.node.position-d.node.position).rotated(Vector3.UP,-d.node.rotation.y)
		if FortPlacement.is_wall(d.kind):
			if absf(offset.x)<FortPlacement.wall_width(d.kind)*.5+.65 and absf(offset.z)<1.15 and absf(offset.y)<3:return false
		elif Vector2(offset.x,offset.z).length()<3.0 and absf(offset.y)<5:return false
	for p in players.values():
		if p.position.distance_to(r.node.position)<1.5:return false
	return true

func configure_opening_day(crew_size:=0)->void:
	if multiplayer.is_server() and wave==0 and not is_night:
		phase_time=180.0 if maxi(crew_size,players.size())==1 else DAY_LENGTH
		show_toast("Follow the gold inlay. Your stockpile can fund two watchtowers.",6)

func _allow(id:int,action:String,interval:float)->bool:
	var key:="%d/%s"%[id,action]
	if clock<float(cooldowns.get(key,-100)):return false
	cooldowns[key]=clock+interval
	return true

func server_action(id:int,kind:String,data:Dictionary) -> void:
	if not multiplayer.is_server() or ended or not players.has(id):return
	var p:FortPlayer=players[id]
	if kind=="kingdom":kingdom.action(id,data);return
	if kingdom.inside(id) and kind!="interact":return
	if kind=="vault":vaults.action(id,data);return
	if vaults.inside(id) and kind not in ["attack","ability","interact","equip_weapon","forge_blink"]:return
	if kind in ["unstuck","unstuck_auto","unstuck_fall"]:FortRecovery.request(self,id,kind=="unstuck_auto",kind=="unstuck_fall");return
	if p.health<=0:return
	match kind:
		"home":home.action(id,data)
		"smith":smith.action(id,data)
		"forge_blink":
			if p.boons.has("blink") and _allow(id,"forge_blink",2.8):
				broadcast("recv_fx",[p.position+Vector3.UP*.64,Color("#b29bff"),"","build"])
		"bell":expedition.resolve_bell(p,bool(data.get("restore",false)))
		"ping":
			if not _allow(id,"ping",2.0):return
			var target:=p.position
			var note:="Regroup"
			var work:=construction.nearest(p)
			if work>=0:
				target=defenses[work].node.position
				note="Help build"
			elif is_night:
				var enemy:=_nearest_enemy(p.position,18)
				if enemy>=0:target=enemies[enemy].node.position
				note="Danger"
			for other in players.values():
				if other.health<=0 and other.position.distance_to(p.position)<14:
					target=other.position;note="Revive "+other.display_name;break
			broadcast("recv_notice",["%s   ·   %s   ·   %s %dm from home"%[p.display_name,note,FortBalance.FRONT_NAMES[FortSiegeIndicators.sector(target)],target.length()]])
			broadcast("recv_fx",[target+Vector3.UP*2,Color("#ffd277"),note.to_upper(),"ability"])
		"castle_plan":
			var target:Dictionary=data.get("target",{})
			if target.has_all(["x","z","floor"]):castle.plan(id,str(data.get("from","")),{"x":int(target.x),"z":int(target.z),"floor":int(target.floor)},str(data.get("kind","")),int(data.get("revision",-1)),str(data.get("clearance_token","")))
		"castle_fund":castle.fund(id,str(data.get("key","")),bool(data.get("shared",false)),int(data.get("revision",-1)))
		"castle_task":castle.begin_task(id,str(data.get("key","")),str(data.get("task","")),int(data.get("revision",-1)))
		"castle_perimeter":FortPerimeter.activate(castle,id,str(data.get("key","")),int(data.get("revision",-1)))
		"castle_farm":FortFarms.build(castle,id,str(data.get("key","")),str(data.get("kind","")),int(data.get("revision",-1)))
		"stat_point":FortStats.spend(self,id,str(data.get("stat","")))
		"castle_cancel":castle.cancel(id,str(data.get("key","")),int(data.get("revision",-1)))
		"merchant_trade":FortMerchant.trade(self,id,str(data.get("key","")),str(data.get("resource","")),bool(data.get("sell",false)),int(data.get("revision",-1)),int(data.get("day",-1)))
		"castle_assign":castle.assign(id,str(data.get("key","")),str(data.get("resource","")),int(data.get("revision",-1)))
		"castle_remodel":FortCastleRemodel.begin(castle,id,str(data.get("key","")),str(data.get("kind","")),int(data.get("revision",-1)))
		"attack":
			var dir:Vector3=data.get("direction",Vector3.FORWARD)
			if not dir.is_finite() or Vector2(dir.x,dir.z).length()<0.01:return
			var weapon_data:Dictionary=GameData.WEAPONS[p.weapon]
			if p.mounted_ballista>=0 or not _allow(id,"attack",float(weapon_data.cooldown)*FortStats.cooldown_multiplier(p)*.97):return
			dir=dir.normalized() if GameData.ranged(p.weapon) else Vector3(dir.x,0,dir.z).normalized()
			var step:=FortStrike.advance(p,clock,float(weapon_data.cooldown)*FortStats.cooldown_multiplier(p))
			broadcast("recv_action",[id,"attack",p.position+dir,step])
			delayed_hits.append({"id":id,"direction":dir,"when":clock+FortStrike.windup(p.weapon,step),"weapon":p.weapon,"step":step})
		"craft_weapon":_craft_weapon(id,str(data.get("weapon","")))
		"upgrade_weapon":_upgrade_weapon(id,str(data.get("weapon","")),int(data.get("level",0)))
		"equip_weapon":_equip_weapon(id,str(data.get("weapon","")))
		"upgrade_hearth":_upgrade_hearth(id,int(data.get("level",0)))
		"attune":FortAttune.request(self,id,str(data.get("kind","")),int(data.get("rank",-1)))
		"cook":FortCooking.cook(self,id,str(data.get("dish","")))
		"eat":FortCooking.eat(self,id,str(data.get("dish","")))
		"craft_pack":progression.craft_pack(id,int(data.get("level",-1)))
		"upgrade_defense":progression.upgrade_defense(id,int(data.get("id",-1)),int(data.get("level",-1)))
		"work_defense":construction.work(id,int(data.get("id",-1)))
		"cancel_construction":construction.cancel(id,int(data.get("id",-1)),int(data.get("revision",-1)))
		"salvage_defense":construction.salvage(id,int(data.get("id",-1)),int(data.get("revision",-1)))
		"recruit_pet":pets.recruit(id,int(data.get("kind",-1)),int(data.get("revision",-1)))
		"assign_pet":pets.assign(id,int(data.get("id",-1)),str(data.get("resource","")),int(data.get("revision",-1)))
		"release_pet":pets.release(id,int(data.get("id",-1)),int(data.get("revision",-1)))
		"gate":gates.request(id,int(data.get("id",-1)),int(data.get("revision",-1)),data.get("auto"))
		"interact":_interact(id,bool(data.get("held",false)),int(data.get("gate",-1)),int(data.get("gate_revision",-1)))
		"repair":
			if _allow(id,"work",0.60):_repair(id)
		"ability":_ability(id)
		"build":
			if _allow(id,"build",0.50):_build(id,data)
		"piece_plan":pieces.plans.request(id,data)
		"piece_undo":pieces.plans.undo(id)
		"piece_place":pieces.request_place(id,data)
		"piece_remove":pieces.request_remove(id,int(data.get("key",-1)))
		"travel":FortMounts.request(self,p,int(data.get("mode",0)))
		"ballista":_fire_ballista(id,data.get("direction",Vector3.FORWARD))
		"ballista_aim":
			var direction:Vector3=data.get("direction",Vector3.ZERO)
			if defenses.has(p.mounted_ballista) and _allow(id,"aim",.06):FortBattlements.aim(defenses[p.mounted_ballista],direction)
		"ready":
			if vaults.running():personal(id,"Night waits for the dungeon party");return
			if not is_night:
				ready_votes[id]=true
				broadcast("recv_notice",["%d / %d dwarves ready for night"%[ready_votes.size(),players.size()]])
				if ready_votes.size()>=players.size():phase_time=minf(phase_time,3.0)

func player_attack(_player:FortPlayer,direction:Vector3)->void:
	request_action("attack",{"direction":direction})

func player_interact(_player:FortPlayer,held:=false)->void:
	if not held and not menu_open and not local_build_mode and kingdom.focus(_player):return
	if kingdom.inside(_player.peer_id) or kingdom.near(_player)>=0:
		request_action("interact",{"held":held});return
	if vaults.inside(_player.peer_id):request_action("interact",{"held":held});return
	if not held and not menu_open and not local_build_mode and vaults.focus_gate(_player):return
	if not held and not menu_open and _player.is_local_player() and not local_build_mode and hud.house.visit(_player):return
	if not held and not menu_open and _player.is_local_player() and _player.mounted_ballista<0 and not local_build_mode and FortCooking.nearest(self,_player.position)>=0:
		hud.cook.open_panel();return
	var merchant_key:=FortMerchant.nearest(self,_player.position)
	if not held and merchant_key!="" and not menu_open:
		hud.merchant.open_panel(merchant_key);return
	if _player.is_local_player() and _player.mounted_ballista<0 and not local_build_mode and _player.position.distance_to(FortHearthGrowth.workshop(self))<3.2:
		var rescue:=false
		for ally in players.values():
			if ally.health<=0 and _player.position.distance_to(ally.position)<2.7:rescue=true
		if not rescue and construction.nearest(_player)<0:
			open_forge()
			return
	var gate_id:=gates.nearest(_player.position)
	request_action("interact",{"held":held,"gate":gate_id,"gate_revision":int(defenses[gate_id].get("gate_revision",0)) if gate_id>=0 else -1})

func cycle_weapon(p:FortPlayer,step:=1)->void:
	if p.owned_weapons.size()<2:
		show_toast("Visit the WORKSHOP and press E to craft a weapon.")
		return
	var selected:String=p.get_meta("wheel_weapon",p.weapon) if clock<float(p.get_meta("wheel_until",0)) else p.weapon
	var next:int=posmod(p.owned_weapons.find(selected)+step,p.owned_weapons.size())
	p.set_meta("wheel_weapon",p.owned_weapons[next]);p.set_meta("wheel_until",clock+.35)
	request_action("equip_weapon",{"weapon":p.owned_weapons[next]})

func _craft_weapon(id:int,kind:String)->void:
	var p:FortPlayer=players[id]
	if not GameData.WEAPONS.has(kind):return
	if p.position.distance_to(FortHearthGrowth.workshop(self))>=3.2 or p.mounted_ballista>=0:
		personal(id,"Stand beside the workshop to craft.");return
	if clock<float(cooldowns.get("%d/attack"%id,0)):
		personal(id,"Finish your attack before changing weapons.");return
	if kind in p.owned_weapons:
		_equip_weapon(id,kind);return
	if not _allow(id,"craft",0.35):return
	var recipe:Dictionary=GameData.WEAPONS[kind]
	if hearth_level<int(recipe.get("tier",1)):personal(id,"Upgrade the hearth before forging this weapon.");return
	for resource in GameData.RESOURCES:
		if int(shared.get(resource,0))<int(recipe.get(resource,0)):personal(id,"Not enough shared supplies. Deposit your pack first.");return
	for resource in GameData.RESOURCES:
		if int(recipe.get(resource,0))>0:shared[resource]=int(shared.get(resource,0))-int(recipe[resource])
	p.owned_weapons.append(kind)
	broadcast("recv_loadout",[id,p.owned_weapons,kind,p.loadout_revision+1])
	broadcast("recv_notice",["%s forged %s. Press C to switch weapons."%[p.display_name,recipe.name]])
	broadcast("recv_fx",[FortHearthGrowth.workshop(self)+Vector3.UP,Color("#efbd70"),"FORGED","build"])

func _equip_weapon(id:int,kind:String)->void:
	var p:FortPlayer=players[id]
	if not kind in p.owned_weapons or p.mounted_ballista>=0:return
	if clock<float(cooldowns.get("%d/attack"%id,0)):
		personal(id,"Finish your attack before changing weapons.");return
	if kind==p.weapon or not _allow(id,"equip",0.04):return
	broadcast("recv_loadout",[id,p.owned_weapons,kind,p.loadout_revision+1])

func _upgrade_weapon(id:int,kind:String,expected:int)->void:
	var p:FortPlayer=players[id]
	if kind not in p.owned_weapons or expected!=int(p.weapon_levels.get(kind,1)) or expected<1 or expected>=GameData.MAX_GEAR_LEVEL:return
	if p.position.distance_to(FortHearthGrowth.workshop(self))>=3.2 or p.mounted_ballista>=0 or hearth_level<expected+1:return
	if not _allow(id,"forge_upgrade",.4):return
	var cost:=GameData.weapon_upgrade_cost(expected)
	for resource in cost:
		if int(shared.get(resource,0))<int(cost[resource]):personal(id,"Deposit more iron, crystals or aether to reinforce this weapon.");return
	for resource in cost:shared[resource]-=int(cost[resource])
	p.weapon_levels[kind]=expected+1;p.weapon_revision+=1;p.weapon_trim()
	broadcast("recv_full",[full_state()])
	personal(id,"%s reinforced to level %d / +%d%% base damage."%[GameData.WEAPONS[kind].name,expected+1,expected*25])

func recv_loadout(id:int,owned:PackedStringArray,kind:String,revision:int)->void:
	if not players.has(id) or not GameData.WEAPONS.has(kind):return
	var p:FortPlayer=players[id]
	if revision<p.loadout_revision:return
	p.loadout_revision=revision;p.owned_weapons=owned.duplicate()
	p.equip_weapon(kind)

func player_repair(_player:FortPlayer)->void:
	request_action("repair")

func player_ability(_player:FortPlayer)->void:
	request_action("ability")

func cycle_travel(p:FortPlayer)->void:
	if p.travel_mode>=FortMounts.HART:
		request_action("travel",{"mode":0});return
	if workshop_level<=1:hud.stable.toggle();return
	request_action("travel",{"mode":(p.travel_mode+1)%workshop_level})

func _interact(id:int,held:=false,gate_id:=-1,gate_revision:=-1)->void:
	if not players.has(id) or not _allow(id,"interact",0.65*FortStats.gather_multiplier(players[id])):return
	var p:FortPlayer=players[id]
	if p.mounted_ballista>=0:
		_mount(id,-1)
		return
	for other_id in players:
		var ally:FortPlayer=players[other_id]
		if ally.health<=0 and p.position.distance_to(ally.position)<2.7:
			revive_progress[other_id]=int(revive_progress.get(other_id,0))+1
			broadcast("recv_action",[id,"repair"])
			broadcast("recv_fx",[ally.position+Vector3.UP,Color("#9fe3cb"),"REVIVING %d / 3"%revive_progress[other_id],"ability"])
			if revive_progress[other_id]>=3:
				revive_progress.erase(other_id)
				_set_health(int(other_id),ally.max_health*0.6)
				ally.invulnerable=3.0
				broadcast("recv_notice",["%s helped %s back up!"%[p.display_name,ally.display_name]])
			return
	if vaults.inside(id):
		if vaults.deep.active() and not held:vaults.deep.interact(id)
		return
	if kingdom.interact(p) or kingdom.inside(id):return
	if not held and encounters.legion.rescue(p):return
	if p.position.distance_to(FortHearthGrowth.STOCKPILE)<3.2 and p.total_carried()>0:
		_deposit(id)
		return
	if roads.interact(id,held):return
	if FortPieces.Guilds.interact(self,id,held):return
	if not held and expedition.tales.interact(id):return
	if expedition.interact(id) or progression.interact(id) or encounters.interact(id):return
	var castle_key:=castle.nearest(p.position)
	if castle_key!="" and castle.rooms[castle_key].task!="":castle.work(id,castle_key);return
	var work_id:=construction.nearest(p)
	if work_id>=0:construction.work(id,work_id);return
	if gates.interact(id,held,gate_id,gate_revision):return
	var resource_id:=nearest_resource(p.position)
	if resource_id>=0:
		_gather(id,resource_id)
		return
	var ballista:=_nearest_defense(p.position,"Ballista",3.0)
	if ballista>=0:_mount(id,ballista)

func nearest_resource(pos:Vector3)->int:
	var best:=-1
	var distance:=2.7
	for id in resource_nodes:
		var r:Dictionary=resource_nodes[id]
		var d:float=pos.distance_to(r.node.position)
		if r.amount>0 and d<distance:best=int(id);distance=d
	return best

func _update_resource_focus()->void:
	var p:=local_player()
	if p and FortFoliage.grass_material:FortFoliage.grass_material.set_shader_parameter("dwarf_position",p.position)
	focused_resource=-1
	if p and p.health>0 and not vaults.local() and not kingdom.local() and not menu_open and not local_build_mode and not ended and p.mounted_ballista<0:
		focused_resource=nearest_resource(p.position)
	focus_ring.visible=focused_resource>=0
	focus_label.visible=focused_resource>=0 and not is_night
	if focused_resource<0:return
	var resource:Dictionary=resource_nodes[focused_resource]
	var capacity:int=FortForestry.capacity(resource)
	var color:=GameData.resource_color(resource.kind).lightened(0.25)
	focus_ring.position=resource.node.position+Vector3.UP*0.065
	# The ring lies on the slope the resource stands on.
	focus_ring.basis=Basis(Quaternion(Vector3.UP,FortGround.normal(resource.node.position.x,resource.node.position.z)))
	focus_ring.scale=Vector3.ONE*(1.0+sin(clock*3)*0.025)
	(focus_ring.material_override as StandardMaterial3D).albedo_color=color
	var toward_player:Vector3=p.position-resource.node.position
	toward_player.y=0
	focus_label.position=resource.node.position+Vector3.UP*1.7+toward_player.normalized()*0.55
	focus_label.modulate=color
	var filled:=ceili(float(resource.amount)/capacity*6)
	var requirement:=FortForestry.requirement(resource,p)
	if not requirement.is_empty():
		focus_label.text=FortForestry.title(resource)+"\n"+requirement
		return
	focus_label.text="%s / %s  %d / %d\n%s%s"%[FortForestry.title(resource),resource.kind,resource.amount,capacity,"■".repeat(filled),"·".repeat(6-filled)]

func _gather(id:int,resource_id:int)->void:
	if not players.has(id) or not resource_nodes.has(resource_id):return
	var p:FortPlayer=players[id]
	var r:Dictionary=resource_nodes[resource_id]
	if r.amount<=0 or p.position.distance_to(r.node.position)>2.7:return
	var requirement:=FortForestry.requirement(r,p)
	if not requirement.is_empty():personal(id,requirement);return
	if p.total_carried()>=p.carry_limit:
		personal(id,"Pack full. Bring it home to the shared stockpile.")
		return
	var amount:=mini(mini((3 if p.role_id==3 else 2)*expedition.gather_multiplier()+int(p.boons.get("timber" if r.kind=="wood" else "ore",0)),r.amount),p.carry_limit-p.total_carried())
	if amount>0 and r.amount>amount and p.total_carried()+amount<p.carry_limit and randf()<FortStats.bonus_chance(p)+.01*int(p.boons.get("find",0)):amount+=1
	if amount>0 and r.amount>amount and p.total_carried()+amount<p.carry_limit and randf()<FortAttune.gather_chance(self):amount+=1
	if amount>0 and r.amount>amount and p.total_carried()+amount<p.carry_limit and FortCooking.has(p,"bountiful"):amount+=1
	p.carrying[r.kind]=int(p.carrying.get(r.kind,0))+amount
	FortStats.award(self,id,2)
	roads.credit(r.kind,amount)
	r.respawn=65.0
	broadcast("recv_action",[id,"gather",r.node.position])
	broadcast("recv_resource",[resource_id,r.amount-amount,true])
	broadcast("recv_fx",[r.node.position+Vector3.UP,GameData.resource_color(r.kind),"","chop" if FortForestry.is_tree(r) else "mine"])
	broadcast("recv_gain",[id,r.node.position+Vector3.UP,r.kind,amount,"PACK"])

func recv_resource(id:int,amount:int,hit:bool)->void:
	if not resource_nodes.has(id):return
	var r:Dictionary=resource_nodes[id]
	var previous:int=r.amount
	if (previous>0)!=(amount>0):nav_changed(r.node.position,3.0)
	var destroyed:bool=hit and r.amount>0 and amount<=0 and FortForestry.is_tree(r)
	r.amount=amount
	var node:Node3D=r.node
	if not FortForestry.is_tree(r):
		var chunks:=ceili(float(amount)/float(FortForestry.capacity(r))*6.0)
		for chunk in node.find_children("HarvestChunk_*","Node3D",true,false):
			chunk.visible=chunk.name.get_slice("_",1).to_int()<chunks
		if r.has("deposit"):FortGround.Deposits.show_chunks(r,chunks)
		if r.kind in GameData.RARE:node.get_child(0).scale=Vector3.ONE*(.52+.08*chunks)
		if hit and amount<previous:
			FortParticles.mineral_hit(self,node.global_position,r.kind=="crystal")
			if r.kind in ["crystal","aether"] or r.kind in GameData.RARE:sound.play_at("crystal",node.global_position+Vector3.UP,-6.0)
	if destroyed:
		var leaf_color:=Color("#cf963d") if r.get("species","")=="Amberwood" else (Color("#bfa6d2") if r.get("tree",false) and r.kind!="wood" else Color.TRANSPARENT)
		FortParticles.tree_destroyed(self,node.global_position,id%3==2,leaf_color)
		sound.play_at("tree_fall",node.global_position+Vector3.UP*2,-2.0)
		tree_burst_count+=1
	FortSolids.harvest_collision(node,amount>0)
	var anim:AnimationPlayer=r.animation
	if amount>0:
		node.visible=true
		if anim:
			anim.play("Hit" if hit else "Idle",0.05)
			if hit:anim.seek(0,true)
		elif hit:
			var tween:=create_tween()
			tween.tween_property(node,"rotation:z",0.13,0.08)
			tween.tween_property(node,"rotation:z",0.0,0.18)
	elif hit and anim:
		anim.play("Destruction",0.05)
		var tween:=create_tween()
		tween.tween_interval(1.85)
		tween.tween_callback(func():
			if is_instance_valid(node) and r.amount<=0:node.hide())
	else:node.hide()

func _deposit(id:int,at:=FortHearthGrowth.STOCKPILE)->void:
	var p:FortPlayer=players[id]
	var amount:=p.total_carried()
	for kind in GameData.RESOURCES:shared[kind]=int(shared.get(kind,0))+int(p.carrying.get(kind,0))
	credit_crystals(int(p.carrying.crystal))
	p.carrying={"wood":0,"stone":0,"crystal":0}
	broadcast("recv_fx",[at+Vector3.UP,Color("#f2d18a"),"+%d to shared stock"%amount,"deposit"])

# Only newly earned resources count. Moving, buying and refunding shared stock do not.
func credit_crystals(amount:int)->void:
	if amount<=0 or not multiplayer.is_server():return
	lifetime_crystal+=amount
	var level:=3 if lifetime_crystal>=20 else (2 if lifetime_crystal>=8 else 1)
	if level>workshop_level:broadcast("recv_notice",["%s unlocked for everyone! Press T."%("Jetpacks" if level==3 else "Horses")])
	workshop_level=maxi(workshop_level,level)

const RIDE_WORK_TURN:=-0.8
func recv_action(id:int,kind:String,target:=Vector3.INF,step:=0)->void:
	if not players.has(id):return
	var p:FortPlayer=players[id]
	p.play_action(kind,step)
	if kind=="attack":sound.voice(p,"attack",.2)
	elif kind=="ability":sound.voice(p,"ability")
	if target.is_finite():
		var toward:Vector3=target-p.position
		if Vector2(toward.x,toward.z).length()>0.01:
			p.visual_root.rotation.y=atan2(toward.x,toward.z)
			# A rider works beside the pony's shoulder on the tool-hand side, so the pony stands half side-on.
			if FortMounts.riding(p.travel_mode) and kind=="gather":p.visual_root.rotation.y+=RIDE_WORK_TURN
			p.target_yaw=p.visual_root.rotation.y
	if kind=="attack" and not GameData.ranged(p.weapon):
		var power:=FortStrike.power(p.weapon,step)
		sound.play_at("swing",p.position+Vector3.UP,[-7.,-7.,-4.5,-5.][power],[1.,1.+.07*step,.82,.74][power])

func _resolve_hit(id:int,direction:Vector3,weapon_kind:="Axe",step:=0)->void:
	if not players.has(id) or players[id].health<=0:return
	var p:FortPlayer=players[id]
	if vaults.inside(id):
		vaults.strike(p,direction,weapon_kind,false,step);return
	if GameData.ranged(weapon_kind):
		_fire_crossbow(p,direction,weapon_kind)
		return
	var weapon_data:Dictionary=GameData.WEAPONS[weapon_kind]
	var struck:=[]
	var last_blow:=FortStrike.finisher(weapon_kind,step)
	var limit:=int(weapon_data.get("targets",5 if weapon_kind=="Hammer" else 3))+(int(FortStrike.FINISHER.targets) if last_blow else 0)
	for enemy_id in enemies.keys():
		var e:Dictionary=enemies[enemy_id]
		var offset:Vector3=e.node.position-p.position
		if absf(offset.y)>2.2:continue
		offset.y=0
		if offset.length()<weapon_data.range and direction.dot(offset.normalized())>(.9 if weapon_kind=="Pike" else .10):
			if not FortSiege.clear(self,p.position,e.node.position):continue
			var damage:float=weapon_data.damage+(13.0 if p.role_id==0 else 0.0)
			if weapon_kind=="Hammer" and "Embermaul" in p.relics:damage+=28;e.stun=maxf(e.stun,1.5)
			if weapon_kind in ["Hammer","Greatmaul","Warpick","Runeblade"]:e.stun=maxf(e.stun,.2 if e.kind=="Colossus" else .75)
			if weapon_kind=="Warpick" and e.kind=="Shieldguard":damage*=1.5
			var push:=float(weapon_data.get("knockback",3.0 if weapon_kind=="Hammer" else .45))
			if last_blow:damage*=FortStrike.FINISHER.damage;push*=FortStrike.FINISHER.knockback
			_damage_enemy(int(enemy_id),damage*p.weapon_power(weapon_kind),direction*push)
			struck.append(int(enemy_id))
			if struck.size()>=limit:break
	if not struck.is_empty():
		vaults.heal_on_hit(p)
		broadcast("recv_strike",[id,struck,FortStrike.power(weapon_kind,step)])
	if weapon_kind in ["Hammer","Greatmaul"]:broadcast("recv_fx",[p.position+direction*1.8,Color("#d4b47c"),"","hammer"])

func _fire_crossbow(p:FortPlayer,direction:Vector3,kind:="Crossbow")->void:
	var shot:=FortAim.solution(self,p,direction,false,kind)
	if shot.enemy>=0:
		_damage_enemy(shot.enemy,(80.0 if kind=="Crossbow" and "Stormstring" in p.relics else float(GameData.WEAPONS[kind].damage))*p.weapon_power(kind),direction*0.3)
	broadcast("recv_fx",[shot.origin,Color("#c8e5ca"),"bolt","crossbow",shot.point])
	FortAdvancedArsenal.ranged_effect(self,p,kind,shot)
	if shot.enemy>=0:vaults.heal_on_hit(p)


func _ability(id:int)->void:
	var p:FortPlayer=players[id]
	var interval:=(30.0 if p.role_id==2 else 12.0)*FortStats.cooldown_multiplier(p)/(1.+.01*int(p.boons.get("focus",0)))
	if not _allow(id,"ability",interval):return
	p.ability_cooldown=interval
	broadcast("recv_action",[id,"ability"])
	if vaults.inside(id):
		if p.role_id==0:vaults.strike(p,Vector3.FORWARD,p.weapon,true)
		if p.role_id==2:
			vaults.cannon[id]={"pos":FortVaults.B.flat(p.position),"ends":vaults.elapsed+11.,"next":vaults.elapsed}
			broadcast("recv_fx",[p.position,FortInterface.GOLD,"SENTRY","build"]);return
	match p.role_id:
		0:
			broadcast("recv_fx",[p.position,GameData.class_data(0).color,"GROUND SLAM","ability"])
			for enemy_id in enemies.keys():
				var e:Dictionary=enemies[enemy_id]
				if p.position.distance_to(e.node.position)<6:
					e.stun=2.0;e.taunt=id;e.taunt_until=clock+8.0
					_damage_enemy(int(enemy_id),65,(e.node.position-p.position).normalized())
		1:
			for ally in players.values():
				if ally.health>0 and p.position.distance_to(ally.position)<10:
					_set_health(ally.peer_id,ally.health+45)
					ally.rally_time=6
			broadcast("recv_fx",[p.position,Color("#8fe0c5"),"RALLY · HEAL + HASTE","ability"])
		2:
			var pos:=p.position+Vector3(2.4,0,0)
			var floor_point:=FortNavigation.floor_point(self,pos+Vector3.UP*.5,p)
			if not floor_point.is_finite():
				p.ability_cooldown=0;cooldowns.erase("%d/ability"%id);personal(id,"Aim your field turret at solid ground.");return
			pos=floor_point
			if castle and absf(pos.y-castle.floor_at(pos))<.2:pos.y=castle.floor_at(pos)
			if not build_block_reason("Watchtower",pos,0,true).is_empty():
				p.ability_cooldown=0;cooldowns.erase("%d/ability"%id)
				personal(id,"Move to open ground to deploy your field turret.")
				return
			_spawn_defense("Watchtower",pos,0,true)
			broadcast("recv_fx",[pos,Color("#efc883"),"FIELD TURRET","build"])
		3:
			broadcast("recv_fx",[p.position,Color("#96dd95"),"TRAILBLAZE","ability"])
			if p.is_local_player():p.dash_time=0.40
			else:get_parent().send_personal_event(id,"dash",{})


func toggle_build_mode()->void:
	construction.suggested=Vector3.INF
	local_build_mode=not local_build_mode
	if not local_build_mode and is_instance_valid(preview):preview.hide()
	if not local_build_mode:pieces.plans.reset();pieces.hide()

func select_build(index:int)->void:
	pieces.plans.reset()
	selected_build=clampi(index,0,GameData.BUILD_ORDER.size()-1)
	build_tab=selected_build/10
	local_build_mode=true

func select_build_slot(slot:int)->void:
	if local_build_mode and build_tab>=2:
		if pieces.plans.active:
			if slot<pieces.plans.BOOK.size():pieces.plans.choose(slot)
			return
		if pieces.plans.line:pieces.plans.reset()
		if slot<FortPieces.TABS[build_tab-2].items.size():pieces.select(build_tab-2,slot)
		return
	var index:=(selected_build/10)*10+slot if local_build_mode else slot
	if index<GameData.BUILD_ORDER.size():select_build(index)

func cycle_build(step:int)->void:
	if pieces.plans.active:pieces.plans.choose(pieces.plans.index+step);return
	if pieces.plans.line:pieces.plans.reset()
	if build_tab>=2:pieces.cycle(step);return
	select_build(posmod(selected_build+step,GameData.BUILD_ORDER.size()))

## Build menu categories: the tower pages, then the building-piece sets.
func build_tabs()->PackedStringArray:
	var names:PackedStringArray=["TOWERS","CAMP"]
	for tab in FortPieces.TABS:
		if tab.name=="TOWN" and roads.ranks.is_empty():continue
		names.append(tab.name)
	return names

func select_tab(tab:int)->void:
	pieces.plans.reset()
	build_tab=posmod(tab,build_tabs().size());local_build_mode=true
	if build_tab<2:selected_build=mini(build_tab*10,GameData.BUILD_ORDER.size()-1)
	else:pieces.select(build_tab-2,pieces.index if pieces.tab==build_tab-2 else 0)

func _update_preview()->void:
	if not local_build_mode or selected_build!=0 or build_tab!=0:construction.suggested=Vector3.INF
	var p:=local_player()
	if not p or not local_build_mode or menu_open or p.health<=0:
		if is_instance_valid(preview):preview.hide()
		pieces.hide()
		return
	if build_tab>=2:
		if is_instance_valid(preview):preview.hide()
		pieces.update_preview()
		return
	pieces.hide()
	var kind:String=GameData.BUILD_ORDER[selected_build]
	if not is_instance_valid(preview) or preview_kind!=kind:
		if is_instance_valid(preview):preview.queue_free()
		preview=FortArt.make_defense(kind,false)
		preview_kind=kind
		add_child(preview)
	preview.show()
	build_position=p.position+p.aim_direction()*4.3
	build_position=Vector3(snappedf(build_position.x,0.5),castle.floor_at(build_position),snappedf(build_position.z,0.5))
	if construction.suggested.is_finite():
		if build_block_reason(kind,construction.suggested,build_rotation).is_empty():build_position=construction.suggested
		else:construction.suggested=Vector3.INF
	build_position=FortPlacement.snap(self,kind,build_position,build_rotation)
	preview.position=build_position
	preview.rotation.y=build_rotation
	var reason:=build_block_reason(kind,build_position,build_rotation)
	preview_valid=reason.is_empty() and can_afford(p,kind) and p.position.distance_to(build_position)<=6.0
	var color:=Color(0.25,0.85,0.65,0.42) if preview_valid else Color(0.95,0.25,0.18,0.45)
	var mat:=Visuals.material(color)
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	_override_material(preview,mat)

func _override_material(node:Node,mat:Material)->void:
	if node is MeshInstance3D:node.material_override=mat
	for child in node.get_children():_override_material(child,mat)

func can_afford(p:FortPlayer,kind:String)->bool:
	var recipe:Dictionary=GameData.RECIPES[kind]
	var factor:=0.75 if p.role_id==2 else 1.0
	for resource in GameData.RESOURCES:
		if int(shared.get(resource,0))<ceili(int(recipe.get(resource,0))*factor):return false
	return true

func build_block_reason(kind:String,pos:Vector3,rotation_y:float,_temporary:=false)->String:
	if not pos.is_finite() or not is_finite(rotation_y):return "Invalid location"
	if kingdom and kingdom.covers(pos,2.):return "Keep the kingdom district clear"
	if vaults and vaults.obstructs(pos,2.):return "Keep the dungeon gate clear"
	if _temporary:
		var shape:=BoxShape3D.new();shape.size=Vector3(1.8,2.5,1.8)
		var query:=PhysicsShapeQueryParameters3D.new();query.shape=shape;query.transform=Transform3D(Basis.IDENTITY,pos+Vector3.UP*1.4);query.collision_mask=1
		if not get_world_3d().direct_space_state.intersect_shape(query,1).is_empty():return "Field turret needs clear space"
		return ""
	if castle and absf(pos.y-castle.floor_at(pos))>.15:return "Build on a completed floor"
	if FortGround.slope(pos.x,pos.z)>.5:return "Too steep to build here"
	var castle_clearance:=FortPlacement.wall_width(kind)*.5 if FortPlacement.is_wall(kind) else 1.2
	if castle and castle.placement_reason(pos,castle_clearance,kind,rotation_y)!="":return castle.placement_reason(pos,castle_clearance,kind,rotation_y)
	if kind=="Gatehouse":
		var gate_reason:=FortGates.placement_reason(self,pos,rotation_y)
		if not gate_reason.is_empty():return gate_reason
	if hearth_level<int(GameData.RECIPES[kind].get("tier",1)):return "Requires Hearth tier %d"%GameData.RECIPES[kind].tier
	if Vector2(pos.x,pos.z).length()>build_radius():return "Build within %dm of the hearth (upgrade to expand)"%build_radius()
	if Vector2(pos.x,pos.z).length()<3.1:return "Keep the hearth clear"
	if pos.distance_to(FortHearthGrowth.STOCKPILE)<3 or pos.distance_to(FortHearthGrowth.workshop(self))<3:return "Keep the stockpile and workshop clear"
	var footprint:=3.2 if kind=="Gatehouse" else (2.7 if kind=="Watchtower" else 2.0)
	if home:
		for item in home.items.values():
			if absf(item.pos.y-pos.y)<3. and Home.Sites.touches(pos,Vector3(footprint*.6,0,footprint*.6),item.pos,Home.Sites.half(item.kind,item.yaw)):
				return "Move the furnishings here first with O"
	for obstacle in scenery_keepouts:
		if FortGround.flat(pos,obstacle.pos)<footprint+obstacle.radius:return "Keep scenery and camp supplies clear"
	if pos.distance_to(Vector3(-4.6,0,4.3))<footprint or pos.distance_to(Vector3(5.3,0,-4.4))<footprint:return "Keep camp supplies clear"
	for resource in resource_nodes.values():
		if resource.amount>0 and resource.node.position.distance_to(pos)<footprint:return "Clear the resource before building here"
	for defense in defenses.values():
		if FortPlacement.is_wall(kind) and FortPlacement.is_wall(defense.kind):
			if FortPlacement.wall_overlap(pos,rotation_y,kind,defense.node.position,defense.node.rotation.y,defense.kind):return "Walls overlap; connect their ends"
			continue
		if defense.node.position.distance_to(pos)<footprint+0.8:return "Too close to another defense"
	for p in players.values():
		if p.position.distance_to(pos)<1.7:return "A dwarf is standing here"
	return ""

func place_build()->void:
	if build_tab>=2:pieces.place_selected();return
	if construction.suggested.is_finite() and local_player().position.distance_to(build_position)>6:
		show_toast("Walk toward the marked site to build.",2)
		return
	if not preview_valid:
		var reason:=build_block_reason(GameData.BUILD_ORDER[selected_build],build_position,build_rotation)
		show_toast(reason if not reason.is_empty() else "Not enough in the shared stockpile. Deposit more at the stockpile (hold E).")
		return
	request_action("build",{"kind":GameData.BUILD_ORDER[selected_build],"pos":build_position,"rotation":build_rotation})

func _build(id:int,data:Dictionary)->void:
	var kind:String=str(data.get("kind",""))
	if not GameData.RECIPES.has(kind):return
	var pos:Vector3=data.get("pos",Vector3.ZERO)
	var yaw:float=float(data.get("rotation",0))
	pos=FortPlacement.snap(self,kind,pos,yaw)
	var p:FortPlayer=players[id]
	if p.position.distance_to(pos)>6:return
	var reason:=build_block_reason(kind,pos,yaw)
	if not reason.is_empty():personal(id,reason);return
	if not can_afford(p,kind):personal(id,"Not enough in the shared stockpile. Deposit more at the stockpile (hold E).");return
	var reserved:Dictionary={}
	for resource in GameData.RESOURCES:
		reserved[resource]=ceili(int(GameData.RECIPES[kind].get(resource,0))*(0.75 if p.role_id==2 else 1.0));shared[resource]=int(shared.get(resource,0))-reserved[resource]
	_spawn_defense(kind,pos,yaw,false)
	construction.begin(next_defense_id-1,id,reserved,"build")
	broadcast("recv_action",[id,"repair"])
	broadcast("recv_fx",[pos+Vector3.UP,Color("#f2c880"),"FOUNDATION / HOLD E TO BUILD","build"])

func _spawn_defense(kind:String,pos:Vector3,yaw:float,temporary:bool)->void:
	var id:=next_defense_id
	next_defense_id+=1
	if kind.begins_with("Castle"):pieces.clear_box(pos+Vector3.UP*2.5,Vector3(2.2,2.6,.9),Basis(Vector3.UP,yaw))
	broadcast("recv_defense",[id,kind,pos,yaw,float(GameData.RECIPES[kind].hp)*(0.6 if temporary else 1),temporary])

func recv_defense(id:int,kind:String,pos:Vector3,yaw:float,hp:float,temporary:bool)->void:
	if defenses.has(id):return
	nav_changed(pos)
	var node:=FortArt.make_defense(kind)
	node.name="Defense_%d"%id
	node.set_meta("defense_id",id)
	node.position=pos;node.rotation.y=yaw
	defense_root.add_child(node)
	var label:=Visuals.label_3d(kind,Color("#e0d4b4"),3.4 if kind=="Watchtower" else 2.1)
	label.name="Status"
	label.visible=false
	node.add_child(label)
	# Anything built on open ground stays on it when rooms or foundations reshape the land.
	if absf(pos.y)<.05 or pos.y<FortGround.height(pos.x,pos.z)+.3:FortGround.ground(node)
	if kind=="CookingPot":sound.loop_on(node,"pot_loop")
	defenses[id]={"node":node,"kind":kind,"hp":hp,"max_hp":hp,"temporary":temporary,"life":40.0,"occupant":-1,"level":1}

func recv_remove_defense(id:int,quiet:=false)->void:
	if not defenses.has(id):return
	nav_changed(defenses[id].node.position)
	for p in players.values():
		if p.mounted_ballista==id:
			p.mounted_ballista=-1
			p.position+=Vector3(1.8,0,0)
			p.target_position=p.position
	var node:Node3D=defenses[id].node
	if not quiet:recv_fx(node.position+Vector3.UP,FortArt.WOOD,"DESTROYED","hit")
	node.queue_free()
	defenses.erase(id)

func _nearest_defense(pos:Vector3,kind:String,max_dist:float)->int:
	var best:=-1
	var distance:=max_dist
	for id in defenses:
		var d:Dictionary=defenses[id]
		var dist:float=pos.distance_to(d.node.position)
		if dist<distance and (kind.is_empty() or kind==d.kind):best=int(id);distance=dist
	return best

func _repair(id:int)->void:
	var p:FortPlayer=players[id]
	if FortCastleFeatures.repair(castle,id):return
	if FortPerimeter.repair_breach(castle,p):return
	if construction.nearest(p)<0 and pieces.repair(p):return
	var work_id:=construction.nearest(p)
	if work_id>=0:construction.work(id,work_id);return
	if shared.wood<=0:personal(id,FortGlyphs.t("Repairs use 1{wood} each. The shared stockpile has none."));return
	var defense_id:=_nearest_defense(p.position,"",3.5)
	var amount:=(48.0 if p.role_id==2 else 24.0)*FortAttune.repair_multiplier(self)
	var target:=p.position
	if defense_id>=0 and defenses[defense_id].hp<defenses[defense_id].max_hp:
		defenses[defense_id].burning=0.0
		defenses[defense_id].hp=minf(defenses[defense_id].max_hp,defenses[defense_id].hp+amount)
		target=defenses[defense_id].node.position
	elif p.position.length()<9.5 and fort_health<fort_max_health:
		fort_health=minf(fort_max_health,fort_health+amount)
		target=Vector3.ZERO
	else:return
	shared.wood-=1
	director.record("repair_wood",1)
	broadcast("recv_action",[id,"repair"])
	broadcast("recv_fx",[target+Vector3.UP,Color("#9fe4c7"),"+%d repair"%amount,"build"])

func _mount(id:int,defense_id:int)->void:
	var p:FortPlayer=players[id]
	if defense_id<0:
		if defenses.has(p.mounted_ballista):defenses[p.mounted_ballista].occupant=-1
		broadcast("recv_mount",[id,-1,p.position+Vector3(1.6,0,0)])
		return
	if not defenses.has(defense_id) or defenses[defense_id].kind!="Ballista":return
	if FortConstruction.foundation(defenses[defense_id]):personal(id,"Finish building the ballista first.");return
	var d:Dictionary=defenses[defense_id]
	if d.occupant!=-1:personal(id,"Another dwarf is using this ballista.");return
	if p.position.distance_to(d.node.position)>3:return
	d.occupant=id
	broadcast("recv_mount",[id,defense_id,d.node.position+Vector3(0,0,1.2).rotated(Vector3.UP,d.node.rotation.y)])

func recv_mount(id:int,defense_id:int,pos:Vector3)->void:
	if not players.has(id):return
	var p:FortPlayer=players[id]
	if defense_id>=0:p.set_travel_mode(0)
	p.mounted_ballista=defense_id
	p.warp+=1;p.reset_motion()
	p.position=pos;p.target_position=pos;p.velocity=Vector3.ZERO

func _fire_ballista(id:int,direction:Vector3)->void:
	var p:FortPlayer=players[id]
	if not defenses.has(p.mounted_ballista) or not direction.is_finite() or direction.length()<0.01 or not _allow(id,"ballista",0.9):return
	var d:Dictionary=defenses[p.mounted_ballista]
	var shot:=FortAim.solution(self,p,direction,true)
	if shot.enemy>=0:_damage_enemy(shot.enemy,130*(1.0+(int(d.get("level",1))-1)*0.4),direction.normalized())
	broadcast("recv_fx",[shot.origin,Color("#f3db99"),"bolt","shot",shot.point])
	FortBattlements.aim(d,direction)


## One eighth of the defenses look for a target each tenth of a second (each still fires on
## its old 0.8 second beat), so the whole fort never thinks on the same frame.
func _tick_defenses(phase:=-1)->void:
	for id in defenses.keys():
		if not defenses.has(id) or (phase>=0 and int(id)%8!=phase):continue
		var d:Dictionary=defenses[id]
		if FortConstruction.foundation(d):continue
		if d.kind=="SentryCannon":FortCastleDefenses.tick_cannon(self,d);continue
		var power:float=1.0+(int(d.get("level",1))-1)*0.4
		power*=FortCastleFeatures.room_multiplier(castle,d.node.position,["Rampart","Sentry"],.2)
		if d.kind in ["Embercoil","GravityWell","Sunlance"]:
			FortAdvancedArsenal.tick_tower(self,d);continue
		if d.kind in ["StormSpire","FrostMortar"]:
			progression.tick_advanced(d)
			continue
		if d.kind=="Mender":
			battlements.heal(d,power)
		elif d.kind=="Watchtower":
			var enemy_id:=_nearest_enemy(d.node.position,GameData.defense_radius(d.kind,int(d.get("level",1))))
			if enemy_id>=0:
				var from:Vector3=d.node.position+Vector3.UP*2.9
				var to:Vector3=enemies[enemy_id].node.position+Vector3.UP
				var direction:Vector3=(to-from).normalized()
				FortBattlements.aim(d,direction)
				broadcast("recv_fx",[from,Color("#f4dc9d"),"bolt","shot",to])
				_damage_enemy(enemy_id,25*power,Vector3.ZERO,"field_turret_damage" if d.temporary else "tower_damage")

func _spawn_enemy(requested_kind:="",requested_angle:=INF,elite:="")->bool:
	var raiders:=0
	for e in enemies.values():
		if int(e.get("camp",-1))<0 and not FortEncounters.is_wild(int(e.get("camp",-1))):raiders+=1
	if raiders>=raid_cap():return false
	var id:=next_enemy_id
	next_enemy_id+=1
	var angle:=randf()*TAU if not is_finite(requested_angle) else requested_angle
	# Raids approach the expanded construction zone instead of spawning inside it.
	var spawn_radius:=maxf(52,build_radius()+15)
	var pos:=Vector3(sin(angle)*spawn_radius,0,cos(angle)*spawn_radius)
	var kind:="Brute" if wave>=2 and id%6==0 else ("Sapper" if wave>=3 and id%5==0 else "Raider")
	if id%4==0:kind="EmberRunner"
	if wave>=2 and id%7==0:kind="Ashwing";pos.y=3.8
	if wave>=3 and id%11==0:kind="Cinderlobber";pos.y=0
	if wave>=4 and id%13==0:kind="Bombwing";pos.y=5.8
	if not requested_kind.is_empty():
		kind=requested_kind;pos.y=5.8 if kind=="Bombwing" else (3.8 if kind=="Ashwing" else 0.0)
	var ground_raid:=hearth_level>=2 and pos.y==0.
	if ground_raid and FortRustscar.on_terrace(pos):
		# The tier-three ring crosses solid rock. Spread these arrivals along
		# the same advertised flank, at the same distance, without changing RNG.
		var center:=FortSiegeIndicators.sector(pos)*PI/2
		for i in 33:
			var alternate:=center+((id*13+i*7)%33-16)*.047
			pos.x=sin(alternate)*spawn_radius;pos.z=cos(alternate)*spawn_radius
			if not FortRustscar.on_terrace(pos):break
			if i==32:return false
	if hearth_level>=2 and expedition.terrain_enabled and FortTerrain.reserved(pos,expedition.seed_value,4):
		# Search inside the signalled arc. Never rotate a blocked spawn into another lane.
		var center:=FortSiegeIndicators.sector(pos)*PI/2
		for i in 33:
			var alternate:=center+(i-16)*.047
			pos.x=sin(alternate)*spawn_radius;pos.z=cos(alternate)*spawn_radius
			if not FortTerrain.reserved(pos,expedition.seed_value,4) and not (ground_raid and FortRustscar.on_terrace(pos)):break
			if i==32:return false
	pos.y+=FortGround.height(pos.x,pos.z)
	var hp:float=(135+wave*10 if kind=="Brute" else (40+wave*5 if kind=="Ashwing" else 55+wave*6))*(1.0+(hearth_level-1)*0.05)
	if kind=="Shieldguard":hp*=2.0
	if kind=="Thornshield":hp*=2.35
	if kind=="Thornseer":hp*=1.45
	if kind=="Hexer":hp*=1.3
	if kind=="Prowler":hp*=.8
	if kind=="Briarhart":hp*=1.85
	if kind=="Gloamwing":hp*=1.30
	raid_spawned+=1
	# A bigger fort draws tougher raiders as well as more of them.
	hp*=1.0+(director.power-1.0)*.4
	# One of a horde is frail; a champion is as tough as it ever was.
	if FortElites.KINDS.has(elite):hp*=float(FortElites.KINDS[elite].hp)
	else:hp*=FortBalance.toughness(wave)
	var mass:=director.mass() if elite=="" and kind!="Colossus" else 1.0
	hp*=mass
	# A clean axe swing defeats one common raider on the introductory night.
	if director.opening and director.active and kind=="Raider" and elite=="":hp=32.0
	broadcast("recv_enemy",[id,kind,pos,float(hp),-1,elite])
	if mass>1.0 and enemies.has(id):enemies[id].mass=mass
	return true

func raid_cap()->int:
	return mini(FortBalance.SURGE_LIMIT,roundi(FortBalance.active_cap(wave,director.crew if director.active else maxi(1,players.size()))*(1.0+(director.power-1.0)*.4)))

func frontier_radius()->float:
	return [73.0,153.0,243.0][hearth_level-1] if hearth_level<=3 else 243.0+(hearth_level-3)*80.0

func build_radius()->float:
	return [36.0,65.0,115.0][hearth_level-1] if hearth_level<=3 else 115.0+(hearth_level-3)*45.0

func set_hearth_level(level:int)->void:
	level=clampi(level,1,GameData.MAX_HEARTH)
	# Levels only increase within a run; late unordered snapshots cannot undo an upgrade.
	if level<=hearth_level:return
	hearth_level=level
	fort_max_health=1000.0+(level-1)*500.0
	if is_instance_valid(frontier):frontier.expand(level)
	if progression:progression.unlock_zones(level)
	if encounters:encounters.unlock(level)
	FortHearthGrowth.apply(self)
	if castle:castle.rebuild()
	# Newly opened land needs solid ground and its scenery seated before anyone walks out.
	FortGround.ensure(self)
	if vaults:vaults.expand()

func _upgrade_hearth(id:int,expected_level:int)->void:
	if expected_level!=hearth_level or hearth_level>=GameData.MAX_HEARTH or is_night:return
	var p:FortPlayer=players[id]
	if p.position.length()>5.0 or not _allow(id,"hearth",1.0):return
	var cost:=expedition.upgrade_cost(hearth_level)
	for kind in cost:
		if shared[kind]<cost[kind]:personal(id,"Deposit more supplies before upgrading the hearth.");return
	for kind in cost:shared[kind]-=cost[kind]
	set_hearth_level(hearth_level+1)
	phase_time+=30
	if roads.trails.live() and roads.trails.current.kind==roads.trails.LIGHT and roads.trails.current.mask:
		roads.trails.current.limit+=30.
		roads.changed()
	fort_health=minf(fort_max_health,fort_health+500)
	# Full state creates newly unlocked resource nodes before applying their quantities.
	broadcast("recv_full",[full_state()])
	broadcast("recv_fx",[Vector3(0,1,0),Color("#98dfd0"),"HEARTH TIER %d"%hearth_level,"ability"])
	broadcast("recv_notice",["%s upgraded the hearth! Frontier expanded. Larger, stronger raids will follow."%p.display_name])

func recv_enemy(id:int,kind:String,pos:Vector3,hp:float,camp:=-1,elite:="")->void:
	if enemies.has(id):return
	var body:=CharacterBody3D.new()
	body.name="Enemy_%d"%id
	body.set_meta("enemy_id",id)
	body.position=pos
	body.collision_layer=4
	body.collision_mask=1
	if kind in ["Ashwing","Bombwing"]:body.collision_mask=0
	else:FortGround.exempt(body)
	body.floor_snap_length=0.3
	var col:=CollisionShape3D.new()
	var capsule:=CapsuleShape3D.new()
	capsule.radius=0.35;capsule.height=1.6
	if kind=="Briarhart":capsule.radius=.45;capsule.height=1.9
	if kind=="Gloamwing":capsule.radius=.4;capsule.height=1.25
	if kind=="Chieftain":capsule.radius=.6;capsule.height=3.2
	if kind=="Vargan":capsule.radius=.73;capsule.height=2.98
	if kind=="Thornshield":capsule.radius=.52;capsule.height=1.94
	if kind=="Briarhound":capsule.radius=.46;capsule.height=1.08
	if kind=="Colossus":capsule.radius=.9;capsule.height=5.4
	if kind=="Kilnmaw":capsule.radius=.95;capsule.height=3.2
	if kind in FortEncounters.CREATURES:capsule.radius=.6;capsule.height=1.6
	if kind in FortEncounters.DRAGONS:capsule.radius=1.1;capsule.height=3.2
	var animal:Dictionary=FortWildlife.SPECIES.get(kind,{})
	if not animal.is_empty():capsule.radius=float(animal.radius);capsule.height=maxf(float(animal.height),float(animal.radius)*2.0)
	col.shape=capsule;col.position.y=0.8
	if not animal.is_empty():col.position.y=capsule.height*.5
	if kind=="Briarhart":col.position.y=.95
	if kind=="Gloamwing":col.position.y=1.2
	if kind=="Chieftain":col.position.y=1.6
	if kind in FortEncounters.Legion.KINDS:col.position.y=capsule.height*.5
	if kind=="Colossus":col.position.y=2.7
	if kind=="Kilnmaw":col.position.y=1.6
	if kind in FortEncounters.DRAGONS:col.position.y=1.6
	body.add_child(col)
	var visual:=FortArt.make_enemy(kind)
	body.add_child(visual)
	enemy_root.add_child(body)
	var bar:=Visuals.label_3d("",Color("#f1ab80"),2.1 if kind!="Brute" else 2.8)
	bar.font_size=21
	if kind=="Chieftain":bar.position.y=3.8
	if kind=="Colossus":bar.position.y=6.1;bar.visibility_range_end=120
	if kind=="Kilnmaw":bar.position.y=3.95;bar.visibility_range_end=90
	if kind in FortEncounters.DRAGONS:bar.position.y=4.1;bar.visibility_range_end=70
	body.add_child(bar)
	enemies[id]={"node":body,"visual":visual,"label":bar,"kind":kind,"hp":hp,"max_hp":hp,"target":pos,"yaw":0.0,"attack":0.0,"stun":0.0,"taunt":-1,"speed":1.8 if kind=="Brute" else 2.7,"moving":false}
	if kind=="EmberRunner":
		enemies[id].speed=3.7
		bar.position.y=1.42
	kiln.bind(enemies[id])
	if kind=="Kilnmaw":enemies[id].merge({"speed":FortKilnmaw.SPEED,"might":2.2,"aim_height":1.7},true)
	if kind=="Sapper":enemies[id].speed=8.1
	if kind=="Prowler":enemies[id].speed=4.7
	if kind=="Briarhart":enemies[id].speed=3.15;enemies[id].aim_height=1.14;bar.position.y=2.98
	if kind=="Gloamwing":enemies[id].speed=2.55;enemies[id].aim_height=1.28;bar.position.y=2.62
	if kind=="Shieldguard":enemies[id].speed=2.1
	enemies[id].merge({"camp":camp,"home":pos,"slow":0.0})
	if FortElites.KINDS.has(elite):enemies[id].elite=elite;FortElites.dress(enemies[id])
	if not animal.is_empty():
		enemies[id].merge({"fauna":true,"speed":float(animal.speed),"aim_height":float(animal.height)*.55,"call_at":clock+randf_range(4.0,20.0)},true)
		bar.position.y=float(animal.height)+.5;bar.font_size=16;bar.modulate=Color("#cfe6b8");bar.visibility_range_end=26
	if clock>2.0:
		if kind in ["Colossus","Kilnmaw"]:sound.play_at("brute_roar",pos,6.0,.6,260.0)
		elif kind in ["Brute","Chieftain","Stonebear"]:sound.play_at("brute_roar",pos,-3.0,1.0,80.0)
		elif kind in FortEncounters.DRAGONS:sound.play_at("dragon_roar",pos,2.0,1.0,140.0)
		elif kind in ["Direwolf","Razorback","Prowler"]:sound.play_at("wolf",pos,-4.0)
	if kind=="Chieftain":enemies[id].speed=2.0
	# Nameplates never change; what the model is doing is tracked so it is only told on a change.
	bar.text=(FortWildlife.title(enemies[id]) if enemies[id].get("fauna",false) else kind) if FortEncounters.is_wild(camp) else FortElites.title(enemies[id])
	if kind in FortEncounters.Legion.KINDS:encounters.legion.dress(enemies[id])
	var rig:=FortPlayer.find_animation(visual)
	if rig:rig.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	enemies[id].merge({"big":kind in ["Colossus","Chieftain","Kilnmaw"] or kind in FortEncounters.DRAGONS,"rigged":rig!=null,"anim":rig,"stride":1 if rig else 0,"pose":-1,"pose_at":0.0})
	crowd.bind(enemy_root,enemies[id])

## Enemies by eight-metre cell, rebuilt at most once a frame when something asks who is near.
var enemy_cells:Dictionary={}
var enemy_cells_frame:=-1
func _index_enemies()->void:
	var frame:=Engine.get_process_frames()
	if enemy_cells_frame==frame and not enemy_cells.is_empty():return
	enemy_cells_frame=frame;enemy_cells={}
	for id in enemies:
		var pos:Vector3=enemies[id].node.position
		var cell:=Vector2i(floori(pos.x*.125),floori(pos.z*.125))
		var list:Variant=enemy_cells.get(cell)
		if list==null:enemy_cells[cell]=[id]
		else:list.append(id)

## Ids of the enemies that may be within radius of a point. Towers and blasts ask this instead
## of walking the whole raid; callers still check the distance, and that the enemy still lives.
func enemies_near(pos:Vector3,radius:float)->Array:
	if enemies.size()<24:return enemies.keys()
	_index_enemies()
	var found:Array=[]
	for x in range(floori((pos.x-radius)*.125),floori((pos.x+radius)*.125)+1):
		for z in range(floori((pos.z-radius)*.125),floori((pos.z+radius)*.125)+1):
			var list:Variant=enemy_cells.get(Vector2i(x,z))
			if list!=null:found.append_array(list)
	return found

func _nearest_enemy(pos:Vector3,radius:float)->int:
	var nearest:=-1
	for id in enemies_near(pos,radius):
		if not enemies.has(id) or enemies[id].get("fauna",false):continue
		var distance:float=pos.distance_to(enemies[id].node.position)
		if distance<radius:nearest=int(id);radius=distance
	return nearest

const SPECIAL_RAIDERS:={"Briarhart":true,"Gloamwing":true,"Cinderlobber":true,"Bombwing":true,"FireArcher":true,"Sapper":true}
func _simulate_enemies(delta:float)->void:
	horde.tick(is_night,delta)
	var open_sky:Dictionary={}
	for id in enemies.keys():
		if not enemies.has(id):continue
		var e:Dictionary=enemies[id]
		var body:CharacterBody3D=e.node
		if e.attack>0.:e.attack=maxf(0,e.attack-delta)
		if e.stun>0.:e.stun=maxf(0,e.stun-delta)
		if e.slow>0.:e.slow=maxf(0,e.slow-delta)
		if e.has("impulse"):
			var impulse:Vector3=e.impulse
			if impulse.length_squared()>.04:
				body.move_and_collide(impulse*delta);e.impulse=impulse.move_toward(Vector3.ZERO,14*delta)
			else:e.erase("impulse")
		if e.kind=="Vargan" and e.has("briar_cast"):e.stun=0.
		if e.kind=="Kilnmaw":e.stun=0.
		if e.stun>0:
			if e.has("legion"):encounters.legion.interrupt(id,e)
			if e.has("vale_cast"):FortRaidcraft.Vale.interrupt(self,int(id),e)
			e.erase("swing_target")
			e.moving=false
			if FortEncounters.is_wild(int(e.get("camp",-1))):e.windup=0
			continue
		# Common raiders have no wildlife, encounter or boss state machine.
		if e.has("fauna"):
			wildlife.simulate(e,delta);continue
		var kind:String=e.kind
		if e.has("legion"):
			encounters.legion.simulate(id,e,delta)
			continue
		if kind=="Kilnmaw" and expedition.maw.simulate(int(id),e,delta):
			if ended:return
			continue
		if kind=="Colossus" or kind=="Hexer":
			if expedition.simulate(e,delta):continue
		if FortEncounters.is_wild(e.camp):
			encounters.simulate(e,delta);continue
		if kind in SPECIAL_RAIDERS and raiders.simulate(int(id),e,delta):continue
		if e.camp>=0:
			_simulate_guard(e,delta);continue
		if kind=="Ashwing":
			_simulate_ashwing(e,delta,open_sky);continue
		horde.simulate(int(id),e,delta)
		if ended:return

func _simulate_ashwing(e:Dictionary,delta:float,open_sky:Dictionary={})->void:
	var body:CharacterBody3D=e.node
	var target:=Vector3(0,FortCastle.BASE,0)
	var ally:FortPlayer=null
	var nearest:=81.0
	var at:=body.position
	for p:FortPlayer in horde.heroes:
		var dx:=p.position.x-at.x;var dz:=p.position.z-at.z
		var d:=dx*dx+dz*dz
		if p.health<=0 or d>=nearest:continue
		if not open_sky.has(p):open_sky[p]=FortHearthGrowth.sky_open(self,p.position)
		if open_sky[p]:nearest=d;ally=p;target=p.position
	var offset:=Vector3(target.x-body.position.x,0,target.z-body.position.z)
	var reach:=1.5 if ally else 2.6
	if offset.length()<6 and e.attack<=1.0 and float(e.get("dive_at",0))==0:
		e.dive_at=clock+.65;broadcast("recv_fx",[target+Vector3.UP*.1,Color("#edbe7b"),"DIVE INCOMING","siege_warning"])
	var diving:bool=offset.length()<4.5 and e.attack<=1.0 and clock>=float(e.get("dive_at",INF))
	var height:float=target.y+0.55 if diving else FortHearthGrowth.flight_height(self,body.position,target)+sin(clock*3.0+body.get_instance_id())*0.15
	body.velocity=offset.normalized()*3.5 if offset.length()>reach else Vector3.ZERO
	if not diving and body.position.y<height-.6:body.velocity=Vector3.ZERO
	body.velocity.y=clampf((height-body.position.y)*4,-5,5)
	body.position+=body.velocity*delta
	if offset.length()>0.1:body.rotation.y=lerp_angle(body.rotation.y,atan2(offset.x,offset.z),delta*8)
	e.moving=true
	if offset.length()<reach+0.15 and absf(body.position.y-target.y)<1.1 and e.attack<=0:
		e.attack=2.8
		e.dive_at=0.0
		if ally:_set_health(ally.peer_id,ally.health-10*FortBalance.bite(wave))
		else:
			damage_fort(12*FortBalance.bite(wave))
			if fort_health<=0:broadcast("recv_end",[false])
		broadcast("recv_fx",[body.position,Color("#e5ae7a"),"DIVE","hit"])

func _simulate_guard(e:Dictionary,delta:float)->void:
	var body:CharacterBody3D=e.node
	var home:Vector3=FortProgression.SITES[e.camp].pos
	var target:FortPlayer=null
	var distance:=18.0
	for p in players.values():
		var d:=body.position.distance_to(p.position)
		if p.health>0 and p.position.distance_to(home)<24 and d<distance and (d<4 or FortSiege.clear(self,body.position,p.position)):distance=d;target=p
	if target and clock>float(e.get("alarm_until",0)):
		for guard in enemies.values():
			if int(guard.get("camp",-1))==int(e.camp):guard.alarm_until=clock+12;guard.investigate=target.position
		broadcast("recv_fx",[body.position+Vector3.UP*2,Color("#efb384"),"CAMP ALARM","siege_warning"])
	var patrol:Vector3=e.home+Vector3(sin(clock*.45+int(e.camp)*2)*2.5,0,cos(clock*.45+int(e.camp)*2)*2.5)
	var goal:Vector3=target.position if target else patrol
	if not target and clock<float(e.get("alarm_until",0)):goal=e.get("investigate",patrol)
	if float(e.get("slam_at",0))>clock:goal=body.position
	var offset:=goal-body.position;offset.y=0
	var reach:=3.4 if e.kind=="Chieftain" else 1.7
	if target and offset.length()<reach:
		e.moving=false
		if e.kind=="Chieftain":
			if e.attack<=0:
				e.attack=4.2;e.slam_at=clock+0.9
				broadcast("recv_fx",[body.position,Color("#ee985b"),"SLAM / MOVE!","ability"])
		elif e.attack<=0:e.attack=1.2;_set_health(target.peer_id,target.health-12)
	else:
		var direction:=offset.normalized() if offset.length()>1 else Vector3.ZERO
		direction=_steer_around_scenery(body,direction,body.get_instance_id(),e)
		body.velocity=direction*e.speed*(0.45 if e.slow>0 else 1.0)+Vector3(0,body.velocity.y-22*delta,0)
		FortGround.walk(body);e.moving=direction.length()>0
		if direction.length()>0:body.rotation.y=lerp_angle(body.rotation.y,atan2(direction.x,direction.z),delta*8)
	if float(e.get("slam_at",0))>0 and clock>=float(e.slam_at):
		e.slam_at=0
		for p in players.values():
			if p.health>0 and p.position.distance_to(body.position)<4.8:_set_health(p.peer_id,p.health-32)
		broadcast("recv_fx",[body.position,Color("#ee985b"),"","hammer",Vector3(4.8,0,0)])

func _steer_around_scenery(body:CharacterBody3D,direction:Vector3,id:int,enemy:Dictionary)->Vector3:
	if int(enemy.get("avoid_revision",-1))!=navigation_revision:
		enemy.avoid_until=0.0;enemy.clear_until=0.0;enemy.avoid_revision=navigation_revision
	if clock<float(enemy.get("avoid_until",0.0)):return enemy.avoid_direction
	if clock<float(enemy.get("clear_until",0.0)):return direction
	var start:=body.position+Vector3.UP*0.75
	var query:=PhysicsRayQueryParameters3D.create(start,start+direction*1.65,1)
	var state:=get_world_3d().direct_space_state
	var hit:=state.intersect_ray(query)
	if (hit.is_empty() or hit.normal.dot(Vector3.UP)>cos(body.floor_max_angle)) and FortNavigation.clear(self,body.position,body.position+direction*1.65,FortNavigation.width(body)):enemy.clear_until=clock+0.15;return direction
	var side:=1.0 if id%2==0 else -1.0
	for turn in [0.85,1.35,-0.85,-1.35,1.8]:
		var candidate:=direction.rotated(Vector3.UP,turn*side)
		query.to=start+candidate*1.8
		if state.intersect_ray(query).is_empty() and FortNavigation.clear(self,body.position,body.position+candidate*1.8,FortNavigation.width(body)):
			enemy.avoid_until=clock+0.5
			enemy.avoid_direction=candidate
			return candidate
	return direction.rotated(Vector3.UP,side*PI*0.5)

## Fort 56: the slow, telegraphed blows. [attack timer when the warning starts, when the blow
## lands, seconds into the clip at which it connects]. The timer already travels to every machine.
const CUE:={"Colossus":[6.3,4.5,.46],"Chieftain":[4.2,3.3,.40],"Stonebear":[4.,2.6,.46],"Razorback":[4.,2.6,.38],
	"Hexer":[4.,2.6,.33],"Emberdrake":[6.,4.6,.42],"Frostwyrm":[6.,4.6,.42]}
## How far to move the clip: draw back, hang there while the ground warns, and land with the hit.
func _stroke(e:Dictionary,step:float)->float:
	var cue:Array=CUE[e.kind]
	var left:=float(e.attack)-float(cue[1])
	var anim:AnimationPlayer=e.anim
	if left<=0. or left>float(cue[0])-float(cue[1])+.05 or anim.current_animation!="Attack":return step
	var strike:=.20
	var held:=float(cue[2])-strike
	var draw:=clampf((float(cue[0])-float(e.attack))/minf(.55,float(cue[0])-float(cue[1])-strike),0.,1.)
	var want:=float(cue[2])-left if left<strike else held*(1.-(1.-draw)*(1.-draw))
	return maxf(.0,want-anim.current_animation_position)

## In the middle of a blow that has been warned of: being struck does not cut it short.
func committed(e:Dictionary)->bool:
	if CUE.has(e.kind) and e.attack>float(CUE[e.kind][1])-.35:return true
	return e.kind=="Kilnmaw" and (FortKilnmaw.busy(e) or str(e.anim.current_animation).begins_with("Attack"))

func _animate_enemies(delta:float)->void:
	var remote:=not multiplayer.is_server()
	var blend:=1.0-exp(-14.0*delta)
	var camera:=get_viewport().get_camera_3d()
	var eye:=camera.global_position if camera else Vector3.ZERO
	var frame:=Engine.get_process_frames()
	var large_raid:=enemies.size()>=48
	if kiln.running:
		kiln.used=0
		kiln.nightfall(FortVista.darkness(),crowd.groups)
		for hero in players.values():
			if hero.is_on_floor() or absf(hero.position.y-FortCastle.BASE)<.075:kiln.contact(hero.position,.95)
	for id in enemies:
		var e:Dictionary=enemies[id]
		var body:Node3D=e.node
		if e.has("clay") and e.stride==1 and eye.distance_squared_to(body.position)<400:
			if body.position.y-FortCastle.BASE>2.5 and e.kind in FortStrike.FLYING:
				kiln.contact(Vector3(body.position.x,FortGround.height(body.position.x,body.position.z),body.position.z),1.05)
			else:kiln.contact(body.position,1.33 if e.kind=="Brute" else .86)
		if remote:
			var pos:=body.position
			var target:Vector3=e.target
			e.moving=pos.distance_squared_to(target)>.0016
			if e.moving:
				var gap:=pos.distance_to(target)
				body.position=target if gap>6.0 else pos.move_toward(target,maxf(float(e.get("pace",0.0))*delta,gap*blend*.3))
			var facing:=body.rotation.y
			if absf(angle_difference(facing,e.yaw))>.0001:body.rotation.y=lerp_angle(facing,e.yaw,blend)
		if e.has("flash_until"):FortFire.restore(e,clock)
		# A headless peer still consumes the complete simulation and interpolates
		# bodies. It has no render surface on which to draw the skeletons.
		if not kiln.running and e.camp==-1 and e.rigged:continue
		var pose:=2 if e.attack>0.85 else (1 if e.moving else 0)
		# A rig with zero stride is already resting outside the camera. It
		# stays in the scene, including its shadows, without a batch upload.
		var stride:int=e.stride
		if stride>0 and e.has("batch_actor"):
			var plain:=large_raid and not e.has("flash_until") and body.position.y>=FortGround.WATER
			if e.kind=="Sapper" and (e.get("warning_armed",false) or float(e.get("fuse_at",0.0))>0.):plain=false
			var actor:Crowd.Actor=e.batch_actor
			var was_shared:=actor.active
			# Stagger the return to the original rig on a camera turn. Use
			# the existing visibility test, never a shorter draw distance.
			if was_shared and camera and (frame+int(id))%16==0 and not camera.is_position_in_frustum(body.position+Vector3.UP):
				plain=false
			if crowd.take(actor,pose,eye.distance_squared_to(body.position),clock,delta,plain):continue
			# The camera may have crossed the entire formation while this
			# actor was shared. Resume at its actual phase and refresh cues now.
			if was_shared:stride=1;e.pose_at=0.
		# Skeletons are moved by hand: every frame up close, less often far off, not at all unseen.
		if stride>0 and (frame+int(id))%stride==0 and clock>=float(e.get("hold",0.)):(e.anim as AnimationPlayer).advance(_stroke(e,delta*stride) if CUE.has(e.kind) else delta*stride)
		if e.kind=="Kilnmaw":
			FortKilnmaw.watch(self,e)
			if FortKilnmaw.busy(e):
				if e.has("clay"):kiln.pose(e,true,eye.distance_squared_to(body.position)<1600)
				continue
		# A rigged model only needs telling when what it is doing changes; a few times a second
		# is enough to notice a finished swing. Hundreds of raiders make every frame count.
		if pose==2 and e.pose!=2 and e.kind in ["Raider","EmberRunner"] and clock>=float(get_meta("foot_plant",0.0)):
			var listener:=local_player()
			if listener and body.position.distance_squared_to(listener.position)<100:
				sound.play_at("step_stone",body.position,-5.0,.7,16.0)
				set_meta("foot_plant",clock+.18)
		if e.rigged and pose==int(e.pose) and clock<float(e.pose_at):continue
		var starting_walk:bool=e.pose!=1 and pose==1
		e.pose=pose
		FortArt.animate_enemy(e.visual,clock+int(id)*0.3,pose==2,pose==1)
		if e.has("clay"):
			kiln.pose(e,pose==2,eye.distance_squared_to(body.position)<784)
			if starting_walk and e.anim.current_animation=="Walk":
				e.anim.seek(fposmod(float(id)*.381966,.91)*e.anim.current_animation_length,true)
		if clock<float(e.pose_at):continue
		e.pose_at=clock+randf_range(.2,.3)
		if e.rigged:
			var away:=eye.distance_squared_to(body.position)
			var big:bool=e.big
			if camera==null:e.stride=4
			elif away>(240.0*240.0 if big else 130.0*130.0) or not camera.is_position_in_frustum(body.position+Vector3.UP):e.stride=0
			else:e.stride=1 if away<30.0*30.0 or big else (2 if away<60.0*60.0 else 4)
		if pose==1 and body.position.y<FortGround.WATER and clock>=float(e.get("wade_at",0.0)):
			e.wade_at=clock+.5
			if FortGround.wet(body.position.x,body.position.z):FortParticles.wade(self,body.position,false,false)
		# Each animal calls now and then, in its own voice.
		if e.get("fauna",false) and clock>=float(e.get("call_at",0.0)):
			e.call_at=clock+randf_range(11.0,30.0)
			sound.play_at(str(FortWildlife.SPECIES[e.kind].call),body.position+Vector3.UP*.5,-5.0,float(FortWildlife.SPECIES[e.kind].pitch),42.0)
	if kiln.running:kiln.shadows.visible_instance_count=kiln.used
	if clock<float(get_meta("defense_look",0.0)):return
	set_meta("defense_look",clock+.2)
	for d in defenses.values():
		FortFire.visual(d)
		var label:Label3D=d.node.get_node("Status")
		label.text="%s · %d%%"%[d.kind,int(d.hp/d.max_hp*100)]
		label.visible=false

func _damage_enemy(id:int,damage:float,knockback:=Vector3.ZERO,source:="player_damage",piercing:=false)->void:
	if castle and source in ["tower_damage","field_turret_damage"]:damage*=castle.tower_multiplier()*FortAttune.tower_multiplier(self)
	if not enemies.has(id):return
	var e:Dictionary=enemies[id]
	if source!="buried" and FortElites.shielded(self,e):damage*=.7
	if e.get("fauna",false):
		if source in ["tower_damage","field_turret_damage"]:return
		if clock<float(e.get("shell_until",0.0)):damage*=.3
	if e.kind=="Shieldguard" and source in ["tower_damage","field_turret_damage"] and not piercing:damage*=.7
	if e.has("legion"):
		if not piercing and source!="buried" and encounters.legion.covered(e):
			damage*=.55
			if clock>=float(e.get("ward_fx",0.)):
				e.ward_fx=clock+1.3
				broadcast("recv_fx",[e.node.position+Vector3.UP,Color("ffdb8e"),"GUARDED","ability"])
		if e.kind=="Thornseer" and knockback.length_squared()>=1.:encounters.legion.interrupt(id,e)
	if e.has("vale_cast") and damage>0:
		if (e.vale_cast=="song" and source=="player_damage") or knockback.length_squared()>=1.0:
			FortRaidcraft.Vale.interrupt(self,id,e)
	if FortKilnmaw.exposed(e):damage*=2.
	director.record(source,minf(e.hp,damage))
	e.hp-=damage
	var resistance:=.12 if e.kind in ["Colossus","Vargan","Kilnmaw"] or e.kind in FortEncounters.DRAGONS else (.4 if e.kind in ["Brute","Chieftain","Shieldguard","Stonebear","Thornshield"] else 1.0)
	e.impulse=(e.get("impulse",Vector3.ZERO)+knockback*5.0*resistance).limit_length(22)
	broadcast("recv_enemy_hit",[id,e.hp,damage])
	if e.get("fauna",false) and source!="buried":
		wildlife.hurt(e)
		if e.hp<=0:wildlife.drop(e)
	if e.hp<=0:
		var boss:bool=e.kind=="Colossus"
		if e.has("legion"):encounters.legion.fallen(id,e)
		if source!="buried":
			FortStats.award_kill(self,e)
			if not e.get("fauna",false):roads.credit("guard",1)
			if e.get("elite","")!="":FortElites.reward(self,e)
		if int(e.get("camp",-1))<0 and not FortEncounters.is_wild(int(e.get("camp",-1))):director.record("killed",1)
		broadcast("recv_enemy_dead",[id,e.impulse])
		if boss:expedition.boss_killed()
		elif e.kind==FortKilnmaw.KIND:expedition.maw.fallen()

func recv_enemy_hit(id:int,hp:float,amount:float)->void:
	if not enemies.has(id):return
	enemies[id].hp=hp
	crowd.release(enemies[id],clock)
	if not reduced_flash:FortFire.hit(enemies[id],clock)
	if enemies[id].get("fauna",false):sound.play_at("animal_hurt_large" if FortWildlife.SPECIES[enemies[id].kind].big else "animal_hurt_small",enemies[id].node.position+Vector3.UP*.5,-4.0,float(FortWildlife.SPECIES[enemies[id].kind].pitch))
	elif randf()<.35:sound.play_at("enemy_hurt",enemies[id].node.position+Vector3.UP,-7.0,.75 if enemies[id].kind in ["Brute","Chieftain","Colossus","Stonebear","Kilnmaw"] else 1.0)
	# On the side of the body the camera can see, not in the middle of it.
	var spot:Vector3=enemies[id].node.position+Vector3.UP*(1.5 if not enemies[id].big else 2.)
	var camera:=get_viewport().get_camera_3d()
	if camera:
		var toward:=camera.global_position-spot;toward.y=0
		spot+=toward.normalized()*minf(toward.length()*.5,1.75 if enemies[id].big else (1.05 if enemies[id].kind=="Brute" else .45))
	recv_fx(spot,Color("#f5d3a0"),str(int(amount)),"hit")
	var visual:Node3D=enemies[id].visual
	var anim:AnimationPlayer=enemies[id].anim
	if anim and anim.has_animation("Hit") and not committed(enemies[id]):anim.play("Hit",0.06)
	var tween:=create_tween()
	var previous:Tween=visual.get_meta("hit_tween") if visual.has_meta("hit_tween") else null
	if previous and previous.is_valid():previous.kill()
	var original:Vector3=visual.get_meta("hit_scale",visual.scale)
	visual.set_meta("hit_scale",original);visual.set_meta("hit_tween",tween)
	tween.tween_property(visual,"scale",original*(Vector3(1.12,.88,1.12) if not enemies[id].big else Vector3(1.035,.965,1.035)),0.07)
	tween.tween_property(visual,"scale",original,0.10)

func recv_enemy_dead(id:int,push:=Vector3.ZERO)->void:
	if not enemies.has(id):return
	if enemies[id].has("legion"):encounters.legion.art.cancel(id)
	var body:Node3D=enemies[id].node
	crowd.release(enemies[id],clock)
	var anim:AnimationPlayer=enemies[id].anim
	if enemies[id].has("vale_marker"):FortRaidcraft.Vale.clear_marker(enemies[id])
	kiln.break_mask(self,enemies[id])
	if enemies[id].kind==FortKilnmaw.KIND:FortKilnmaw._clear(enemies[id]);FortKilnmaw.perish(self,body)
	# The fallen are no longer stepped by hand; let the engine finish the death clip.
	if anim:anim.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE
	if anim and anim.has_animation("Death"):anim.play(FortStrike.death(anim,body.global_basis.z,push,id),0.08)
	var big:bool=enemies[id].kind in ["Brute","Chieftain","Colossus","Stonebear","Emberdrake","Frostwyrm","Kilnmaw"]
	if enemies[id].get("fauna",false):sound.play_at(str(FortWildlife.SPECIES[enemies[id].kind].call),body.position+Vector3.UP*.5,-3.0,float(FortWildlife.SPECIES[enemies[id].kind].pitch)*.8)
	else:sound.play_at("brute_roar" if big else "enemy_die",body.position+Vector3.UP,-5.0,.7 if big else 1.0)
	var gone:Dictionary=enemies[id]
	enemies.erase(id)
	body.set_physics_process(false)
	if body is CollisionObject3D:body.collision_layer=0
	if not anim:body.create_tween().tween_property(body,"rotation:z",1.5,0.30)
	FortStrike.fall(self,gone,push)

func _damage_defense(id:int,amount:float)->void:
	if not defenses.has(id):return
	if FortPlacement.is_wall(defenses[id].kind):amount*=FortAttune.wall_multiplier(self)
	director.record("building_damage",minf(defenses[id].hp,amount))
	defenses[id].hp-=amount
	broadcast("recv_fx",[defenses[id].node.position+Vector3.UP,Color("#d99564"),"","hit"])
	if defenses[id].hp<=0:broadcast("recv_remove_defense",[id])

func damage_fort(amount:float)->void:
	amount*=FortAttune.hearth_multiplier(self)
	director.record("fort_damage",minf(fort_health,amount))
	fort_health=maxf(0,fort_health-amount)

func _set_health(id:int,value:float)->void:
	if not players.has(id):return
	var p:FortPlayer=players[id]
	if value<p.health and (p.invulnerable>0 or p.health<=0):return
	if value<p.health:value=p.health-(p.health-value)*(1.-.01*int(p.boons.get("guard",0)))
	if value<p.health and p.armor:value=p.health-(p.health-value)*0.8
	if value<p.health and FortCooking.has(p,"thick"):value=p.health-(p.health-value)*0.75
	value=clampf(value,0,p.max_health)
	if value<=0 and vaults.inside(id):
		revive_progress[id]=0;p.down_time=2450. if vaults.deep.active() else 440.
	elif value<=0:
		p.down_time=18.0
		director.record("downs",1)
		if is_night and players.size()==1 and director.crew==1 and solo_rescue_wave!=wave:
			solo_rescue_wave=wave;p.down_time=8.0;director.record("fast_rescues",1)
		revive_progress[id]=0
		if p.mounted_ballista>=0:_mount(id,-1)
		broadcast("recv_notice",["%s is down! Hold E beside them to revive."%p.display_name])
		if players.size()==1:personal(id,"Emergency rescue in %d seconds. Your pack is safe."%int(p.down_time))
	broadcast("recv_health",[id,value,p.down_time])

func recv_health(id:int,value:float,down:float)->void:
	if not players.has(id):return
	var p:FortPlayer=players[id]
	if value<p.health and p.is_local_player():
		hud.damage.color.a=.07 if reduced_flash else .28
		p.jolt(clampf((p.health-value)/46.,.16,.62))
		sound.play("hit",-12)
	if value<=0 and p.health>0:sound.voice(p,"down")
	elif value<p.health-4:sound.voice(p,"hurt",.55)
	elif p.health<=0 and value>0:sound.voice(p,"revive")
	p.health=value;p.down_time=down
	if value>0:p.visual_root.rotation.z=0

func _respawn(id:int)->void:
	var p:FortPlayer=players[id]
	# The pack is retained; a rescue costs time, not an unrecoverable resource loss.
	p.invulnerable=4.0
	var landing:=home.destination(p)
	broadcast("recv_teleport",[id,landing if landing.is_finite() else GameData.spawn_position(p.class_id)])
	broadcast("recv_health",[id,p.max_health*0.65,0.0])
	broadcast("recv_notice",["%s was rescued %s."%[p.display_name,"at home" if landing.is_finite() else "at the hearth"]])

func recv_teleport(id:int,pos:Vector3,protect:=true)->void:
	if not players.has(id):return
	var p:FortPlayer=players[id]
	p.warp+=1;p.reset_motion()
	p.position=pos;p.target_position=pos;p.velocity=Vector3.ZERO
	p.dash_time=0;p.jump_buffer=0;p.coyote_time=0
	if protect:p.invulnerable=4

func recv_fx(pos:Vector3,color:Color,message:String,sfx:String,end:=Vector3.INF)->void:
	if sfx=="crown_complete":
		FortCastleArt.Crown.salute(self,pos,false)
		sound.play_at("build_done",pos+Vector3.UP,0.,.92)
		return
	if message.begins_with("HEARTH TIER"):
		var growth:=get_node_or_null("Hearthhold/HearthGrowth")
		if growth:FortCastleArt.Crown.reveal(growth)
		FortCastleArt.Crown.salute(self,Vector3.UP*FortCastle.BASE,true)
	if sfx.begins_with("maw_"):FortKilnmaw.fx(self,pos,end,message,sfx);return
	if sfx.begins_with("vale_"):FortRaidcraft.Vale.fx(self,pos,end,message,sfx);return
	if sfx.begins_with("wild_"):
		if sfx in ["wild_fire","wild_ice"]:sound.play_at("dragon_roar",pos,1.0,1.0,110.0)
		elif sfx=="wild_impact":sound.play_at("slam",pos,-3.0)
		elif message.contains("Direwolf") or message.contains("Razorback"):sound.play_at("wolf",pos,-2.0)
		elif message.contains("Stonebear"):sound.play_at("brute_roar",pos,-2.0,.85)
		FortEncounters.fx(self,pos,end,color,message,sfx);return
	if sfx=="mend":sound.play_at("heal",pos,-9.0);FortBattlements.mend_fx(self,pos,end);return
	if sfx=="boss_slam":sound.play_at("slam",pos,3.0,.8,140.0)
	if sfx=="blast":FortStrike.quake(self,pos,.75,19.)
	elif sfx=="hammer":FortStrike.quake(self,pos,.5,8.)
	if sfx in ["enemy_shell","enemy_arrow","bomb_drop","blast","fuse","boss_slam"]:FortRaidcraft.fx(self,pos,end,sfx);return
	var cue:=sfx
	if message.begins_with("HEARTH TIER"):cue="hearth_up"
	elif message=="CREW TREASURE":cue="chest"
	elif message.begins_with("READY / "):cue="build_done"
	elif message.begins_with("LEVEL "):cue=""
	elif message=="DIVE INCOMING":cue="wings"
	if not cue.is_empty():sound.play_at(cue,pos,2.0 if cue=="hearth_up" else -4.0)
	if cue=="build_done" and local_player() and local_player().position.distance_to(pos)<6:sound.voice(local_player(),"build",.6)
	if sfx=="arc":FortArcFX.lightning(self,pos,end,color);return
	if sfx=="frost_shell":FortArcFX.shell(self,pos,end,color);return
	if message=="bolt":
		var bolt:=FortArt.asset("bolt")
		if sfx=="crossbow":bolt.scale*=0.55
		bolt.position=pos
		add_child(bolt)
		if pos.distance_to(end)>0.01:bolt.look_at(end)
		FortBurst.streak(self,pos,end,color,.03 if sfx=="crossbow" else .05)
		var tween:=create_tween()
		tween.tween_property(bolt,"position",end,0.16)
		tween.tween_callback(bolt.queue_free)
		return
	# A big raid lands hundreds of blows a second. Past the first few each frame, and far from
	# the camera, the sparks and floating numbers are dropped; words are always shown.
	var frame:=Engine.get_process_frames()
	if frame!=fx_frame:fx_frame=frame;fx_count=0;fx_numbers=0
	fx_count+=1
	var camera:=get_viewport().get_camera_3d()
	var distant:bool=camera!=null and camera.global_position.distance_squared_to(pos)>70.0*70.0
	var number:=message.is_valid_int()
	if number:
		fx_numbers+=1
		if distant or fx_numbers>5:message=""
	if not message.is_empty():
		var text:=Visuals.label_3d(message,color,0)
		text.position=pos
		text.font_size=28 if message.length()<6 else 24
		add_child(text)
		var tween:=create_tween().set_parallel()
		tween.tween_property(text,"position:y",pos.y+1.0,0.95)
		tween.tween_property(text,"modulate:a",0.0,0.95)
		tween.chain().tween_callback(text.queue_free)
	if sfx=="ability" or message=="FIELD TURRET":FortBurst.cast(self,pos,color,message);return
	if distant or fx_count>10:return
	match sfx:
		"hit":FortBurst.hit(self,pos,color,clampf(.6+float(message.to_int())/90.,.75,1.7) if number else 1.)
		"hammer":
			# A blow that says how wide it was is a boss's; the rest are a dwarf's hammer.
			if end.is_finite():FortBurst.slam(self,pos,end.x,color,1.15)
			else:FortBurst.thump(self,pos,color)
		"build","deposit","build_done","chest","heal","level_up":FortBurst.glint(self,pos,color)
		"construction":FortBurst.dust(self,pos,1.1,.4,.6)
		"siege_warning":FortBurst.wave(self,pos,1.6,color,.7,.7)
		_:FortBurst.hit(self,pos,color,.9)

func _ring(pos:Vector3,color:Color,radius:float,duration:float)->void:
	if FortBurst.distant(self,pos):return
	FortBurst.wave(self,pos+Vector3.UP*.04,radius,color,duration+.12,clampf(radius*.22,.22,1.))

func personal(id:int,message:String)->void:
	if id==multiplayer.get_unique_id():show_toast(message)
	elif get_parent().has_method("send_personal_event"):get_parent().send_personal_event(id,"notice",{"text":message})

func recv_notice(message:String)->void:
	show_toast(message,4)

func show_toast(message:String,duration:=3.0)->void:
	toast_text=message;toast_time=duration

func toggle_pause()->void:
	if kingdom and kingdom.ui.panel.visible:kingdom.ui.close();return
	if vaults.ui.panel.visible:vaults.ui.close();return
	if hud.house.open:hud.house.close_panel();return
	if hud.outfitter.visible:hud.outfitter.close_panel();return
	if hud.stable.visible:hud.stable.close_panel();return
	if hud.journal.open:hud.journal.close_panel();return
	if hud.sheet.visible:hud.sheet.close_panel();return
	if hud.merchant.visible:hud.merchant.close_panel();return
	if hud.cook.visible:hud.cook.close_panel();return
	if hud.controls.visible:hud.controls.close_panel();return
	if hud.graphics.visible:hud.graphics.close_panel();return
	if get_parent().save_menu.panel.visible:get_parent().save_menu.close_panel();return
	if castle.menu.panel.visible:castle.menu.close_panel();return
	if hud.upgrade_menu.visible: hud.upgrade_menu.close_panel();return
	if hud.hearth_menu.visible:
		hud.hearth_menu.close_panel()
		return
	if forge_open:
		forge_open=false;menu_open=false;hud.forge.hide()
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
		return
	menu_open=not menu_open
	hud.menu.visible=menu_open
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if menu_open else Input.MOUSE_MODE_CAPTURED

func open_forge()->void:
	if ended or menu_open:return
	forge_open=true;menu_open=true
	hud.forge.show();hud.menu.hide()
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE

func save_expedition(slot:String)->bool:
	var error:=FortSave.write_slot(slot,self)
	save_status="Saved / "+FortSave.LABELS[FortSave.SLOTS.find(slot)]+" / "+Time.get_time_string_from_system() if error=="" else "Save failed: "+error
	if slot!="autosave" or not error.is_empty():show_toast(save_status,5)
	return error==""

func opening_hint()->String:
	var count:=0
	for d in defenses.values():
		if d.get("temporary",false):continue
		if FortConstruction.foundation(d):
			var player:=local_player()
			if player and player.position.distance_to(d.node.position)>4.65:return "Move closer to the %s and hold E to build"%d.kind
			return "Hold E beside the %s to finish building"%d.kind
		if d.kind=="Watchtower":count+=1
	var heading:=director.heading()
	if local_build_mode and selected_build==0 and build_tab==0:
		if construction.suggested.is_finite() and local_player():
			var gap:=local_player().position.distance_to(construction.suggested)
			return ("Move %dm closer"%ceili(gap-5.7) if gap>6 else "Click to place") + "   ·   Tower reach 17m   ·   V free aim"
		return "V   Show a clear flank   ·   Click to place   ·   B to close"
	if local_build_mode and pieces.plans.active:return "Master plans   ·   Every part stays editable"
	if local_build_mode and build_tab>=2:return "Z   Master plans     ·     L   Line     ·     Y   Copy"
	if local_build_mode:return "Prepare "+heading+"  ·  Leave a path to the hearth"
	var builder:=local_player()
	if count==2 and builder and builder.role_id==3:
		if can_afford(builder,"Watchtower"):return "Guard "+heading+"  ·  B then V for a third tower  ·  Enter to start"
		return "Scout  ·  Gather for a third tower on "+heading+"  ·  Enter when ready"
	if count>=2:return "Guard "+heading+"  ·  Save wood for repairs  ·  Enter to start"
	if count==1:return "Guard "+heading+"  ·  Add a second tower or press Enter"
	if local_player() and not can_afford(local_player(),"Watchtower"):return "Gather wood and stone  ·  Hold E to bank them at the stockpile"
	return "Prepare "+heading+"  ·  Press B to build a watchtower"

func objective_text()->String:
	var p:=local_player()
	if p and not local_build_mode and (is_night or phase_time>45.):
		var campaign:=encounters.legion.objective(p)
		if not campaign.is_empty():return campaign
	for e in enemies.values():
		if e.kind=="Colossus":return "COLOSSUS / %d%% HEALTH\nDodge the slam. It does not retreat at dawn."%ceili(e.hp/e.max_hp*100)
		if e.kind=="Kilnmaw":return "KILNMAW WALKS TONIGHT\nSidestep the charge, then strike the open furnace."
	if is_night:return director.status()+"    ·    %d raiders"%director.count()
	if p and p.position.length()>24:
		var seconds:=ceili(p.position.length()/GameData.class_data(p.class_id).speed)
		if phase_time<seconds+18:return "Dusk is close  ·  Head home now  ·  About %ds on foot"%seconds
	if p and not local_build_mode and p.position.length()>=243. and hearth_level>=4:
		var region:=expedition.biome(clampi(4+floori((p.position.length()-243.)/80.),4,hearth_level))
		return expedition.realms.direction(p.position,region)
	if wave==0:return opening_hint()
	if expedition.event_name=="Warband Scouts" and not expedition.event_claimed:return expedition.event_description()
	if expedition.bell==FortExpedition.Bell.BROKEN:
		return "%s  ·  Find the bell casting at the Lost Caravan to the north"%director.heading()
	if expedition.bell==FortExpedition.Bell.CASTING:
		return "%s  ·  Bring the casting to the bell above the castle sign"%director.heading()
	if not expedition.event_name.is_empty():return expedition.event_name.to_upper()+" / "+expedition.event_description()
	if workshop_level<2:return "Deposit crystal for horses  %d / 8  ·  Enter when ready for night"%lifetime_crystal
	if workshop_level<3:return "Deposit crystal for jetpacks  %d / 20  ·  Enter when ready"%lifetime_crystal
	return "Workshop complete. Build, repair, and prepare for night. Enter when ready."

func context_prompt(p:FortPlayer)->String:
	var charter:=kingdom.prompt(p)
	if charter!="":return charter
	var door:=vaults.near(p)
	if door==3:return "E   The Underkingdom    /    "+("Return by day" if is_night else "Call the lift")
	if door>=0:return "E   "+FortVaults.B.ROOMS[door]+"    /    "+("Return by day" if is_night else "Rally the crew")
	if home and not home.items.is_empty():
		var fid:=home.nearby(p)
		if fid!=0 and home.in_reach(p,fid):return "E   "+Home.Sites.BOOK[home.items[fid].kind][0]+"    ·    O   Hearth & Home"
	var errand:=roads.prompt(p.position)
	if not errand.is_empty():return errand
	if not is_night and expedition.bell==FortExpedition.Bell.CASTING and p.position.distance_to(expedition.bell_anchor())<3.8:
		return "H   Restore bell for early warnings    ·    J   Trade for 24 wood"
	var work_id:=construction.nearest(p)
	if work_id>=0:return "HOLD E   %s %d%%   /   Crew can help   /   G project"%[defenses[work_id].kind,int(FortConstruction.fraction(defenses[work_id])*100)]

	for record in castle.perimeter.get("segments",{}).values():
		if not defenses.has(int(record.id)) and p.position.distance_to(record.pos)<4:return FortGlyphs.t("HOLD R   Rebuild wall breach   6{stone}  2{wood}")
	var sky_prompt:=expedition.tales.prompt(p.position)
	if not sky_prompt.is_empty():return sky_prompt
	var wonder:=expedition.realms.nearby(p.position)
	if not wonder.is_empty() and not expedition.realms.marks.has(wonder.rare):return "E   Bind %s   ·   +5 shared %s and a relic design"%[expedition.realms.NAMES[wonder.rare],GameData.resource_name(wonder.rare)]
	var station:=FortPieces.Guilds.nearest(self,p.position)
	if station!=-1:return FortPieces.Guilds.prompt(self,station)
	if FortMerchant.nearest(self,p.position)!="":return "E / Trade for shared gold"
	if FortCooking.nearest(self,p.position)>=0:return "E   Cooking pot   /   cook game and eat for health and a boost"
	if expedition.event_name=="Supply Caravan" and not expedition.event_claimed and p.position.distance_to(FortExpedition.CACHE_POS)<3:return "E / Claim caravan supplies for the crew"
	if p.mounted_ballista>=0:return "HOLD CLICK fire ballista   /   E dismount"
	for ally in players.values():
		if ally.health<=0 and p.position.distance_to(ally.position)<2.7:return "HOLD E   Revive "+ally.display_name
	var briar:=encounters.legion.prompt(p)
	if not briar.is_empty():return briar
	if p.position.distance_to(FortHearthGrowth.STOCKPILE)<3.2 and p.total_carried()>0:return "E   Deposit pack into SHARED stockpile"
	if p.position.distance_to(FortHearthGrowth.workshop(self))<3.2:return "E   Workshop and weapons     /     I   Forge equipment"
	if castle.prompt(p)!="":return castle.prompt(p)
	var gate_id:=gates.nearest(p.position)
	if gate_id>=0:
		var gate:Dictionary=defenses[gate_id]
		return "E   %s gate   /   G settings & upgrade   /   Hold R repair\n%s"%["Close" if float(gate.get("gate_target",1))>0 else "Open",FortGates.title(gate)]
	var chest:=progression.nearest(p.position)
	var wild_chest:=encounters.nearest(p.position)
	if wild_chest>=0:return "TREASURE CLAIMED BY CREW" if encounters.sites[wild_chest].phase=="claimed" else "E / Wilderness treasure — defeat guardians first (no key cost)"
	if chest in roads.VILLAGES and roads.level(chest)>0:return "Village rescued    ·    E at the noticeboard   /   N  Journal"
	if chest>=0:return "E   Chest / 2 shared crystal   ·   Defeat guards first" if not progression.sites[chest].opened else "CHEST CLAIMED BY CREW"
	if _nearest_defense(p.position,"Ballista",3.0)>=0:return "E   Mount ballista   /   G upgrade   /   R repair"
	var nearby:=_nearest_defense(p.position,"",4)
	if nearby>=0:
		if defenses[nearby].hp<defenses[nearby].max_hp:return "G   Upgrade defense   /   Hold R to repair"
		return "G   Upgrade defense"
	if p.position.length()<5 and not is_night and fort_health>=fort_max_health:return "U   Hearth upgrades / expand frontier"
	var id:=nearest_resource(p.position)
	if id>=0:
		var r:Dictionary=resource_nodes[id]
		var requirement:=FortForestry.requirement(r,p)
		return requirement if not requirement.is_empty() else "HOLD E   %s / %s   ·   %d remaining"%[FortForestry.title(r),r.kind,r.amount]
	if _nearest_defense(p.position,"Ballista",3.0)>=0:return "E   Mount ballista   /   Hold R repair"
	if p.position.length()<9.5 and fort_health<fort_max_health:return FortGlyphs.t("HOLD R   Repair hearth   1{wood}")
	var post:=encounters.legion.keep()
	if not post.is_empty() and post.phase=="active" and p.position.distance_to(post.node.position)<20.:
		if encounters.legion.stormed:return "Ring   ·   Close in       /       Disc   ·   Fall back       /       Cross   ·   Sidestep"
		return "Break the Thornshield to scatter the patrol"
	if wave==0 and not is_night and not local_build_mode:return "Hold E to gather  ·  K castle plans  ·  Enter when ready"
	return ""

func direction_to_home(p:FortPlayer)->String:
	if p.position.length()<10:return "Inside Hearthhold"
	var target:=Vector3(-p.position.x,0,-p.position.z).normalized()
	var forward:=p.aim_direction()
	var angle:=forward.signed_angle_to(target,Vector3.UP)
	if absf(angle)<0.45:return "Ahead"
	if absf(angle)>2.65:return "Behind you"
	return "Turn left" if angle>0 else "Turn right"

func build_description()->String:
	var kind:String=GameData.BUILD_ORDER[selected_build]
	var recipe:Dictionary=GameData.RECIPES[kind]
	var p:=local_player()
	var factor:=0.75 if p and p.role_id==2 else 1.0
	var cost:Dictionary={}
	for resource in GameData.RESOURCES:cost[resource]=ceili(int(recipe.get(resource,0))*factor)
	return "%s · %s\nBuild reach: %dm  ·  1–9 / 0 choose  ·  Q rotate\nCLICK place   B close   |   %s"%[kind,GameData.supplies_text(cost,true),int(build_radius()),"Valid placement" if preview_valid else "Blocked or missing resources"]

func recv_end(victory:bool,report:Dictionary={})->void:
	if ended:return
	if multiplayer.is_server():
		director.finish()
		report=director.summary
	ended=true
	toast_time=0
	if forge_open:toggle_pause()
	local_build_mode=false
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	var shade:=ColorRect.new()
	shade.color=Color(.01,.025,.04,.64)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.add_child(shade)
	var panel:=hud.panel(Vector2(290,144),Vector2(700,432))
	panel.theme=FortInterface.theme()
	panel.mouse_filter=Control.MOUSE_FILTER_STOP
	FortInterface.panel(panel,30)
	var stack:=VBoxContainer.new()
	stack.alignment=BoxContainer.ALIGNMENT_CENTER
	stack.add_theme_constant_override("separation",15)
	panel.add_child(stack)
	var badge:=Control.new()
	badge.custom_minimum_size.y=39
	badge.draw.connect(FortInterface.seal.bind(badge,victory))
	stack.add_child(badge)
	var title:=Label.new()
	title.text="THE HEARTH ENDURES" if victory else "NIGHT %d   /   THE HEARTH FELL"%wave
	title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	FortInterface.heading(title,27)
	title.modulate=Color.WHITE
	stack.add_child(title)
	var details:=Label.new()
	var side:=int(report.get("side",-1))
	var line:String="First breach   ·   "+FortBalance.FRONT_NAMES[side] if side in range(4) else "No ground breach recorded"
	var tip:="Guard the lit approach with two completed towers."
	if report.get("runners",0)>0:tip="Intercept the ember trails before they reach the fire."
	elif report.get("walls",0)>0:tip="Leave a defended gap to draw attackers away from the walls."
	elif report.get("wood",0)==0:tip="Keep wood in reserve. Hold R beside the fire to repair."
	details.text="The crew brought everyone home." if victory else "%s    /    %d rushers reached the fire\n%d defeated    ·    %d structure damage    ·    %d wood spent on repairs\n\n%s"%[line,report.get("runners",0),report.get("kills",0),report.get("walls",0),report.get("wood",0),tip]
	details.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	details.add_theme_font_size_override("font_size",16)
	details.add_theme_constant_override("line_spacing",6)
	stack.add_child(details)
	if not victory and multiplayer.is_server() and get_parent().has_method("retry_expedition"):
		var retry:=Button.new()
		retry.text="Restart day one  ·  Same map and crew  ·  Manual saves only"
		retry.custom_minimum_size.y=48
		FortInterface.action(retry,true)
		retry.pressed.connect(get_parent().retry_expedition,CONNECT_DEFERRED)
		stack.add_child(retry)
	elif not victory:details.text+="\nThe host can restart with the same crew."
	var button:=Button.new()
	button.text="Return to title"
	button.custom_minimum_size.y=44
	button.pressed.connect(func():return_to_menu.emit("Ready for another expedition."))
	stack.add_child(button)
