class_name FortGraphics
extends RefCounted
## Local graphics settings. High is the look the game was painted for. Nothing here
## touches the simulation, saves or network state, so a crew can mix any settings.

const SECTION:="graphics"
const COVER:="graphics_cover"
const MOTES:="graphics_motes"
const OPTIONS:={
	"resolution":["720p","900p","1080p","1440p","Native"],
	"shadows":["Off","Low","Medium","High","Ultra"],
	"plants":["Low","Medium","High","Ultra"],
	"smoothing":["Off","2x","4x","8x"],
}
const PRESETS:={
	"Low":{"resolution":0,"shadows":1,"plants":0,"smoothing":0},
	"Medium":{"resolution":1,"shadows":2,"plants":1,"smoothing":1},
	"High":{"resolution":4,"shadows":3,"plants":2,"smoothing":1},
	"Ultra":{"resolution":4,"shadows":4,"plants":3,"smoothing":2},
}
## The 3D view renders at most this many pixels, whatever the shape of the window. The HUD
## and text always stay at native resolution.
const PIXELS:=[1280.*720.,1600.*900.,1920.*1080.,2560.*1440.,INF]
## Trees and buildings are drawn again for every split. The two-split levels start the
## second one further out and add bias, or a low sun stripes the paving. Off only shortens
## the range to nothing: this renderer draws sunlight a quarter darker without a shadow.
const SHADOWS:=[
	{"splits":DirectionalLight3D.SHADOW_ORTHOGONAL,"distance":.5,"first":.1,"bias":2.,"atlas":256},
	{"splits":DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS,"distance":35.,"first":.3,"bias":3.,"atlas":2048},
	{"splits":DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS,"distance":55.,"first":.2,"bias":3.,"atlas":4096},
	{"splits":DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS,"distance":110.,"first":.1,"bias":2.,"atlas":4096},
	{"splits":DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS,"distance":160.,"first":.1,"bias":2.,"atlas":8192},
]
## Shadow level from which wildflowers and ferns cast their own.
const FLOWER_SHADOWS:=3
## Share of each plant's draw distance, and of the plants in a patch. Placement never moves.
const REACH:=[.42,.55,1.,1.3]
const DENSITY:=[.4,.6,1.,1.]
const LIMITS:=[30,60,120,0]

static var current:Dictionary=PRESETS.High.duplicate()

static func recommended(system:String,adapter:String)->String:
	# A-series and base M-series Macs, and Intel integrated graphics. Pro, Max and Ultra M
	# chips have at least twice the GPU cores; Intel Macs with AMD cards also keep High.
	if system!="macOS":return "High"
	if adapter.contains("Intel"):return "Medium"
	if adapter.contains("Apple") and not ["Pro","Max","Ultra"].any(func(tier):return adapter.contains("Apple M") and adapter.ends_with(tier)):return "Medium"
	return "High"

static func here()->String:
	return recommended(OS.get_name(),RenderingServer.get_video_adapter_name())

static func preset()->String:
	for title in PRESETS:
		if PRESETS[title]==current:return title
	return "Custom"

static func read(config:ConfigFile,fallback:String)->Dictionary:
	var chosen:Dictionary=PRESETS[fallback].duplicate()
	for key in OPTIONS:
		var saved:Variant=config.get_value(SECTION,key,-1)
		if saved is int and saved>=0 and saved<OPTIONS[key].size():chosen[key]=saved
	return chosen

static func stored()->ConfigFile:
	var config:=ConfigFile.new();config.load(FortHUD.fps_settings_path())
	return config

static func remember(values:Dictionary)->bool:
	var config:=stored()
	for key in values:config.set_value(SECTION,key,values[key])
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(FortHUD.fps_settings_path()).get_base_dir())
	return config.save(FortHUD.fps_settings_path())==OK

