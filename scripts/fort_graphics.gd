class_name FortGraphics
extends RefCounted

## Fort 54: what this machine draws. Nothing here touches the game itself, so a crew can mix
## settings freely. A preset is chosen from the graphics card the first time the game runs.
const SECTION:="graphics"
const PRESETS:=["Low","Medium","High","Ultra"]
const TABLE:={
	"Low":{"scale":.67,"shadows":0,"grass":0,"ground":0,"aa":0},
	"Medium":{"scale":1.0,"shadows":1,"grass":1,"ground":0,"aa":0},
	"High":{"scale":1.0,"shadows":2,"grass":2,"ground":1,"aa":1},
	"Ultra":{"scale":1.0,"shadows":4,"grass":3,"ground":1,"aa":2},
}
## A Mac's screen has up to four times the pixels its graphics cores are sized for, so there the
## lighter presets hold the 3D view to a number of pixels instead of a share of the window.
const MAC_SCALE:={"Low":720.0,"Medium":900.0}
## Up to 1 the 3D view is that share of the window. Above, it is at most a 16:9 picture that tall.
const CHOICES:={
	"scale":[["720p",720.0],["900p",900.0],["1080p",1080.0],["1440p",1440.0],["50%",.5],["67%",.67],["80%",.8],["100%",1.0]],
	"shadows":[["Off",0],["Near",1],["Standard",2],["Far",3],["Farthest",4]],
	"grass":[["Sparse",0],["Medium",1],["Full",2],["Far",3]],
	"ground":[["Simple",0],["Detailed",1]],
	"aa":[["Off",0],["2x",1],["4x",2],["8x",3]],
}
## How far flowers, ferns and pebbles reach there for each meadow setting. Measured on an A18 Pro:
## 44 instead of 64 on Medium is worth 3 ms a frame, and only the farthest flowers go.
const MAC_PLANTS:=[32.0,44.0,88.0,116.0]
const LIMITS:=[["30",30],["60",60],["120",120],["None",0]]
## Shadow distance, cascades and map size for each shadow setting. With two cascades the second one
## starts further out and stands off surfaces more, or a low sun draws teeth along steps and paving.
const SHADOWS:=[{},{"reach":42.0,"splits":2,"map":2048,"first":.3,"bias":3.0},{"reach":75.0,"splits":2,"map":4096,"first":.2,"bias":3.0},{"reach":110.0,"splits":4,"map":4096,"first":.1,"bias":2.0},{"reach":160.0,"splits":4,"map":8192,"first":.1,"bias":2.0}]
## This renderer adds a sun with shadows on top of the finished picture, which comes out brighter
## than the same sun without them. Turning shadows off must not turn the day grey.
const UNSHADED:=2.2
## Share of the blades drawn, and how far away they fade out.
const GRASS:=[{"share":.34,"reach":46.0,"plants":44.0},{"share":.66,"reach":64.0,"plants":64.0},{"share":1.0,"reach":82.0,"plants":88.0},{"share":1.0,"reach":100.0,"plants":116.0}]

static var values:Dictionary={}
static var preset:=""
static var fullscreen:=false
static var vsync:=true
static var shake:=true
static var limit:=0
static var system:=OS.get_name()
static var limited:=false
static var loaded:=false
static var opened:=false

