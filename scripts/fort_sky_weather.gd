extends RefCounted
## Weather follows the shared day clock. Visibility, enemy range and movement
## are independent of the local presentation of a shower.
var rain:=0.
var flurry:=0.
var cover_clock:=0.
var exposed:=true
var field:MultiMeshInstance3D
var material:ShaderMaterial
var stars:=-1
var score:="day"
var pending:="day"
var transition:=0.
var strength:=0.

func make_field(w:FortWorld)->void:
	var grid:=MultiMesh.new()
	grid.transform_format=MultiMesh.TRANSFORM_3D
	grid.use_custom_data=true
	grid.mesh=QuadMesh.new()
	grid.instance_count=2250
	var rng:=RandomNumberGenerator.new();rng.seed=44044
	for n in grid.instance_count:
		grid.set_instance_transform(n,Transform3D.IDENTITY)
		grid.set_instance_custom_data(n,Color(rng.randf(),rng.randf(),rng.randf(),1.))
	field=MultiMeshInstance3D.new()
	field.multimesh=grid
	field.name="Weather"
	field.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	field.custom_aabb=AABB(Vector3(-17,-6,-17),Vector3(34,20,34))
	material=ShaderMaterial.new();material.shader=preload("res://assets/shaders/sky_weather.gdshader")
	field.material_override=material;w.add_child(field)

func region(w:FortWorld,at:Vector3,r:float)->String:
	if r<73.:return "march"
	if r<153.:return "elder" if at.x<0. else "iron"
	if r<243.:return "storm" if at.z<0. else "rime"
	return w.expedition.rare(clampi(1+int((r-243.)/80.),1,5))

func travel_music(key:String,dt:float)->void:
	var next:="day"
	match key:
		"elder","bloom","resin":next="canopy"
		"storm","spore":next="veil"
		"rime","frost":next="drift"
		"iron","cinder":next="caldera"
	if next!=pending:transition=0.;pending=next
	transition+=dt
	if transition>5.5:score=pending

func update(w:FortWorld,dt:float,t:float)->void:
	if DisplayServer.get_name()=="headless" or not w.local_player():return
	var at:=w.local_player().position
	var key:=region(w,at,Vector2(at.x,at.z).length())
	travel_music(key,dt)
	cover_clock-=dt
	if cover_clock<=0.:
		cover_clock=.26
		exposed=FortHearthGrowth.sky_open(w,at)
		if is_instance_valid(w.expedition.realms.weather):w.expedition.realms.weather.visible=exposed
	var phase:=fposmod(t+float((w.expedition.seed_value%7+w.wave*3)%7)*.11,1.)
	var front:=smoothstep(.1,.28,phase)*(1.-smoothstep(.45,.66,phase))
	var downpour:=0.
	if key=="storm":downpour=.55+.45*front
	elif key=="elder":downpour=.17+.63*front
	elif key in ["bloom","march"] and w.wave%3==1:downpour=.67*front
	var snow:=0.
	if key in ["rime","frost"]:snow=.46+front*.52
	if w.is_night:downpour*=.44;snow*=.65
	rain=move_toward(rain,downpour,dt*.21)
	flurry=move_toward(flurry,snow,dt*.21)
	strength=move_toward(strength,1. if exposed else 0.,dt*3.)
	var amount:=maxf(rain,flurry)
	if amount>.005 and not field:make_field(w)
	if field:
		field.visible=amount*strength>.005
		if field.visible:
			field.position=at
			material.set_shader_parameter("observer",at)
			material.set_shader_parameter("rain",rain*strength)
			material.set_shader_parameter("flurry",flurry*strength)
	if FortGround.material:
		FortGround.material.set_shader_parameter("weather",Vector2(rain,flurry))
	if FortVista.sky:
		FortVista.sky.set_shader_parameter("cloud_cover",.5+.44*rain+.18*flurry)
		FortVista.sky.set_shader_parameter("overcast",rain)
		var charted:=w.expedition.tales.count()
		if stars!=charted:
			stars=charted
			FortVista.sky.set_shader_parameter("voyages",stars)
		var shower:=w.is_night and (w.wave%4==2 or stars==10)
		FortVista.sky.set_shader_parameter("shower",shower)