## Window choices apply from the title screen on. Each stays untouched until the player
## picks one, so command-line switches and project defaults keep working.
static func start()->void:
	var config:=stored()
	var limit:Variant=config.get_value(SECTION,"limit",-1)
	if limit is int and limit in LIMITS:Engine.max_fps=limit
	var sync:Variant=config.get_value(SECTION,"vsync","")
	if sync is bool:set_vsync(sync)
	var full:Variant=config.get_value(SECTION,"fullscreen","")
	if full is bool and full:set_fullscreen(true)

static func set_vsync(on:bool)->void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if on else DisplayServer.VSYNC_DISABLED)

static func set_fullscreen(on:bool)->void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED)

static func is_fullscreen()->bool:
	return DisplayServer.window_get_mode() in [DisplayServer.WINDOW_MODE_FULLSCREEN,DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]

## Called once per world. The scenery around the keep is already planted by then, so the
## saved choice takes the same path as the menu and refits everything registered so far.
static func attach(world:FortWorld)->void:
	var view:=world.get_window()
	var fit:=resize.bind(world)
	view.size_changed.connect(fit)
	world.tree_exiting.connect(func():view.size_changed.disconnect(fit),CONNECT_ONE_SHOT)
	use(world,read(stored(),here()))

static func use(world:FortWorld,values:Dictionary)->void:
	current=values.duplicate()
	world.get_window().msaa_3d=[Viewport.MSAA_DISABLED,Viewport.MSAA_2X,Viewport.MSAA_4X,Viewport.MSAA_8X][current.smoothing]
	var sun:=world.sun
	var level:Dictionary=SHADOWS[current.shadows]
	sun.directional_shadow_mode=level.splits
	sun.directional_shadow_max_distance=level.distance
	sun.directional_shadow_split_1=level.first
	sun.shadow_normal_bias=level.bias
	RenderingServer.directional_shadow_atlas_set_size(level.atlas,true)
	resize(world)
	for batch in world.get_tree().get_nodes_in_group(COVER):_fit(batch)

static func resize(world:FortWorld)->void:
	var view:=world.get_window()
	view.scaling_3d_scale=scale_for(Vector2(view.size),PIXELS[current.resolution])
	for sparks in world.get_tree().get_nodes_in_group(MOTES):_soften(sparks)

static func scale_for(size:Vector2,pixels:float)->float:
	return clampf(sqrt(pixels/maxf(1.,size.x*size.y)),.5,1.)

## Register a batch of ground plants whose full draw distance is `reach`. With `casts`,
## the plants cast shadows whenever the shadow setting is high enough.
static func cover(batch:MultiMeshInstance3D,reach:float,casts:=false)->void:
	batch.set_meta(COVER,[reach,casts])
	batch.add_to_group(COVER)
	_fit(batch)

static func _fit(batch:MultiMeshInstance3D)->void:
	var plant:Array=batch.get_meta(COVER)
	batch.visibility_range_end=plant[0]*REACH[current.plants]
	# Instances were scattered in random order, so a shorter list thins the patch evenly.
	var share:float=DENSITY[current.plants]
	batch.multimesh.visible_instance_count=ceili(batch.multimesh.instance_count*share) if share<1. else -1
	if plant[1]:batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if current.shadows>=FLOWER_SHADOWS else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## Register sparks that fade softly against whatever they drift into.
static func motes(sparks:CPUParticles3D)->void:
	sparks.add_to_group(MOTES)
	if sparks.is_inside_tree():_soften(sparks)
	else:sparks.tree_entered.connect(_soften.bind(sparks),CONNECT_ONE_SHOT)

static func _soften(sparks:CPUParticles3D)->void:
	# The fade reads the depth buffer. On Apple's OpenGL driver Godot cannot copy that
	# buffer while the 3D view is scaled, and logs a warning on every frame.
	var scaled:=sparks.get_window().scaling_3d_scale<1.
	(sparks.mesh.surface_get_material(0) as StandardMaterial3D).proximity_fade_enabled=not (scaled and OS.get_name()=="macOS")