## Shared memory and few cores: anything named here starts on Low. The OpenGL driver does not say
## whether a card is integrated, so its name has to.
static func suggested(adapter:String)->String:
	var card:=adapter.to_lower()
	for software in ["llvmpipe","swiftshader","microsoft basic","softpipe"]:
		if card.contains(software):return "Low"
	if card.contains("intel"):
		# Arc boards carry a model number (A750, B580); Arc and Iris inside a processor do not.
		var board:=RegEx.create_from_string("arc(\\(tm\\))? (pro )?[ab]\\d{3}")
		if board.search(card)==null:return "Low"
		return "High"
	if card.contains("radeon") or card.contains("amd"):
		var discrete:=RegEx.create_from_string("\\brx ?\\d{3,4}|radeon pro|\\bw[5-9]\\d00|radeon vii|vega (56|64)|\\br9 ")
		return "High" if discrete.search(card) else "Low"
	if card.contains("nvidia") or card.contains("geforce") or card.contains("quadro") or card.contains("rtx"):
		var old:=RegEx.create_from_string("\\bmx ?\\d{3}|\\bgt ?\\d{3,4}\\b|\\b[6-9]\\d0m\\b")
		return "Medium" if old.search(card) else "High"
	# Pro, Max and Ultra chips have at least twice the graphics cores of a plain M or A chip.
	if RegEx.create_from_string("apple m\\d+ (pro|max|ultra)").search(card):return "High"
	return "Medium"

## What a preset means on this computer.
static func recipe(title:String)->Dictionary:
	var mix:Dictionary=TABLE[title].duplicate()
	if system=="macOS" and MAC_SCALE.has(title):mix.scale=MAC_SCALE[title]
	return mix

static func load_preferences()->void:
	if loaded:return
	loaded=true
	var config:=ConfigFile.new()
	config.load(FortHUD.fps_settings_path())
	var saved:Variant=config.get_value(SECTION,"preset","")
	choose(saved if saved is String and TABLE.has(saved) else suggested(RenderingServer.get_video_adapter_name()))
	if saved is String and saved=="Custom":
		preset="Custom"
		for key in CHOICES:
			var value:Variant=config.get_value(SECTION,key,values[key])
			for option in CHOICES[key]:
				if typeof(value) in [TYPE_INT,TYPE_FLOAT] and is_equal_approx(float(value),float(option[1])):values[key]=option[1]
	fullscreen=config.get_value(SECTION,"fullscreen",false)==true
	vsync=config.get_value(SECTION,"vsync",true)!=false
	shake=config.get_value(SECTION,"shake",true)!=false
	var cap:Variant=config.get_value(SECTION,"limit",0)
	for option in LIMITS:
		if cap is int and cap==option[1]:limit=cap

static func choose(title:String)->void:
	preset=title
	values=recipe(title)

static func change(key:String,value:Variant)->void:
	values[key]=value
	preset="Custom"
	for title in PRESETS:
		if recipe(title)==values:preset=title

static func save()->bool:
	var path:=FortHUD.fps_settings_path()
	var config:=ConfigFile.new();config.load(path)
	config.set_value(SECTION,"preset",preset)
	for key in values:config.set_value(SECTION,key,values[key])
	config.set_value(SECTION,"fullscreen",fullscreen)
	config.set_value(SECTION,"vsync",vsync)
	config.set_value(SECTION,"shake",shake)
	config.set_value(SECTION,"limit",limit)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path).get_base_dir())
	return config.save(path)==OK

static func level(key:String)->int:
	load_preferences()
	return int(values[key])

static func apply_window()->void:
	load_preferences()
	if DisplayServer.get_name()=="headless" or "--fort-test" in OS.get_cmdline_user_args():return
	var mode:=DisplayServer.window_get_mode()
	var full:=mode in [DisplayServer.WINDOW_MODE_FULLSCREEN,DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]
	if system=="macOS" and not opened and not full:
		var area:=DisplayServer.screen_get_usable_rect()
		var window:=(Engine.get_main_loop() as SceneTree).root
		window.size=opening_size(DisplayServer.screen_get_scale(),area.size)
		window.position=area.position+(area.size-window.size)/2
	opened=true
	if full!=fullscreen:DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)
	apply_limit()

## Windows are measured in pixels, so on a Retina screen the usual 1280 by 720 would open at half
## its size. The 3D view keeps its own pixel limit, so the larger window costs little.
static func opening_size(density:float,area:Vector2i)->Vector2i:
	var size:=Vector2(1280,720)*maxf(1.0,density)
	if area.x>0 and area.y>0:size*=minf(1.0,minf(area.x*.94/size.x,area.y*.92/size.y))
	return Vector2i(size)

