class_name FortFrontier
extends Node3D
const Wilds:=preload("res://scripts/fort_wilds.gd")

const COSTS := [{"wood":50,"stone":40,"crystal":8},{"wood":90,"stone":70,"crystal":18}]
var built_level := 1
var ward: Node3D
var world: FortWorld

func _ready()->void:
	world=get_parent()
	_rebuild_ward()

func expand(level:int)->void:
	while built_level<level:
		built_level+=1
		_build_ring(built_level)
	_rebuild_ward()
	# Four flush turquoise inlays per ward. They follow the compass without
	# forming a stack of stones in the dodge lane around the brazier.
	for i in (level-1)*4:
		if has_node("HearthRune%d"%i):continue
		var step:=i/4
		var angle:=PI*.25+i*PI*.5+(step-3)*.153
		var rune:=Visuals.box(Vector3(.182,.024,.182),Color("#5bd7c7") if step<4 else Color("#ffbd54"))
		rune.name="HearthRune%d"%i
		rune.rotation.y=angle+PI*.25
		rune.position=Vector3(sin(angle)*2.76,FortCastle.BASE+.021,cos(angle)*2.76)
		rune.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		(rune.material_override as StandardMaterial3D).shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		add_child(rune)

func _rebuild_ward()->void:
	if is_instance_valid(ward):ward.queue_free()
	ward=Node3D.new();ward.name="FrontierWard";add_child(ward)
	var radius:=world.frontier_radius()
	# The ward line itself is drawn by the terrain, so it follows every rise and hollow.
	FortGround.set_ward(radius)
	for i in 8:
		var angle:=i*TAU/8
		var pos:=Vector3(sin(angle),0,cos(angle))*radius
		FortLandscape.place(ward,"waystone",pos,angle,0.85)
		var label:=Visuals.label_3d("WARD LIMIT / UPGRADE HEARTH" if built_level<GameData.MAX_HEARTH else "THE EDGE OF THE MARCH",Color("#a6dbca"),2.2)
		label.position+=FortGround.on(pos);label.font_size=22;ward.add_child(label)

