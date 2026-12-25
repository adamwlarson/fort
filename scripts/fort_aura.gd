class_name FortAura
extends Node3D
## Fort 57: what clings to a dwarf's weapon head: the coal of a blow being held, and the
## Engineer's rocket while the hammer is on its way. One per dwarf, asleep unless it is needed.
const COAL:=Color("#ff8a2c")
var player:FortPlayer
var coal:MeshInstance3D
var glow:OmniLight3D
var flame:Node3D
var amount:=-1.
var ready_shown:=false
var burn_from:=0.
var burn_until:=-1.
var smoke_at:=0.
var before:=Vector3.INF
var hum:AudioStreamPlayer3D

static func of(p:FortPlayer)->FortAura:
	var aura:Variant=p.get_meta("aura") if p.has_meta("aura") else null
	if is_instance_valid(aura):return aura
	var made:=FortAura.new();made.name="WeaponAura";made.player=p;made.top_level=true
	p.set_meta("aura",made);p.add_child(made)
	return made

## The middle of whatever does the hitting, in the world.
static func head(p:FortPlayer)->Vector3:
	var tool:bool=p.weapon=="Axe"
	var model:Node3D=p.equipment.get("axe") if tool else p.weapon_visual
	var socket:Node3D=p.equipment.get("socket")
	if not is_instance_valid(model) or not is_instance_valid(socket):return p.global_position+Vector3.UP
	var held:=FortTrail.span(socket,model,"axe" if tool else p.weapon_asset_key)
	if p.weapon=="Pike":return p.weapon_visual.global_transform*Vector3(0,held.y/.86,0)
	return socket.global_transform*Vector3(0,held.y*.84,0)

func _ready()->void:
	set_process(false)

func charge(value:float,seen:bool)->void:
	if value<0. or not seen:
		if amount>=0.:_quench()
		return
	if amount<0.:
		if not coal:
			coal=MeshInstance3D.new();coal.mesh=FortBurst.mesh("gather");coal.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			coal.custom_aabb=AABB(Vector3.ONE*-1.6,Vector3.ONE*3.2)
			var paint:=ShaderMaterial.new();paint.shader=FortBurst.SHADERS.gather;coal.material_override=paint;add_child(coal)
		coal.material_override.set_shader_parameter("tint",COAL if player.weapon!="Runeblade" else Color("#7f94ff"))
		coal.show()
		# One lamp, and only for the dwarf this screen belongs to.
		if player.is_local_player() and FortGraphics.level("shadows")>0 and not player.world.reduced_flash:
			if not glow:
				glow=OmniLight3D.new();glow.shadow_enabled=false;glow.light_color=Color(1.,.55,.22);glow.omni_range=4.5;add_child(glow)
			glow.show()
		ready_shown=false
		hum=player.world.sound.sustain("charge_rise",self,-9. if player.is_local_player() else -14.)
	amount=clampf(value,0.,1.)
	coal.material_override.set_shader_parameter("amount",amount)
	if glow:glow.light_energy=amount*1.9
	if amount>=1. and not ready_shown:
		ready_shown=true
		FortFlair.charged(player.world,player,global_position)
	set_process(true);_follow()

func _quench()->void:
	amount=-1.
	if coal:coal.hide()
	if glow:glow.hide()
	if is_instance_valid(hum):
		# Cut off softly, or the end of a swing clicks.
		var fade:=hum.create_tween();fade.tween_property(hum,"volume_db",-60.,.09);fade.tween_callback(hum.queue_free)
	hum=null

## A rocket behind the head from `start` until `stop` seconds from now.
func burn(start:float,stop:float)->void:
	if not flame:
		flame=Node3D.new();add_child(flame)
		for k in 3:
			var leaf:=MeshInstance3D.new();leaf.mesh=FortShell.tail();leaf.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			leaf.scale=[Vector3(1.15,1.15,2.3),Vector3(.62,.62,1.5),Vector3(1.5,1.5,1.1)][k];leaf.rotation.z=k*.8;flame.add_child(leaf)
	burn_from=start;burn_until=stop;before=Vector3.INF;smoke_at=0.
	flame.hide();set_process(true)

func douse()->void:
	burn_until=-1.
	if flame:flame.hide()

func _follow()->void:
	global_position=head(player)

func _process(delta:float)->void:
	_follow()
	if burn_until>0.:
		burn_from-=delta;burn_until-=delta;smoke_at-=delta
		var here:=global_position-player.global_position
		if burn_from<=0. and before.is_finite():
			var way:=here-before
			if way.length_squared()>.0002:
				way=way.normalized()
				flame.global_basis=Basis.looking_at(way,Vector3.RIGHT if absf(way.y)>.95 else Vector3.UP).rotated(way,randf()*TAU)*Basis(Vector3.UP,PI)
			flame.scale=Vector3.ONE*randf_range(.85,1.15)
			flame.show()
			if smoke_at<=0.:
				smoke_at=.045
				FortBurst.puffs(player.world,global_position,.32,.34,.55,Color(1.,.90,.55),Color(1.,.45,.10),Color(.24,.19,.20,.7),true,.5,.9)
		before=here
		if burn_until<=0.:douse()
	elif amount<0.:set_process(false)