## Only a limit chosen in the game replaces one given on the command line.
static func apply_limit()->void:
	if limit>0 or limited:Engine.max_fps=limit
	limited=limit>0

static func scale_for(size:Vector2,choice:float)->float:
	if choice<=1.0:return choice
	return clampf(sqrt(choice*choice*16.0/9.0/maxf(1.0,size.x*size.y)),.25,1.0)

## 720p is more than Low's usual share of a small window, and the slowest Macs have small screens.
static func view_scale(size:Vector2)->float:
	var scale:=scale_for(size,float(values.scale))
	return minf(scale,TABLE.Low.scale) if preset=="Low" else scale

static func fit(window:Window)->void:
	window.scaling_3d_scale=view_scale(Vector2(window.size))

static func apply(viewport:Viewport,world:FortWorld=null)->void:
	load_preferences()
	if DisplayServer.get_name()=="headless":return
	var window:=viewport as Window
	if window:
		fit(window)
		if not window.has_meta("fitted"):
			window.set_meta("fitted",true);window.size_changed.connect(fit.bind(window))
	viewport.msaa_3d=[Viewport.MSAA_DISABLED,Viewport.MSAA_2X,Viewport.MSAA_4X,Viewport.MSAA_8X][level("aa")]
	viewport.mesh_lod_threshold=[3.0,2.0,1.0,1.0][level("grass")]
	if not is_instance_valid(world):return
	var shade:int=level("shadows")
	world.sun.shadow_enabled=shade>0
	var gain:=1.0 if shade>0 else UNSHADED
	world.sun.light_energy*=gain/float(world.sun.get_meta("gain",1.0))
	world.sun.set_meta("gain",gain)
	if world.environment:world.environment.fog_sun_scatter=FortVista.SUN_HAZE/gain # Haze lit by the sun needs no gain.
	if shade>0:
		var spec:Dictionary=SHADOWS[shade]
		RenderingServer.directional_shadow_atlas_set_size(spec.map,true)
		world.sun.directional_shadow_max_distance=spec.reach
		world.sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if spec.splits==4 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		world.sun.directional_shadow_blend_splits=spec.splits==4
		world.sun.directional_shadow_split_1=spec.first
		world.sun.shadow_normal_bias=spec.bias
	FortGround.set_detail(level("ground")==1)
	for node in world.get_tree().get_nodes_in_group("small_shade"):shade_small(node)
	for node in world.get_tree().get_nodes_in_group("groundcover"):trim(node)
	if FortFoliage.grass_material:FortFoliage.grass_material.set_shader_parameter("reach",float(GRASS[level("grass")].reach))

## Pebbles and knee-high rocks sit in grass: their shadows cost a draw each per cascade and are
## hardly seen, so only the higher settings keep them. Scattered flowers, ferns and stones share a
## few batches, so theirs are cheap enough to start one step earlier.
static func shade_small(node:Node)->void:
	var from:int=2 if node is MultiMeshInstance3D else 3
	(node as GeometryInstance3D).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if level("shadows")>=from else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## Grass blades were placed in random order, so drawing the first part of a tile thins it evenly.
static func trim(node:Node)->void:
	var spec:Dictionary=GRASS[level("grass")]
	var batch:=node as MultiMeshInstance3D
	if batch.has_meta("blades"):
		batch.multimesh.visible_instance_count=-1 if spec.share>=1.0 else roundi(batch.multimesh.instance_count*float(spec.share))
		batch.visibility_range_end=float(spec.reach)+23.0
	else:batch.visibility_range_end=plant_range(float(batch.get_meta("reach",88.0)))

static func plant_range(full:float)->float:
	var step:=level("grass")
	var plants:float=MAC_PLANTS[step] if system=="macOS" else GRASS[step].plants
	return minf(full*maxf(1.0,plants/88.0),plants+16.0)