func _build_ring(level:int)->void:
	if level>3:world.expedition.build_ring(self,level);return
	var radius:=112.0 if level==2 else 202.0
	_check_seed()
	var grove:=waiting_grove
	if not grove:
		grove=Node3D.new()
		add_child(grove)
	grove.name="OuterMarchTier%d"%level
	grove.process_mode=Node.PROCESS_MODE_INHERIT
	grove.show()
	waiting_grove=null
	var quarry_ore:=0
	if level==2:FortRustscar.build(world);FortTerrain.build(world)
	# Deterministic IDs and positions ensure live upgrades and late joins agree.
	for i in 72:
		var id:=1000+level*100+i
		var angle:float=(i+0.5)*TAU/72
		var pos:=Vector3(sin(angle),0,cos(angle))*(radius+sin(i*2.4)*20)
		for site in FortProgression.SITES:
			if FortGround.flat(pos,site.pos)<(15 if site.get("village",false) else 10):pos+=pos.normalized()*24
		var kind:String=["wood","stone","crystal"][i%3]
		if level==2 and pos.x>0:kind="iron" if i%3!=0 else "stone"
		if level==3:kind="aether" if pos.z<0 else ("iron" if i%2==0 else "crystal")
		if level==2 and kind=="iron" and quarry_ore<FortRustscar.ORE.size():
			pos=FortRustscar.ORE[quarry_ore];quarry_ore+=1
		else:
			for attempt in 48:
				if not FortEncounters.reserved(pos,level,world.expedition.seed_value):break
				pos=pos.rotated(Vector3.UP,.025)
		var node:=Node3D.new();node.position=pos;world.resource_root.add_child(node)
		var model:=FortArt.asset({"wood":"pine_tree","stone":"stone_outcrop_b","crystal":"crystal_vein","iron":"iron_ore","aether":"aether_geode"}[kind])
		node.add_child(model);node.rotation.y=angle
		var anim:=FortPlayer.find_animation(model)
		if anim:
			anim.get_animation("Idle").loop_mode=Animation.LOOP_LINEAR;anim.play("Idle")
			anim.animation_finished.connect(func(clip):
				if clip=="Hit":anim.play("Idle",0.1))
		if kind=="wood":
			FortSolids.trunk(node,model,"pine_tree")
		world.resource_nodes[id]={"kind":kind,"amount":6 if kind in ["crystal","aether"] else 12,"node":node,"animation":anim,"respawn":0.0}
		if i%4==0 and not FortTerrain.reserved(pos,world.expedition.seed_value,5):
			FortLandscape.place(grove,"moss_rock",pos+Vector3(3,0,2),angle,0.8)
			FortLandscape.place(grove,"fern",pos+Vector3(-2,0,1),angle,1.5)
	for i in 4:
		if level==2 and i==1:continue # Authored quarry replaces the old generic eastern camp.
		var angle:=i*TAU/4
		var pos:=Vector3(sin(angle),0,cos(angle))*radius
		if FortTerrain.reserved(pos,world.expedition.seed_value,30):continue
		FortLandscape.place(grove,"ruin_arch",pos+Vector3(4,0,4),angle,0.8)
		FortLandscape.place(grove,"camp_tent",pos+Vector3(-4,0,3),angle,0.85)
		var zone:String=("RUSTSCAR QUARRY / IRON" if pos.x>10 else "ELDERWOOD / TIMBER") if level==2 else ("STORMGLASS BASIN / AETHER" if pos.z<0 else "FROSTVEIN RIDGE / IRON & CRYSTAL")
		var label:=Visuals.label_3d(zone,Color("#b1e3d4"),3)
		label.position+=FortGround.on(pos);grove.add_child(label)
		for j in 5:
			var cliff:=FortLandscape.place(grove,"cliff_chunk",pos+Vector3(sin(j*1.25)*25,-0.5,cos(j*1.25)*25),j,0.7 if level==2 else 1.1)
			Wilds.strata(cliff,1 if level==2 else (2 if pos.z<0 else 3))
	dress(grove,level)
	if level==2:FortForestry.add_edge_woods(world)
	if waiting_grass:
		waiting_grass.finish_band()
		waiting_grass=null
	else:
		FortFoliage.populate(grove,world,74 if level==2 else 154,152 if level==2 else 240,1200+level,"frontier" if level==2 else "frost")
	Wilds.settle(grove,world,level,landmarks)
	landmarks=0

const Meadow=preload("res://scripts/fort_meadow.gd")
var meadow:Meadow
var waiting_grass:FortFoliage
var prepared_level:=0
var waiting_grove:Node3D
var landmarks:=0
var prepared_seed:=-1

func _check_seed()->void:
	if prepared_seed==world.expedition.seed_value:return
	if waiting_grove:waiting_grove.queue_free()
	waiting_grove=null;waiting_grass=null;meadow=null
	prepared_seed=world.expedition.seed_value
	prepared_level=0;landmarks=0

# Only terrain data and hidden scenery are staged. Collision and harvestable
# objects still unlock together. A fast upgrade or a load finishes synchronously.
func _process(_delta:float)->void:
	if not world or world.is_night or world.ended or world.clock<1.0:return
	if built_level>=GameData.MAX_HEARTH:return
	_check_seed()
	if prepared_level==built_level+1 and FortGround.upcoming.is_empty():return
	if FortGround.prepare_next(world):return
	if not FortGround.headless:
		if not meadow:meadow=Meadow.new(world,built_level+1)
		if not meadow.advance(350):return
		if built_level<=2:
			if not waiting_grove:
				waiting_grove=Node3D.new()
				waiting_grove.hide()
				waiting_grove.process_mode=Node.PROCESS_MODE_DISABLED
				add_child(waiting_grove)
			if landmarks<2:
				Wilds.settle(waiting_grove,world,built_level+1,landmarks,1)
				landmarks+=1
				return
		if built_level==1:
			if not waiting_grass:
				waiting_grass=FortFoliage.populate(waiting_grove,world,74,152,1202,"frontier",true)
			if waiting_grass.plant_next():return
	prepared_level=built_level+1

func dress(grove:Node3D,level:int,stream:int=0)->void:
	if FortGround.headless and level>3:return
	if not meadow or meadow.level!=level or meadow.seed_value!=world.expedition.seed_value or meadow.start_state!=stream:
		meadow=Meadow.new(world,level,stream)
	meadow.install(grove)
	meadow=null
