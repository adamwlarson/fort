class_name FortPlayer
extends CharacterBody3D

var peer_id := 1
var furnish_click:=false
var display_name := "Dwarf"
var class_id := 0
var role_id:int:
	get:return GameData.role(class_id)
var health := 100.0
var max_health := 100.0
var carrying := {"wood":0, "stone":0, "crystal":0}
var carry_limit := 18
var travel_mode := 0
var mount:=FortMounts.new()
var boons:Dictionary={}
var vault_dir:=Vector3.ZERO
var vault_dash:=0.
var blink_time:=0.
var blink_delay:=0.
var ice_delay:=0.
var body_shape:CollisionShape3D
var horse_shape:CollisionShape3D
var horse_heading:=0.
var step_camera_offset:=0.
var camera_lift:=0.
## How far the lens stays above open ground: over the grass, under a standing dwarf's eyes.
const CAMERA_CLEARANCE:=1.1
var step_contact:=KinematicCollision3D.new()
var ability_cooldown := 0.0
var attack_cooldown := 0.0
var attack_buffer:=0.0
## Fort 57: what the arms are doing. `move` is the running melee move, `charge` 0 to 1 while a heavy
## is held (-1 otherwise), `dodge_time` what is left of a roll.
var move:=""
var charge:=-1.
var dodge_time:=0.
## One press kept from the middle of a swing: "light", "heavy" or "dodge".
var queued:=""
var queued_until:=0.
var dodge_delay:=0.
var roll_dir:=Vector3.ZERO
var roll_left:=0.
var glide_dir:=Vector3.ZERO
var glide_left:=0.
var glide_time:=0.
var glide_length:=0.
var quarry:={}
## Seconds until the blow of the running clip; below zero it has landed.
var contact_left:=0.
var follow_speed:=1.
## Where a stand-in clip stops while a heavy is held.
var poised_at:=-1.
var whole_body:=false
var tumble:=false
## Moves this machine showed before the host answered: [name, until].
var foretold:Array=[]
## Host: the chain, the charge and what a dodge is good for, on its own clock.
var chain_move:=""
var charge_from:=-1.
var dodge_ready:=-1.
var dodge_until:=-1.
var dodge_paid:=true
var leap_until:=-1.
## A perfect dodge makes the next heavy a charged one until then.
var counter_until:=-1.
var rally_time := 0.0
var down_time := 0.0
var invulnerable := 0.0
var mounted_ballista := -1
var look_yaw := 0.0
var look_pitch := -0.235
var visual_root: Node3D
var camera_pivot: Node3D
var camera: Camera3D
var stuck_time:=0.0
## Fort 33: timed boosts from meals, seconds remaining by name. The host owns them.
var buffs:Dictionary={}
var buff_light:OmniLight3D
var step_distance:=0.0
var last_step_position:=Vector3.INF
var was_airborne:=false
var fall_speed:=0.0
var fall_retry:=0.0
var animation_player: AnimationPlayer
var nameplate: Label3D
var gear_root: Node3D
var action_time := 0.0
var interact_timer := 0.0
var repair_timer := 0.0
var send_timer := 0.0
var coyote_time := 0.0
var jump_buffer := 0.0
var fuel := 4.0
var target_position := Vector3.ZERO
var target_yaw := 0.0
var motion:=FortMotion.new()
var warp:=0
var presentation:Node3D
var remote_moving := false
var dash_time := 0.0
var world: Node3D
var mount_visual: Node3D
var mount_rig:Skeleton3D
var saddle_bone:=-1
var dwarf_visual:Node3D
var last_heading:=PI
var turn_weight:=0.
var landing:=0.
var airborne_hold:=0.
var hoof_dust:CPUParticles3D
var hoof_phase:=-1.
var hoof_gait:=""
const HOOF_CONTACTS:={"Walk":[.0,.25,.5,.75],"Trot":[.0,.5],"Gallop":[.0,.116,.426,.542]}
var sprinting:=false
var marching_backward:=false
const STRIDE:={"Walk":2.56,"Run":3.16,"March":2.18}
const SEAT_OFFSETS:=[.373,.337,.35,.357]
var weapon := "Axe"
var owned_weapons:PackedStringArray=["Axe"]
var equipment:Dictionary={}
var weapon_visual:Node3D
var action_kind:=""
var showing_tool:=false
var loadout_revision:=0
var backpack_level:=0
var relics:PackedStringArray=[]
var armor:=false
var progression_revision:=0
var backpack_visual:Node3D
var armor_visual:Node3D
var weapon_asset_key:=""
var work_hammer:Node3D
var weapon_levels:Dictionary={}
var weapon_revision:=0
var xp:=0
var level:=1
var stat_points:=0
var stats:Dictionary={}
var stats_revision:=0
var rune:=""
var legacy_claims:=0
## Fort 54: where this dwarf is in a chain of blows, and how a landed one feels (local).
var chain_until:=-1.
var chain_weapon:=""
var hold:=0.
var trauma:=0.
var shoulder:=0.
var stance:FortStance
var trail:FortTrail

func weapon_power(kind:String)->float:
	return (1.0+(int(weapon_levels.get(kind,1))-1)*.25)*FortStats.damage_multiplier(self)*(1.1 if world and world.vaults and world.vaults.relic(self)==0 else 1.)*(1.25 if FortCooking.has(self,"fiery") else 1.0)

func apply_weapon_levels(levels:Dictionary,revision:int)->void:
	if revision<weapon_revision:return
	weapon_revision=revision;weapon_levels=levels.duplicate()
	weapon_trim()

func weapon_trim()->void:
	var node:Node3D=weapon_visual if is_instance_valid(weapon_visual) else equipment.get("socket")
	if not node:return
	var level:int=weapon_levels.get(weapon,1)
	if int(node.get_meta("forge_level",0))==level:return
	node.set_meta("forge_level",level)
	var old:=node.get_node_or_null("ForgeTrim")
	if old:node.remove_child(old);old.queue_free()
	if level<=1:return
	var trim:=Node3D.new();trim.name="ForgeTrim";node.add_child(trim)
	for i in level:
		var band:=Visuals.box(Vector3(.13,.04,.04),Color("#bfa0ef") if level==3 else Color("#e7bb65"),Vector3(0,.1+i*.07,.07));trim.add_child(band)

func aiming()->bool:
	return is_local_player() and not world.menu_open and health>0 and (mounted_ballista>=0 or (GameData.ranged(weapon) and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)))

func setup(id: int, info: Dictionary) -> void:
	peer_id = id
	display_name = str(info.get("name", "Dwarf"))
	class_id = clampi(int(info.get("class", 0)),0,GameData.MAX_PLAYERS-1)
	max_health = GameData.class_data(class_id).hp
	health = max_health
	carry_limit = 26 if role_id == 3 else 18

