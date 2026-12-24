class_name FortGraphics
extends RefCounted
## Performance mode: a local display preference for laptops and integrated GPUs.
## Off reproduces the full look exactly. Nothing here touches the simulation, saves or
## network state, so a crew can mix both settings.

const KEY:="performance_mode"
const COVER:="performance_cover"
const MOTES:="performance_motes"
## Ground plants keep their placement but stop nearer the player and stand thinner.
const REACH:=.55
const DENSITY:=.6
## The 3D view renders at most this many pixels. Retina panels ask for far more than a
## small GPU can shade; the HUD and text always stay at native resolution.
const PIXELS:=1600.*900.

static var enabled:=false

static func small_gpu(system:String,adapter:String)->bool:
	if system!="macOS" or adapter.is_empty():return false
	# A-series and base M-series Macs, plus Intel models. Pro, Max and Ultra M chips have
	# at least twice the GPU cores and keep the full look.
	return not (adapter.contains("Apple M") and ["Pro","Max","Ultra"].any(func(tier):return adapter.ends_with(tier)))

static func preference(config:ConfigFile)->bool:
	var saved:Variant=config.get_value("display",KEY,"auto")
	return saved if saved is bool else small_gpu(OS.get_name(),RenderingServer.get_video_adapter_name())

## Called once per world. The scenery around the keep is already planted by then, so the
## saved choice takes the same path as the menu and refits everything registered so far.
static func attach(world:FortWorld)->void:
	var config:=ConfigFile.new();config.load(FortHUD.fps_settings_path())
	var view:=world.get_window()
	var fit:=resize.bind(world)
	view.size_changed.connect(fit)
	world.tree_exiting.connect(func():view.size_changed.disconnect(fit),CONNECT_ONE_SHOT)
	toggle(world,preference(config))

static func toggle(world:FortWorld,on:bool)->void:
	enabled=on
	refresh(world)
	for batch in world.get_tree().get_nodes_in_group(COVER):_fit(batch)
	for sparks in world.get_tree().get_nodes_in_group(MOTES):_soften(sparks)

static func refresh(world:FortWorld)->void:
	resize(world)
	# Trees and buildings are drawn again for every split, so use two over a shorter
	# distance. The first still covers 11 m; the extra bias keeps a low sun from
	# striping the paving through the coarser second one.
	world.sun.directional_shadow_split_1=.2 if enabled else .1
	world.sun.shadow_normal_bias=3. if enabled else 2.
	world.sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if enabled else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	world.sun.directional_shadow_max_distance=55. if enabled else 110.

static func resize(world:FortWorld)->void:
	var view:=world.get_window()
	view.scaling_3d_scale=scale_for(Vector2(view.size)) if enabled else 1.

static func scale_for(size:Vector2)->float:
	return clampf(sqrt(PIXELS/maxf(1.,size.x*size.y)),.5,1.)

## Register a batch of ground plants whose full draw distance is `reach`.
static func cover(batch:MultiMeshInstance3D,reach:float)->void:
	batch.set_meta(COVER,reach)
	batch.add_to_group(COVER)
	_fit(batch)

## Register sparks that fade softly against whatever they drift into.
static func motes(sparks:CPUParticles3D)->void:
	sparks.add_to_group(MOTES)
	_soften(sparks)

static func _soften(sparks:CPUParticles3D)->void:
	# The fade reads the depth buffer. On Apple's OpenGL driver Godot cannot copy that
	# buffer while the 3D view is scaled, and logs a warning on every frame.
	(sparks.mesh.surface_get_material(0) as StandardMaterial3D).proximity_fade_enabled=not enabled

static func _fit(batch:MultiMeshInstance3D)->void:
	batch.visibility_range_end=float(batch.get_meta(COVER))*(REACH if enabled else 1.)
	# Instances were scattered in random order, so a shorter list thins the patch evenly.
	batch.multimesh.visible_instance_count=ceili(batch.multimesh.instance_count*DENSITY) if enabled else -1