func _ready() -> void:
	world = get_parent().get_parent()
	collision_layer = 2
	collision_mask = 1
	floor_snap_length = 0.35
	floor_max_angle = deg_to_rad(48)
	body_shape=CollisionShape3D.new()
	body_shape.shape=FortRecovery.capsule(.32,1.5)
	body_shape.position.y=.77
	add_child(body_shape)
	horse_shape=CollisionShape3D.new()
	horse_shape.shape=FortRecovery.capsule(FortRecovery.COB_RADIUS,FortRecovery.COB_LENGTH)
	horse_shape.disabled=true
	add_child(horse_shape)
	presentation=Node3D.new()
	add_child(presentation)
	visual_root = Node3D.new()
	presentation.add_child(visual_root)
	var dwarf:Node3D=FortArt.dwarf(class_id)
	dwarf_visual=dwarf
	# The authored rig faces +Z, matching visual_root's movement heading.
	dwarf.rotation.y = 0
	visual_root.add_child(dwarf)
	equipment=FortEquipment.prepare(dwarf)
	FortArt.tint_dwarf(dwarf, class_id)
	animation_player = find_animation(dwarf)
	if animation_player:
		FortEquipment.pose_clips(animation_player)
		animation_player.play("Idle")
		stance=FortStance.attach(equipment.skeleton)
	gear_root = Node3D.new()
	visual_root.add_child(gear_root)
	nameplate = Visuals.label_3d(display_name, GameData.class_data(class_id).color.lightened(0.3), 1.95)
	nameplate.font_size = 24
	nameplate.visible = not is_local_player()
	presentation.add_child(nameplate)
	camera_pivot = Node3D.new()
	camera_pivot.position.y = 1.3
	add_child(camera_pivot)
	var arm := SpringArm3D.new()
	arm.spring_length = 5.78
	arm.margin = 0.25
	arm.collision_mask = 1
	camera_pivot.add_child(arm)
	camera = Camera3D.new()
	camera.fov = 62
	camera.near = 0.08
	arm.add_child(camera)
	camera.current = is_local_player()
	if is_local_player(): Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	position = GameData.spawn_position(class_id)
	target_position = position
	visual_root.rotation.y = PI
	target_yaw = PI

static func find_animation(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer: return node
	for child in node.get_children():
		var found := find_animation(child)
		if found: return found
	return null

func is_local_player() -> bool:
	return peer_id == multiplayer.get_unique_id()

func aim_direction() -> Vector3:
	return Vector3(-sin(look_yaw), 0, -cos(look_yaw))

func shot_direction()->Vector3:
	return FortAim.camera_direction(world,self)

func _unhandled_input(event: InputEvent) -> void:
	if not is_local_player() or world.ended: return
	if world.kingdom.controls(event):get_viewport().set_input_as_handled();return
	if world.vaults.controls(self,event):get_viewport().set_input_as_handled();return
	if event is InputEventKey and event.pressed and not event.echo:
		if world.hud.outfitter.visible and event.physical_keycode in [KEY_I,KEY_TAB,KEY_ESCAPE,KEY_O]:
			if event.physical_keycode==KEY_O:world.hud.outfitter.build()
			else:world.hud.outfitter.close_panel()
			get_viewport().set_input_as_handled();return
		if event.physical_keycode==KEY_I and (world.forge_open or world.hud.sheet.visible):
			var at_workshop:bool=world.forge_open
			world.toggle_pause();world.hud.outfitter.open_panel(0 if at_workshop else -1)
			get_viewport().set_input_as_handled();return
		if event.physical_keycode==KEY_I and not world.menu_open and world.hud.house.tool.kind=="":
			world.hud.outfitter.open_panel()
			get_viewport().set_input_as_handled();return
	if world.hud.house.handle(event):
		get_viewport().set_input_as_handled();return
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_P:
		world.hud.stable.toggle()
		get_viewport().set_input_as_handled();return
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_N:
		world.hud.journal.toggle()
		get_viewport().set_input_as_handled();return
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_TAB:
		# In build mode Tab walks the build categories; otherwise it opens the character sheet.
		if world.local_build_mode and not world.menu_open:world.select_tab(world.build_tab+(-1 if event.shift_pressed else 1))
		else:world.hud.sheet.toggle()
		get_viewport().set_input_as_handled();return
	if event.is_action_pressed("cancel"):
		if world.local_build_mode: world.toggle_build_mode()
		else: world.toggle_pause()
		get_viewport().set_input_as_handled()
		return
	if world.menu_open: return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		look_yaw -= event.relative.x * world.mouse_sensitivity
		look_pitch = clampf(look_pitch - event.relative.y * world.mouse_sensitivity, -1.05, 0.75)
	if health <= 0: return
	if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		var step:=-1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1
		if world.local_build_mode:world.cycle_build(step)
		elif mounted_ballista<0:world.cycle_weapon(self,step)
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_MIDDLE and not world.local_build_mode:
		world.request_action("ping")
	if event is InputEventKey and event.pressed and not event.echo and not world.local_build_mode and event.physical_keycode in [KEY_H,KEY_J]:
		world.request_action("bell",{"restore":event.physical_keycode==KEY_H})
	if event.is_action_pressed("jump"): jump_buffer = 0.15
	if event.is_action_pressed("ability"): world.player_ability(self)
	if event.is_action_pressed("travel"): world.cycle_travel(self)
	if event.is_action_pressed("cycle_weapon"):world.cycle_weapon(self)
	if event.is_action_pressed("build_mode"): world.toggle_build_mode()
	if event.is_action_pressed("rotate_build"):
		if not world.local_build_mode:pass
		elif world.pieces.plans.active:world.pieces.plans.rotation=(world.pieces.plans.rotation+1)&3
		else:world.build_rotation += PI / 4;world.pieces.turn+=1
	if world.local_build_mode:
		if event is InputEventKey and event.pressed and not event.echo:
			if event.physical_keycode==KEY_Z:
				if event.ctrl_pressed:world.request_action("piece_undo")
				else:world.pieces.plans.toggle()
				return
			if event.physical_keycode==KEY_V and world.pieces.plans.active:world.pieces.plans.suggest();return
			if event.physical_keycode==KEY_L and world.build_tab>=2:world.pieces.plans.begin_line();return
			if event.physical_keycode==KEY_Y:world.pieces.plans.sample();return
			if event.physical_keycode==KEY_X:world.pieces.remove_aimed()
			if event.physical_keycode==KEY_UP:world.pieces.lift=mini(world.pieces.lift+1,6)
			if event.physical_keycode==KEY_DOWN:world.pieces.lift=maxi(world.pieces.lift-1,-6)
		if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_MIDDLE:world.pieces.remove_aimed()
	if event.is_action_pressed("ready_night"): world.request_action("ready")
	if event.is_action_pressed("interact"):
		world.player_interact(self)
		interact_timer = 0.78
	if event.is_action_pressed("dodge"):press("dodge")
	if event.is_action_pressed("heavy"):press("heavy")
	if event.is_action_pressed("attack") and FortMoves.melee(weapon) and mounted_ballista<0 and not world.local_build_mode:press("light")
	elif event.is_action_pressed("attack"):
		if dodge_time>0.:attack_buffer=dodge_time+.1 # a shot must not cut the roll short
		else:
			if not world.local_build_mode and attack_cooldown>0 and attack_cooldown<.15:attack_buffer=.16
			_try_attack()
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode==KEY_V:world.construction.toggle_guide(self)
		if event.physical_keycode==KEY_U:world.hud.hearth_menu.open_panel()
		if event.physical_keycode==KEY_K:world.castle.menu.open_nearest()
		if event.physical_keycode==KEY_G:world.hud.upgrade_menu.open_nearest()
		if event.physical_keycode==KEY_0:world.select_build_slot(9)
		if event.physical_keycode in [KEY_PAGEDOWN,KEY_PAGEUP]:world.select_tab(world.build_tab+(1 if event.physical_keycode==KEY_PAGEDOWN else -1) if world.local_build_mode else 0)
		if event.physical_keycode >= KEY_1 and event.physical_keycode <= KEY_9:
			world.select_build_slot(int(event.physical_keycode - KEY_1))

## Footfalls on grass and stone, wading through the lakes, and the splash of landing in one.
func _footsteps(grounded:bool,vertical:float)->void:
	if world==null or world.sound==null or health<=0 or mounted_ballista>=0:
		last_step_position=position;return
	if not last_step_position.is_finite():last_step_position=position
	var moved:=Vector2(position.x-last_step_position.x,position.z-last_step_position.z).length()
	last_step_position=position
	var wet:=position.y<FortGround.WATER-.15 and FortGround.wet(position.x,position.z)
	if not grounded:
		was_airborne=true;fall_speed=minf(fall_speed,vertical);return
	if was_airborne:
		was_airborne=false
		landing=clampf((-fall_speed-3.)/7.,0.,1.)
		if wet and fall_speed<-5.0:FortParticles.wade(world,position,true)
		elif fall_speed<-7.0:world.sound.play_at("step_stone" if position.y>FortGround.height(position.x,position.z)+.3 else "step_grass",position,-3.0,.8)
		fall_speed=0.0;step_distance=0.0
	if moved>1.5:return # A teleport is not a stride.
	step_distance+=moved
	# The horse has distinct hoof contacts on each of its three gaits.
	if travel_mode==FortMounts.RAY:return
	if FortMounts.riding(travel_mode) and is_instance_valid(mount_visual) and mount_visual.has_meta("paces"):
		_hoofbeats(mount_visual.get_meta("paces"),wet)
		return
	# A footfall every half-cycle, retaining small distances across physics ticks.
	var step:=float(STRIDE.get(animation_player.current_animation,2.56))*.5
	if step_distance<step:return
	step_distance=fmod(step_distance,step)
	if wet:FortParticles.wade(world,position)
	elif travel_mode!=2 or is_local_player():
		var stone:=position.y>FortGround.height(position.x,position.z)+.3
		if is_local_player():world.sound.play("step_stone" if stone else "step_grass",-14.0)
		else:world.sound.play_at("step_stone" if stone else "step_grass",position,-6.,1.,26.)

func _hoofbeats(horse:AnimationPlayer,wet:bool)->void:
	var gait:=horse.current_animation
	if not HOOF_CONTACTS.has(gait):
		hoof_phase=-1.
		return
	var phase:=horse.current_animation_position/horse.current_animation_length
	if gait!=hoof_gait:
		hoof_gait=gait
		hoof_phase=phase
		return
	var contacts:Array=HOOF_CONTACTS[gait]
	for i in contacts.size():
		var point:float=contacts[i]
		# Count a crossed marker exactly once, including the loop boundary.
		if fposmod(phase-point,1.)>=fposmod(phase-hoof_phase,1.):continue
		if wet:
			if step_distance>1.4:
				FortParticles.wade(world,position)
				step_distance=0.
		else:
			var paved:=position.y>FortGround.height(position.x,position.z)+.3
			world.sound.play_at("hoof" if i%2==0 else "hoof_pair",position,-11. if paved else -15.,1.12 if paved else .89,30.)
	hoof_phase=phase

func reset_motion()->void:
	motion.reset()
	presentation.transform=Transform3D.IDENTITY
	remote_moving=false
	send_timer=0.

func remote_pose(stamp:int,at:Vector3,angle:float,speed:Vector3,now:int)->void:
	if not motion.push(stamp,at,angle,speed,now):return
	# Immediate gameplay and collision position. Only the attached artwork,
	# including the mount, equipment and nameplate, follows the render clock.
	position=at;target_position=at;target_yaw=angle
	visual_root.rotation.y=angle
	velocity=speed
	_draw_remote()

func _draw_remote()->void:
	presentation.position=motion.position-position
	presentation.rotation.y=angle_difference(visual_root.rotation.y,motion.yaw)
	remote_moving=Vector2(motion.velocity.x,motion.velocity.z).length()>.2

func _process(_delta:float)->void:
	if motion.frames.is_empty():return
	if health<=0 or mounted_ballista>=0 or position.distance_squared_to(target_position)>.25:
		reset_motion()
		return
	motion.sample(Time.get_ticks_msec())
	_draw_remote()

## Looking up, or walking downhill, the arm meets the ground and leaves the lens at ankle height in
## the grass. This is how far to raise it without turning it: less when it is close, so the dwarf
## stays in frame, and nothing in rooms below the land.
func wanted_lift(arm:SpringArm3D)->float:
	var eye:=camera.global_position
	var short:=FortGround.height(eye.x,eye.z)+CAMERA_CLEARANCE-eye.y
	return clampf(short,0.,arm.get_hit_length()*.23)*(1.-smoothstep(CAMERA_CLEARANCE+.4,CAMERA_CLEARANCE+1.,short))/cos(look_pitch)

func _physics_process(delta: float) -> void:
	attack_cooldown = maxf(0, attack_cooldown - delta)
	attack_buffer=maxf(0,attack_buffer-delta)
	dodge_delay=maxf(0.,dodge_delay-delta)
	ability_cooldown = maxf(0, ability_cooldown - delta)
	rally_time = maxf(0, rally_time - delta)
	if hold<=0.:action_time = maxf(0, action_time - delta)
	invulnerable = maxf(0, invulnerable - delta)
	down_time = maxf(0, down_time - delta)
	_tick_move(delta)
	_animate(delta)
	if boons.has("ice"):FortSmith.Wear.motion(self,delta)
	# Glowcap Broth: a soft light that follows the dwarf.
	if (FortCooking.has(self,"glowing") or boons.has("lantern"))!=is_instance_valid(buff_light):
		if is_instance_valid(buff_light):buff_light.queue_free();buff_light=null
		else:
			buff_light=OmniLight3D.new();buff_light.light_color=Color("#7ff0d2");buff_light.light_energy=.9;buff_light.omni_range=9.0;buff_light.position=Vector3(0,1.4,0);add_child(buff_light)
	if not is_local_player():
		_footsteps(position.y<=world.castle.floor_at(position)+.25 if world and world.castle else true,velocity.y)
		if FortMounts.riding(travel_mode):horse_shape.transform=FortRecovery.horse_pose(visual_root.rotation.y)
		return
	camera_pivot.rotation = Vector3(look_pitch, look_yaw, 0)
	var riding:=FortMounts.riding(travel_mode) and health>0
	# Keep the camera continuous when the feet step onto a threshold.
	var previous_lag:=step_camera_offset
	step_camera_offset=move_toward(step_camera_offset,0.,delta*2.4)
	camera_pivot.position.y=lerpf(camera_pivot.position.y+previous_lag,2.55 if world.vaults.local() else (1.84 if riding else 1.3),1.-exp(-8.*delta))-step_camera_offset
	var arm:=camera.get_parent() as SpringArm3D
	var distance:=8.61 if world.vaults.local() else 5.78
	if travel_mode==FortMounts.DRAKE:distance=8.13
	elif travel_mode==FortMounts.RAY:distance=7.36
	arm.spring_length=lerpf(arm.spring_length,distance,1.-exp(-delta*5.5))
	var ride_fov:=3.5*smoothstep(6.,15.,Vector2(velocity.x,velocity.z).length()) if riding else 0.
	camera.fov=lerpf(camera.fov,56.0 if aiming() else (67.0 if world.vaults.local() else 62.0+ride_fov),1-exp(-8*delta))
	shoulder=lerpf(shoulder,.85 if GameData.ranged(weapon) or mounted_ballista>=0 else 0.0,1-exp(-8*delta))
	trauma=move_toward(trauma,0.,delta*2.6)
	# The arm places the camera, so a jolt moves the frame: a small slide that never turns the aim.
	var sway:=pow(trauma,1.5)*.2
	camera.h_offset=shoulder+sin(world.clock*71.)*sway
	# Slide the lens up out of the grass, stopping short of a wall or roof in the way.
	var eye:=camera.global_position
	var wanted:=wanted_lift(arm)
	if wanted>.01 or camera_lift>.01:
		var above:=camera.global_basis.y
		var ray:=PhysicsRayQueryParameters3D.create(eye,eye+above*(maxf(wanted,camera_lift)+arm.margin),arm.collision_mask,[get_rid()])
		ray.hit_back_faces=false # The lens can sit a hair under the land it is rising from.
		var roof:=get_world_3d().direct_space_state.intersect_ray(ray)
		var free:=INF if roof.is_empty() else maxf(0.,eye.distance_to(roof.position)-arm.margin)
		camera_lift=minf(lerpf(camera_lift,wanted,1.-exp(-12.*delta)),free)
	else:camera_lift=0.
	camera.v_offset=camera_lift+cos(world.clock*53.)*sway*.8
	if world.kingdom.underway(peer_id) or (world.vaults.local() and world.vaults.s.phase=="rail"):
		velocity=Vector3.ZERO
		return
	var can_act: bool = not world.menu_open and not world.ended and health > 0
	if not Input.is_action_pressed("attack"):furnish_click=false
	_fight(can_act)
	if can_act and dodge_time<=0.:
		interact_timer -= delta
		repair_timer -= delta
		if Input.is_action_pressed("interact") and interact_timer <= 0 and mounted_ballista < 0:
			world.player_interact(self,true)
			interact_timer = 0.78*FortStats.gather_multiplier(self)
		if not world.kingdom.local() and world.hud.house.tool.kind=="" and Input.is_action_pressed("repair") and repair_timer <= 0:
			world.player_repair(self)
			repair_timer = 0.65
		if (mounted_ballista>=0 or not FortMoves.melee(weapon)) and not world.kingdom.local() and (Input.is_action_pressed("attack") or attack_buffer>0) and not world.local_build_mode and world.hud.house.tool.kind=="" and not furnish_click: _try_attack()
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back") if can_act else Vector2.ZERO
	var forward := aim_direction()
	var right := Vector3(cos(look_yaw), 0, -sin(look_yaw))
	var direction := (right * input.x - forward * input.y).normalized()
	var speed: float = GameData.class_data(class_id).speed*FortStats.speed_multiplier(self)
	speed*=FortCastleFeatures.room_multiplier(world.castle,position,["Stairs"],.1)
	if can_act and Input.is_action_pressed("sprint"): speed *= 1.35
	if aiming():speed*=0.65
	if rally_time > 0: speed *= 1.25
	var sprint:=can_act and Input.is_action_pressed("sprint")
	speed*=mount.speed(self,delta,sprint)
	if world.vaults.relic(self)==2:speed*=1.08
	speed*=1.+.01*int(boons.get("ride" if FortMounts.riding(travel_mode) else "speed",0))
	blink_delay=maxf(0.,blink_delay-delta)
	blink_time=maxf(0.,blink_time-delta)
	if sprint and travel_mode==0 and boons.has("blink") and blink_delay<=0 and direction.length_squared()>.1 and Input.is_action_just_pressed("sprint"):
		blink_delay=3.
		blink_time=.17
		world.request_action("forge_blink",{})
	if travel_mode==0:speed*=pace()
	if FortCooking.has(self,"fleet"): speed *= 1.15
	if travel_mode>=FortMounts.HART:speed=minf(speed,26.)
	# Wading through a lake is slower going than the meadow.
	if travel_mode!=FortMounts.RAY and position.y<FortGround.WATER-.3 and FortGround.wet(position.x,position.z):speed*=.72
	dash_time = maxf(0, dash_time - delta)
	if dash_time > 0:
		direction = forward
		speed = 22.0
	if vault_dash>0. and world.vaults.local():
		vault_dash=maxf(0.,vault_dash-delta)
		velocity.x=vault_dir.x*(27. if vault_dash>0. else 4.)
		velocity.z=vault_dir.z*(27. if vault_dash>0. else 4.)
	elif blink_time>0. and travel_mode==0:
		# Sweep the whole stride through move_and_slide so solid walls stop the blink.
		velocity.x=direction.x*23.
		velocity.z=direction.z*23.
	var carried:=_carry(delta,direction,speed)
	if not carried:
		velocity.x = move_toward(velocity.x, direction.x * speed, 32.0 * delta)
		velocity.z = move_toward(velocity.z, direction.z * speed, 32.0 * delta)
	var frozen:=FortSmith.Wear.on_ice(self)
	coyote_time = 0.12 if is_on_floor() or frozen else maxf(0, coyote_time - delta)
	jump_buffer = maxf(0, jump_buffer - delta)
	if is_on_floor(): fuel = minf(4.0, fuel + delta * 1.4)
	if travel_mode>=FortMounts.HART:
		mount.vertical(self,delta,direction,can_act,Input.is_action_pressed("jump"),sprint)
	elif travel_mode == 2 and can_act and Input.is_action_pressed("jump") and fuel > 0:
		fuel -= delta
		velocity.y = move_toward(velocity.y, 6.8, 22.0 * delta)
	else:
		velocity.y -= 24.0 * delta
		if jump_buffer > 0 and coyote_time > 0 and can_act and roll_left<=.1:
			velocity.y = 8.3
			jump_buffer = 0
			coyote_time = 0
	if frozen and velocity.y<=0.:velocity.y=clampf((FortGround.WATER+.045-position.y)/maxf(.001,delta),-1.,6.)
	if mounted_ballista >= 0: velocity = Vector3.ZERO
	else:
		var before:=position
		FortRecovery.step_up(self,Vector3(velocity.x,0,velocity.z)*delta)
		var stepped:=position.y>before.y+.02
		var grounded:=is_on_floor()
		move_and_slide()
		if glide_left>0. and is_on_wall():glide_left=0.
		var lift:=position.y-before.y
		if (stepped and lift>0.) or (grounded and is_on_floor() and lift<-.14 and get_floor_normal().y>.98):
			var lag:=clampf(step_camera_offset+lift,-.34,.34)
			camera_pivot.position.y-=lag-step_camera_offset
			step_camera_offset=lag
		_footsteps(is_on_floor(),velocity.y)
		# A dwarf who slips just under the land is set back on it. Deeper falls use the checked recovery below.
		var land:=FortGround.height(position.x,position.z)
		if position.y<land-.6 and position.y>=land-5.0:position.y=land+.05;velocity.y=0
		if can_act and direction.length_squared()>.1 and position.distance_to(before)<.002:stuck_time+=delta
		else:stuck_time=0
		if stuck_time>2.5:
			stuck_time=0
			if FortRecovery.occupied(world,self,position,true):world.request_action("unstuck_auto")
	if world.vaults.local():world.vaults.constrain(self)
	if world.kingdom.local():world.kingdom.constrain(self)
	var distance_from_hearth:=Vector2(position.x,position.z).length()
	if distance_from_hearth>world.frontier_radius():
		var edge:Vector2=Vector2(position.x,position.z).normalized()*(world.frontier_radius()-0.1)
		position.x=edge.x;position.z=edge.y;velocity.x=0;velocity.z=0
		if world.toast_time<=0:world.show_toast("Edge of the explored land. Upgrade the hearth (U) to travel further.")
	if position.y < FortGround.height(position.x,position.z)-5:
		velocity = Vector3.ZERO
		fall_retry-=delta
		if fall_retry<=0:
			fall_retry=.75;world.send_movement(position,visual_root.rotation.y,velocity);world.request_action("unstuck_fall")
	else:fall_retry=0
	if aiming() or charge>=0.:visual_root.rotation.y=lerp_angle(visual_root.rotation.y,atan2(forward.x,forward.z),1-exp(-18*delta))
	elif direction.length_squared() > 0.01 and action_time <= 0:
		visual_root.rotation.y = lerp_angle(visual_root.rotation.y, atan2(direction.x, direction.z), 1.0 - exp(-16.0 * delta))
	if riding and absf(angle_difference(horse_heading,visual_root.rotation.y))>.0001:
		# Prevent a stationary turn from swinging the horse through a gatepost.
		if FortRecovery.horse_blocked(self,position,visual_root.rotation.y,true):
			visual_root.rotation.y=horse_heading
		else:
			horse_heading=visual_root.rotation.y
			horse_shape.transform=FortRecovery.horse_pose(horse_heading)
	send_timer -= delta
	if send_timer <= 0:
		send_timer = maxf(0.,send_timer+1./30.)
		world.send_movement(position, visual_root.rotation.y, velocity)

func _animate(delta: float) -> void:
	var use_tool:bool=action_time>0 and action_kind in ["gather","repair","ability","construct"]
	if use_tool!=showing_tool:
		showing_tool=use_tool
		_update_equipment_visibility()
	if is_instance_valid(work_hammer):
		if work_hammer.visible and not (action_time>0 and action_kind=="construct"):_update_equipment_visibility()
		work_hammer.visible=action_time>0 and action_kind=="construct"
		if work_hammer.visible:equipment.axe.visible=false
	if GameData.ranged(weapon) and is_instance_valid(weapon_visual):
		var ammo:=weapon_visual.find_child("LoadedAmmo*",true,false)
		if ammo:ammo.visible=not (action_kind=="attack" and action_time>0.22 and action_time<0.93)
	if not animation_player:return
	if hold>0.:
		hold=maxf(0.,hold-delta)
		animation_player.active=hold<=0.
	var visual_velocity:=velocity if motion.frames.is_empty() else motion.velocity
	var speed:=Vector2(visual_velocity.x,visual_velocity.z).length()
	# Keep the jump through its apex when vertical velocity briefly passes zero.
	if is_on_floor():airborne_hold=0.
	elif absf(velocity.y)>1.6:airborne_hold=.18
	else:airborne_hold=maxf(0.,airborne_hold-delta)
	var airborne:=airborne_hold>0.
	var riding:=FortMounts.riding(travel_mode) and is_instance_valid(mount_visual)
	if riding:
		if is_instance_valid(hoof_dust):
			hoof_dust.emitting=health>0 and speed>6.5 and not airborne and position.y>=FortGround.WATER and position.y<FortGround.height(position.x,position.z)+.23
		mount_visual.visible=health>0
		if health<=0:visual_root.position=Vector3.ZERO
	if health<=0:
		if move!="" or charge>=0. or dodge_time>0.:stand_down()
		if stance:stance.weight=0.;stance.active=false
		if not animation_player.current_animation in ["Fall","Downed"]:
			animation_player.speed_scale=1.0
			animation_player.play("Fall",0.08);animation_player.queue("Downed")
		return
	if travel_mode>=FortMounts.HART and is_instance_valid(mount_visual):
		mount.pose(self,delta,speed,airborne)
	elif is_instance_valid(mount_visual):
		FortArt.animate_mount(mount_visual,Time.get_ticks_msec()*.001,speed,fuel>0 and velocity.y>0,airborne)
	# Follow the turn with the shoulders, never the camera or physics capsule.
	var heading:=visual_root.rotation.y+presentation.rotation.y
	var yaw_rate:=angle_difference(last_heading,heading)/maxf(delta,.0001)
	last_heading=heading
	var bank:=clampf(-yaw_rate*.018,-.138,.138)*smoothstep(1.,6.,speed) if action_time<=0 else 0.
	turn_weight=lerpf(turn_weight,bank,1.-exp(-11.*delta))
	dwarf_visual.rotation.z=turn_weight
	dwarf_visual.rotation.x=landing*.115
	landing=move_toward(landing,0.,delta*5.)
	if tumble:_tumble()
	# Once a big swing has landed, setting off again ends it instead of sliding along in its pose.
	if move!="" and whole_body and contact_left<-.24 and speed>2.6:action_time=0.;move=""
	var base_speed:float=GameData.class_data(class_id).speed
	sprinting=speed>base_speed*(1.10 if sprinting else 1.19)
	var charging:=charge>=0.
	if stance and (action_time>0 or charging or stance.weight>0.):
		var gait:="March" if GameData.ranged(weapon) or weapon=="Pike" else ("Run" if sprinting else "Walk")
		var going:=(action_time>0 or charging) and not whole_body and speed>.6 and not (glide_left>0. and is_local_player() and _wish()==Vector3.ZERO) and not riding and not airborne
		var ahead:=(visual_root.basis*presentation.basis).inverse()*Vector3(visual_velocity.x,0,visual_velocity.z)
		stance.drive(animation_player,gait,ahead,speed/float(STRIDE[gait]),going,0. if hold>0. else delta)
	if action_time>0 or charging:return
	var prev:=animation_player.current_animation
	var moving:=speed>(.22 if STRIDE.has(prev) else .59) if is_local_player() else remote_moving
	var clip:="Idle"
	if moving:clip="Run" if sprinting else "Walk"
	if GameData.ranged(weapon) or weapon=="Pike":clip="March" if moving else "Aim"
	if riding:clip="Ride_Rush" if speed>5. else "Ride"
	elif airborne:clip="Air"
	if prev!=clip or not animation_player.is_playing():
		var match_step:=STRIDE.has(prev) and STRIDE.has(clip)
		var phase:=animation_player.current_animation_position/animation_player.current_animation_length if match_step else 0.
		animation_player.play(clip,.12 if match_step else .10)
		if match_step:animation_player.seek(phase*animation_player.current_animation_length)
		elif STRIDE.has(clip) and stance and stance.weight>.3:animation_player.seek(stance.phase*animation_player.current_animation_length)
		elif riding and mount_visual.has_meta("paces"):
			var pace:AnimationPlayer=mount_visual.get_meta("paces")
			animation_player.seek((pace.current_animation_position/pace.current_animation_length)*animation_player.current_animation_length)
	if STRIDE.has(clip):
		# Match travel distance even when gathering buffs or wading slow the character.
		var step_rate:=clampf(speed*animation_player.current_animation_length/STRIDE[clip],.28,3.95)
		var forward_speed:=velocity.dot(visual_root.basis.z)
		marching_backward=clip=="March" and forward_speed<(.14 if marching_backward else -.24)
		animation_player.speed_scale=-step_rate if marching_backward else step_rate
	elif riding and mount_visual.has_meta("paces"):
		var mount_anim:AnimationPlayer=mount_visual.get_meta("paces")
		animation_player.speed_scale=mount_anim.speed_scale*animation_player.current_animation_length/mount_anim.current_animation_length
	else:animation_player.speed_scale=1.

# The saddle is a real joint. The rider follows it through gait changes, jumps
# and mounted actions. Offset the mount back to ground level in the same update.
func _seat_rider()->void:
	if not is_instance_valid(mount_rig) or health<=0 or saddle_bone<0:return
	var seat:=mount_visual.basis*mount_rig.get_bone_global_pose(saddle_bone).origin
	var socket:=seat-Vector3.UP*float(SEAT_OFFSETS[role_id])
	visual_root.position=visual_root.basis*socket
	mount_visual.position=-socket

func _try_attack() -> void:
	if attack_cooldown > 0 or health <= 0: return
	attack_buffer=0.0
	attack_cooldown = GameData.WEAPONS[weapon].cooldown*FortStats.cooldown_multiplier(self)
	if world.local_build_mode:
		if world.build_tab>=2:attack_cooldown=.16
		world.place_build()
	elif mounted_ballista >= 0:
		world.request_action("ballista", {"direction": shot_direction()})
	else:
		visual_root.rotation.y = atan2(aim_direction().x, aim_direction().z)
		world.player_attack(self, shot_direction() if GameData.ranged(weapon) else aim_direction())

## A shove for the camera, strongest wins. `amount` runs 0 to 1.
func jolt(amount:float)->void:
	if is_local_player() and FortGraphics.shake:trauma=maxf(trauma,minf(1.,amount))

## Left, right or dodge was pressed: now if the arms are free, otherwise as soon as they are.
func press(kind:String)->void:
	if world.local_build_mode or world.menu_open or mounted_ballista>=0 or world.kingdom.local() or world.hud.house.tool.kind!="":return
	if kind=="dodge":
		if FortMounts.riding(travel_mode) or world.vaults.local():return
		if not _dodge():queued=kind;queued_until=world.clock+.4
		return
	if not FortMoves.melee(weapon):return
	if charge>=0.:
		if kind!="light":return
		_call_off()
	if attack_cooldown>0.:queued=kind;queued_until=world.clock+1.2
	elif kind=="light":_strike(false,0.)
	else:_heavy(true)

## The local player's arms, every physics frame: buffered presses, held buttons and the charge.
func _fight(can_act:bool)->void:
	if not can_act or world.local_build_mode or mounted_ballista>=0 or world.kingdom.local() or world.hud.house.tool.kind!="":
		queued=""
		if charge>=0.:_call_off()
		return
	if queued!="" and world.clock>queued_until:queued=""
	if queued=="dodge" and _dodge():queued=""
	if not FortMoves.melee(weapon) or FortMounts.riding(travel_mode) and charge>=0.:
		if charge>=0.:_call_off()
		return
	var held:=Input.is_action_pressed("heavy")
	if charge>=0.:
		if not held:_strike(true,charge)
		return
	if attack_cooldown>0.:return
	if queued=="heavy":queued="";_heavy(held)
	elif queued=="light" or (Input.is_action_pressed("attack") and not furnish_click):_strike(false,0.)

## Only a smash is worth holding. In a running chain, after a perfect dodge or on a quick tap the
## heavy comes at once.
func _heavy(held:bool)->void:
	if held and not FortMounts.riding(travel_mode) and world.clock>counter_until and FortStrike.upcoming(self,world.clock,true)=="smash":
		if not multiplayer.is_server():start_charge()
		world.request_action("charge",{"on":true})
	else:_strike(true,0.)

func _call_off()->void:
	# The request first: on the host it still has to find a charge to end.
	world.request_action("charge",{"on":false})
	stop_charge()

func _strike(heavy:bool,held:float)->void:
	if attack_cooldown>0. or health<=0:return
	if queued!="dodge":queued=""
	heavy=heavy and not FortMounts.riding(travel_mode)
	var next:=FortStrike.upcoming(self,world.clock,heavy)
	if heavy and world.clock<=counter_until:held=1.
	if heavy:counter_until=minf(counter_until,world.clock+.01)
	var dir:=aim_direction()
	quarry={}
	if not FortMounts.riding(travel_mode):
		quarry=FortStrike.quarry(world,self,dir,next)
		if not quarry.is_empty():
			var toward:=Vector3(quarry.at.x-position.x,0,quarry.at.z-position.z)
			if toward.length()>.05:dir=toward.normalized()
	face(dir)
	attack_cooldown=FortStrike.rest(self,next)
	var windup:=FortMoves.windup(weapon,next)
	if not multiplayer.is_server():
		# The swing starts with the click. The host's answer only corrects its timing.
		foretell(next);FortStrike.remember(self,world.clock,next)
		start_move(next,windup,held)
	world.request_action("attack",{"direction":dir,"heavy":heavy,"charge":held})
	_lunge(dir,next,windup)

func _lunge(dir:Vector3,next:String,windup:float)->void:
	glide_left=0.
	if FortMounts.riding(travel_mode) or coyote_time<=0. or _wish().dot(dir)<-.3:return
	var length:=FortStrike.step(self,next)
	if quarry.is_empty():
		# With nobody there only the big swings carry forward, and only if the player is moving.
		if int(FortMoves.MOVES[next].power)<2 or _wish()==Vector3.ZERO:return
		length*=.6
	else:length=clampf(_room(),0.,length)
	if length<.05:return
	glide_dir=dir;glide_length=length;glide_time=windup;glide_left=windup

## How far there is to go before the target is an arm's length away.
func _room()->float:
	var at:=FortStrike.whereabouts(world,quarry)
	if not at.is_finite():return 0.
	return Vector2(at.x-position.x,at.z-position.z).length()-float(quarry.body)-FortStrike.GAP

## Where the player is steering, on the ground.
func _wish()->Vector3:
	var input:=Input.get_vector("move_left","move_right","move_forward","move_back")
	return Vector3(input.x,0,input.y).rotated(Vector3.UP,look_yaw).normalized() if input.length()>.1 else Vector3.ZERO

func _dodge()->bool:
	if health<=0 or dodge_delay>0. or coyote_time<=0. or mounted_ballista>=0 or FortMounts.riding(travel_mode) or world.vaults.local() or world.kingdom.local():return false
	var way:=_wish();var back:=way==Vector3.ZERO
	if back:way=-visual_root.basis.z
	dodge_delay=float(FortMoves.DODGE.cooldown)
	if not GameData.ranged(weapon):attack_cooldown=float(FortMoves.DODGE.strike)
	if not multiplayer.is_server():
		foretell("dodge");start_dodge(way,back)
	world.request_action("dodge",{"direction":way,"back":back})
	return true

## Roll and lunge take over the feet. Both go through move_and_slide, so walls stop them.
func _carry(delta:float,direction:Vector3,speed:float)->bool:
	if roll_left>0.:
		var time:=float(FortMoves.DODGE.time)
		var a:=1.-roll_left/time
		roll_left=maxf(0.,roll_left-delta)
		var b:=1.-roll_left/time
		# Off the mark fast, easing out into a walk.
		var pace_now:=((1.7*b-.7*b*b)-(1.7*a-.7*a*a))*float(FortMoves.DODGE.distance)/delta
		velocity.x=roll_dir.x*pace_now;velocity.z=roll_dir.z*pace_now
		return true
	if glide_left<=0.:return false
	if move=="" or direction.dot(glide_dir)<-.3:glide_left=0.;return false
	var from:=1.-glide_left/glide_time
	glide_left=maxf(0.,glide_left-delta)
	var to:=1.-glide_left/glide_time
	var go:=glide_length*.5*(cos(PI*from)-cos(PI*to))
	if not quarry.is_empty():go=clampf(_room(),0.,go)
	# Sideways steering still counts; walking on into the target does not.
	var side:=direction-glide_dir*direction.dot(glide_dir)
	var wanted:=glide_dir*go/delta+side*speed*.6
	if is_on_floor() and not FortStrike.footing(world,position+glide_dir*(go+.45)):
		glide_left=0.;wanted=Vector3.ZERO
	velocity.x=wanted.x;velocity.z=wanted.z
	return true

## Swinging slows the feet, it does not stop them.
func pace()->float:
	if charge>=0.:return .5
	if action_time<=0.:return 1.
	if move=="":return .7 if action_kind in ["attack","dodge"] else .5
	var after:=clampf(-contact_left/.25,0.,1.)
	return lerpf(.35 if whole_body else .75,.92,after)

func face(way:Vector3)->void:
	if Vector2(way.x,way.z).length()<.01:return
	visual_root.rotation.y=atan2(way.x,way.z)
	target_yaw=visual_root.rotation.y

# ------------------------------------------------------------------ shown on every machine
func foretell(what:String)->void:
	foretold.append([what,world.clock+1.])
	if foretold.size()>6:foretold.pop_front()

## Has this machine already shown what the host is announcing?
func foreseen(what:String)->bool:
	while not foretold.is_empty() and world.clock>foretold[0][1]:foretold.pop_front()
	for i in foretold.size():
		if foretold[i][0]!=what:continue
		foretold=foretold.slice(i+1)
		return true
	return false

## The host turned a swing or roll down: carry on from where it says this dwarf is.
func corrected(data:Dictionary)->void:
	foretold.clear()
	chain_move=str(data.move);chain_weapon=weapon;chain_until=world.clock+float(data.chain)
	attack_cooldown=maxf(attack_cooldown,float(data.wait));dodge_delay=maxf(dodge_delay,float(data.dodge))

## The host's blow lands `windup` seconds from now: slow the predicted swing down to meet it.
func settle(windup:float)->void:
	if move=="" or contact_left<=0. or not foretold.is_empty() or not animation_player:return
	animation_player.speed_scale=maxf(.3,animation_player.speed_scale*contact_left/maxf(.05,windup))
	action_time+=windup-contact_left
	contact_left=windup

func start_charge()->void:
	if health<=0 or charge>=0.:return
	charge=0.;poised_at=-1.;move="";action_time=0.;action_kind="attack";whole_body=false;tumble=false;hold=0.
	if not animation_player:return
	var clip:=FortMoves.charge_clip(weapon)
	animation_player.active=true
	_keep_step()
	if animation_player.has_animation(clip):
		animation_player.speed_scale=1.
		animation_player.play(clip,.1)
	else:
		# Without the held pose: draw back into the start of the big swing and stay there.
		clip=FortMoves.playable(animation_player,weapon,"smash")
		animation_player.play(clip,.1)
		animation_player.seek(0.,true)
		animation_player.speed_scale=1.6
		poised_at=float(FortMoves.CONTACT[clip])*.62

func stop_charge()->void:
	charge_from=-1.
	if charge<0.:return
	charge=-1.
	if animation_player and animation_player.speed_scale==0.:animation_player.speed_scale=1.
	FortFlair.charging(world,self,-1.)

func start_move(next:String,windup:float,charged:float)->void:
	if health<=0:return
	stop_charge()
	move=next;action_kind="attack";hold=0.;roll_left=0.;dodge_time=0.;tumble=false
	windup=maxf(.05,windup);contact_left=windup
	action_time=maxf(windup+.2,FortMoves.rest(weapon,next)+.1)
	if animation_player:
		var clip:=FortMoves.playable(animation_player,weapon,next,FortMounts.riding(travel_mode))
		var contact:=float(FortMoves.CONTACT[clip.trim_prefix("Ride_")])
		var length:=animation_player.get_animation(clip).length
		animation_player.active=true
		_keep_step()
		whole_body=clip in FortMoves.WHOLE_BODY
		# The blade arrives when the host resolves the blow, whatever the weapon's weight. A clip that
		# draws back for much longer than that starts part of the way in instead of racing.
		var start:=maxf(0.,contact-windup*2.2)
		animation_player.speed_scale=(contact-start)/windup
		follow_speed=clampf(contact/windup,.85,1.9)
		action_time=minf(action_time,windup+(length-contact)/follow_speed)
		animation_player.play(clip,.06)
		animation_player.seek(start,true)
	FortFlair.swing(world,self,next,windup,charged)

## `seconds` is how long the body takes; the dungeons' own dodge is quicker.
func start_dodge(way:Vector3,back:bool,seconds:=0.)->void:
	if health<=0:return
	stop_charge()
	if way.length_squared()<.01:way=visual_root.basis.z
	way=Vector3(way.x,0,way.z).normalized()
	move="";hold=0.;glide_left=0.;whole_body=true;contact_left=0.
	chain_until=-1.
	if seconds<=0.:seconds=float(FortMoves.DODGE.time)
	dodge_time=seconds;action_time=seconds;action_kind="dodge"
	roll_dir=way;roll_left=float(FortMoves.DODGE.time)
	face(-way if back else way)
	if animation_player:
		var clip:="Backstep" if back else "Roll"
		animation_player.active=true
		tumble=not animation_player.has_animation(clip)
		animation_player.speed_scale=1.
		if not tumble:animation_player.speed_scale=animation_player.get_animation(clip).length/seconds
		animation_player.play("Air" if tumble else clip,.05)
		if not tumble:animation_player.seek(0.,true)
		tumble=tumble and not back
	FortFlair.dodge(world,self,way)

## A roll for a dwarf file without one: the body turns over once about its middle.
func _tumble()->void:
	if dodge_time<=0.:
		tumble=false;dwarf_visual.position=Vector3.ZERO;return
	var turn:=TAU*smoothstep(0.,1.,1.-dodge_time/float(FortMoves.DODGE.time))
	dwarf_visual.rotation.x=turn
	dwarf_visual.position=Vector3(0,.55,0)-Basis(Vector3.RIGHT,turn)*Vector3(0,.55,0)

## Everything the arms were doing ends here: a teleport, a fall, another weapon.
func stand_down()->void:
	stop_charge()
	if move!="" or dodge_time>0.:action_time=0.
	move="";queued="";dodge_time=0.;roll_left=0.;glide_left=0.;whole_body=false;quarry={}
	if tumble:tumble=false;dwarf_visual.position=Vector3.ZERO;dwarf_visual.rotation.x=0.

func _keep_step()->void:
	if stance and STRIDE.has(animation_player.current_animation):stance.phase=animation_player.current_animation_position/animation_player.current_animation_length

func _tick_move(delta:float)->void:
	dodge_time=maxf(0.,dodge_time-delta)
	if charge>=0.:
		charge=minf(1.,charge+delta/FortMoves.CHARGE_TIME)
		if poised_at>=0. and animation_player and animation_player.current_animation_position>=poised_at:
			poised_at=-1.;animation_player.speed_scale=0.
		FortFlair.charging(world,self,charge)
	if move=="":return
	if hold<=0.:
		var before:=contact_left
		contact_left-=delta
		if before>0. and contact_left<=0. and animation_player:animation_player.speed_scale=follow_speed
	if action_time<=0.:move="";whole_body=false

func play_action(kind: String) -> void:
	if health <= 0: return
	if kind=="attack" and FortMoves.melee(weapon):start_move("light1",FortMoves.windup(weapon,"light1"),0.);return
	stand_down()
	action_time = 0.70
	action_kind=kind
	hold=0.
	if kind=="construct" and not is_instance_valid(work_hammer):
		work_hammer=FortArt.asset("weapon_hammer");equipment.socket.add_child(work_hammer)
	if animation_player:
		var clip:="Axe_Swing";var start:=0.
		animation_player.active=true
		animation_player.speed_scale=1.65
		_keep_step()
		if kind=="attack":
			action_time=GameData.WEAPONS[weapon].cooldown
			clip="Shoot";animation_player.speed_scale=1.05/action_time
		elif kind=="gather":clip="Gather";animation_player.speed_scale=1.0
		elif kind in ["repair","construct"]:clip="Build";animation_player.speed_scale=1.0
		elif kind=="ability":
			clip="Cast";animation_player.speed_scale=1.25;action_time=.8
			# Ground Slam is a blow, not a spell: down comes the weapon as the ground breaks.
			if role_id==0 and animation_player.has_animation("Heavy_Swing"):
				clip="Heavy_Swing";animation_player.speed_scale=1.5
				start=float(FortMoves.CONTACT.Heavy_Swing)-FortBurst.SLAM_DELAY*1.5
			elif role_id==2:clip="Build";animation_player.speed_scale=1.3
		# In the saddle the same work is done seated, legs staying on the pony.
		if FortMounts.riding(travel_mode):
			if animation_player.has_animation("Ride_"+clip):clip="Ride_"+clip
		animation_player.play(clip, 0.06)
		animation_player.seek(start, true)

func equip_weapon(kind:String)->void:
	if not GameData.WEAPONS.has(kind):return
	var asset_key:="weapon_"+kind.to_lower()
	if kind=="Hammer" and "Embermaul" in relics:asset_key="embermaul"
	if kind=="Crossbow" and "Stormstring" in relics:asset_key="stormstring"
	if kind==weapon and asset_key==weapon_asset_key:return
	if world and kind!=weapon:stand_down()
	weapon=kind
	weapon_asset_key=asset_key
	if is_instance_valid(weapon_visual):
		weapon_visual.get_parent().remove_child(weapon_visual)
		weapon_visual.queue_free()
	weapon_visual=null
	if kind!="Axe":
		weapon_visual=FortArt.asset(asset_key)
		equipment.socket.add_child(weapon_visual)
	_update_equipment_visibility()
	weapon_trim()
	if animation_player:
		animation_player.stop()
		if GameData.ranged(kind) or kind=="Pike":
			animation_player.play("Aim")
			animation_player.seek(0,true)
			animation_player.advance(0)
			var skeleton:Skeleton3D=equipment.skeleton
			# Calibrate to the posed aiming hand so ranged weapons point along the dwarf's facing.
			var held:Basis=skeleton.get_bone_global_pose(skeleton.find_bone(equipment.hand.bone_name)).basis.orthonormalized()*FortEquipment.grip_basis()
			weapon_visual.basis=held.inverse()
			if kind=="Pike":weapon_visual.basis=weapon_visual.basis*Basis(Vector3.RIGHT,PI/2)

func _update_equipment_visibility()->void:
	if equipment.is_empty():return
	equipment.axe.visible=weapon=="Axe" or showing_tool
	var axe_trim:Node3D=equipment.socket.get_node_or_null("ForgeTrim")
	if axe_trim:axe_trim.visible=weapon=="Axe" or showing_tool
	if is_instance_valid(weapon_visual):weapon_visual.visible=not showing_tool

func set_travel_mode(mode: int) -> void:
	if travel_mode==mode or mode<0 or mode>=FortMounts.MODELS.size():return
	stand_down()
	mount.reset()
	travel_mode=mode
	var riding:=FortMounts.riding(mode)
	nameplate.position.y=2.91 if riding else 1.95
	horse_heading=visual_root.rotation.y
	horse_shape.transform=FortRecovery.horse_pose(horse_heading)
	horse_shape.disabled=not riding
	body_shape.position.y=FortRecovery.SADDLE_Y if riding else .77
	body_shape.shape=FortRecovery.capsule(FortRecovery.RIDER_RADIUS,FortRecovery.RIDER_HEIGHT) if riding else FortRecovery.capsule(.32,1.5)
	if is_instance_valid(mount_visual):
		mount_visual.get_parent().remove_child(mount_visual)
		mount_visual.queue_free()
	mount_visual=null
	mount_rig=null
	hoof_dust=null
	hoof_phase=-1.
	hoof_gait=""
	saddle_bone=-1
	visual_root.position=Vector3.ZERO
	step_distance=0.
	if mode>0:
		mount_visual=FortArt.make_mount(mode)
		gear_root.add_child(mount_visual)
		if world.smith:FortSmith.Wear.tack(self,world.smith.book(self))
		if riding:
			if mode>=FortMounts.HART:mount.attach(self)
			var rigs:=mount_visual.find_children("*","Skeleton3D",true,false)
			if not rigs.is_empty():
				mount_rig=rigs[0]
				saddle_bone=mount_rig.find_bone("saddle")
				mount_rig.skeleton_updated.connect(_seat_rider)
				_seat_rider()
			if mode!=FortMounts.RAY and DisplayServer.get_name()!="headless":
				hoof_dust=FortParticles.emitter("HoofDust",9,.46,FortParticles.quad(Vector2(.32,.28)))
				hoof_dust.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				hoof_dust.position=Vector3(0,.05,-.55)
				hoof_dust.spread=58.
				hoof_dust.initial_velocity_min=.54
				hoof_dust.initial_velocity_max=1.21
				hoof_dust.gravity=Vector3(0,-1.2,0)
				hoof_dust.scale_amount_curve=FortParticles.curve([.36,1.19,1.67])
				hoof_dust.color_ramp=FortParticles.ramp([Color(.89,.71,.48,.41),Color(.73,.58,.41,.25),Color(.69,.58,.47,0.)])
				mount_visual.add_child(hoof_dust)

func set_health(value: float) -> void:
	health = clampf(value, 0, max_health)

func total_carried() -> int:
	var total:=0
	for amount in carrying.values():total+=int(amount)
	return total

func apply_progression(pack_level:int,items:PackedStringArray,ironheart:bool,revision:int)->void:
	if revision<progression_revision:return
	progression_revision=revision
	relics=items.duplicate()
	backpack_level=clampi(pack_level,0,2)
	carry_limit=(26 if role_id==3 else 18)+(GameData.BACKPACKS[backpack_level-1].bonus if backpack_level>0 else 0)
	if world.castle:carry_limit+=world.castle.pack_bonus()
	carry_limit+=FortStats.storage_bonus(self)+int(boons.get("space",0))
	max_health=GameData.class_data(class_id).hp+(40 if ironheart else 0)+FortStats.health_bonus(self)+int(boons.get("health",0))
	armor=ironheart
	if backpack_level>0 and (not is_instance_valid(backpack_visual) or backpack_visual.get_meta("tier",0)!=backpack_level):
		if is_instance_valid(backpack_visual):backpack_visual.queue_free()
		backpack_visual=FortArt.asset("backpack_trail" if backpack_level==1 else "backpack_frame")
		backpack_visual.set_meta("tier",backpack_level);visual_root.add_child(backpack_visual)
	if armor and not is_instance_valid(armor_visual):
		armor_visual=FortArt.asset("armor_ironheart");visual_root.add_child(armor_visual)
	if is_instance_valid(backpack_visual):backpack_visual.visible=not boons.has("space")
	if is_instance_valid(armor_visual):armor_visual.visible=not boons.has("guard")
	equip_weapon(weapon)
