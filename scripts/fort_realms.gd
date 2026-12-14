extends RefCounted
## Roadside wonders. The shuffled material, not the ring number, identifies each culture.
const NAMES:={"resin":"Suncomb Sanctuary","spore":"The Choir of Caps","cinder":"Ember Caldera","frost":"The Sapphire Crown","bloom":"The Rose Arcade"}
const SKY:={"resin":["#36749e","#ffe09a","#ffcd7a"],"spore":["#322b70","#bb87db","#7b76b5"],"cinder":["#4c354f","#ff9855","#cc7050"],"frost":["#284fb4","#b6fafb","#ace4f4"],"bloom":["#5081b3","#ffe1ee","#efb4c1"]}
const PETALS:={"resin":"#ffcd45","spore":"#62ffe1","cinder":"#ff6928","frost":"#eefbff","bloom":"#ff8faf"}
var marks:Dictionary={}
var shrines:Array[Dictionary]=[]
var weather:CPUParticles3D
var last_region:=""
var atmosphere:=0.
var weather_key:=""

static func asset(rare:String,shape:String)->String:return "kiln_"+rare+"_"+shape

static func ore(kind:String)->Node3D:
	var key:=asset(kind,"ore")
	var model:=FortArt.asset(key)
	if not model:
		model=FortArt.asset("crystal_vein")
		FortArt.tint(model,GameData.resource_color(kind))
		return model
	var hull:=CylinderShape3D.new()
	hull.radius=.79;hull.height=1.29
	Visuals.add_static_collision(model,hull,Vector3.UP*.645).name="SolidGeometry"
	return model

# Search a short section along each road. The same 2D exclusions apply on every peer.
static func locate(w:FortWorld,level:int,side:int)->Vector3:
	var distance:=243.+(level-4)*80.+37.
	var yaw:=side*PI*.5
	var best:=Vector3.ZERO
	var best_clearance:=-INF
	for offset in [0.,9.,-9.,16.,-16.,24.,-24.]:
		for lateral in [9.,-9.,14.,-14.]:
			var pos:=Vector3(lateral,0,-distance-offset).rotated(Vector3.UP,yaw)
			if FortEncounters.reserved(pos,level,w.expedition.seed_value):continue
			var free:=9.
			for r in w.resource_nodes.values():
				var at:Vector3=r.node.get_meta("ground_origin",r.node.position)
				if absf(at.x-pos.x)<10 and absf(at.z-pos.z)<10:free=minf(free,FortGround.flat(at,pos)-.8)
			for obstacle in w.scenery_keepouts:
				free=minf(free,FortGround.flat(obstacle.pos,pos)-float(obstacle.radius))
			if free>best_clearance:
				best_clearance=free
				best=pos
			if free>=5.2:return pos
	return best if best_clearance>=2.9 else Vector3.ZERO

func populate(w:FortWorld,grove:Node3D,level:int,rare:String)->void:
	for side in 4:
		var at:=locate(w,level,side)
		if at==Vector3.ZERO:continue
		var node:=Node3D.new()
		node.name="Wonder%d"%side
		grove.add_child(node);node.position=at;FortGround.ground(node)
		var toward:=at.normalized()
		node.rotation.y=atan2(-toward.x,-toward.z)
		var model:=FortArt.asset(asset(rare,"wonder"))
		if model:node.add_child(model)
		var base:=CylinderShape3D.new();base.radius=2.5;base.height=5.6
		Visuals.add_static_collision(node,base,Vector3.UP*2.8)
		w.scenery_keepouts.append({"node":node,"pos":at,"radius":2.55,"clearable":false})
		var label:=Visuals.label_3d("",Color(PETALS[rare]),5.7)
		label.font_size=30;label.pixel_size=.011;label.visibility_range_end=34
		label.outline_size=7
		node.add_child(label)
		shrines.append({"rare":rare,"node":node,"label":label,"tier":level})
		refresh(shrines.back())
	if DisplayServer.get_name()=="headless":return
	var rng:=RandomNumberGenerator.new()
	rng.seed=w.expedition.seed_value+level*271
	# Separate clusters keep their native instanced drawing and short draw distance.
	var inner:=243.+80.*(level-4)
	for group in 16:
		var sprouts:Array[Transform3D]=[]
		var splinters:Array[Transform3D]=[]
		for patch in 60:
			var angle:float=(group+rng.randf())*TAU/16.
			var origin:=Vector3(sin(angle),0,cos(angle))*rng.randf_range(inner+5.,inner+75.)
			if minf(absf(origin.x),absf(origin.z))<7. or FortEncounters.reserved(origin,level,w.expedition.seed_value):continue
			for i in rng.randi_range(2,5):
				var pos:=origin+Vector3(rng.randf_range(-3.,3.),0,rng.randf_range(-3.,3.))
				var size:=rng.randf_range(.32,.84) if i else rng.randf_range(.64,1.33)
				var pose:=Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*size),pos)
				if i==0 and patch%2==0:splinters.append(pose)
				else:sprouts.append(pose)
		flora_batch(grove,rare,"tuft",sprouts,104.)
		flora_batch(grove,rare,"shard",splinters,154.)

# Only local decoration is culled at this range. A 1/16-ring sector can be
# over 230 m wide, placing its centre too far away even for a nearby tuft.
static func flora_batch(grove:Node3D,rare:String,shape:String,poses:Array[Transform3D],reach:float)->void:
	var key:=asset(rare,shape)
	if not ResourceLoader.exists("res://assets/models/fort/"+key+".glb"):return
	var tiles:Dictionary={}
	for pose in poses:
		var p:=pose.origin
		var center:=Vector3(floorf(p.x/64.)*64.+32.,0.,floorf(p.z/64.)*64.+32.)
		if not tiles.has(center):
			var group:Array[Transform3D]=[]
			tiles[center]=group
		pose.origin-=center
		tiles[center].append(pose)
	for center in tiles:
		var patch:=Node3D.new()
		patch.position=center
		grove.add_child(patch)
		for batch in FortLandscape.instance_asset(patch,key,tiles[center],46.):
			batch.material_override=FortArt.kiln_buildings
			batch.visibility_range_end=reach
			batch.visibility_range_end_margin=8.
			batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func refresh(s:Dictionary)->void:
	s.label.text=str(NAMES[s.rare]).to_upper()+("   ◆   BOUND" if marks.has(s.rare) else "   /   E   BIND")

func read_marks(data:Dictionary)->void:
	for key in data.get("wonders",[]):
		if NAMES.has(key):marks[key]=true
	for shrine in shrines:refresh(shrine)

func nearby(pos:Vector3)->Dictionary:
	for s in shrines:
		if s.node.position.distance_squared_to(pos)<36.:return s
	return {}

func claim(w:FortWorld,id:int)->bool:
	if not w.multiplayer.is_server() or not w.players.has(id):return false
	var p:FortPlayer=w.players[id]
	var s:=nearby(p.position)
	if s.is_empty() or p.health<=0 or s.tier>w.hearth_level or marks.has(s.rare):return false
	var kind:String=s.rare
	marks[kind]=true
	w.expedition.event_revision+=1
	w.shared[kind]=int(w.shared.get(kind,0))+5
	for site in shrines:refresh(site)
	w.broadcast("recv_fx",[s.node.position+Vector3.UP*3.,Color(PETALS[kind]),"BOUND","deposit"])
	w.broadcast("recv_full",[w.full_state()])
	w.broadcast("recv_notice",["%s   /   +5 %s shared   ·   Build its relic in B / GUILD"%[NAMES[kind],GameData.resource_name(kind)]])
	return true

func climate(w:FortWorld,delta:float,blend:float,edge:float)->void:
	var p:=w.local_player()
	var radius:=Vector2(p.position.x,p.position.z).length() if p else 0.
	var key:=""
	if radius>237 and w.hearth_level>=4:
		key=w.expedition.biome(clampi(4+floori((radius-243.)/80.),4,w.hearth_level)).rare
	if key!=last_region and atmosphere<.035:
		last_region=key
		if key!="":w.show_toast("%s    ·    Follow a road to %s"%[w.expedition.biome(w.expedition.rare_rank(key)+3).name,NAMES[key]])
	var weight:float=smoothstep(237.,253.,radius) if key==last_region else 0.
	atmosphere=lerpf(atmosphere,weight,clampf(delta*2.45,0,1))
	if p and last_region!=weather_key:
		if is_instance_valid(weather):weather.queue_free();weather=null
		weather_key=last_region
		if weather_key!="" and DisplayServer.get_name()!="headless":spawn_weather(w,p)
	if is_instance_valid(weather) and p:weather.global_position=p.position+Vector3.UP*(.15 if weather_key in ["cinder","spore"] else 9.)
	# Keep the established long-distance haze. Let a low bank of mist burn off at sunrise.
	w.environment.fog_density=.00138+.00225*atmosphere
	var dawn:=0. if w.is_night else smoothstep(.82,.995,w.phase_time/w.day_length())
	w.environment.fog_height=2.45
	w.environment.fog_height_density=.017*dawn
	if last_region=="" or not FortVista.sky:return
	var shade:Array=SKY[last_region]
	var amount:=atmosphere*(.25 if w.is_night else .70-.25*edge)
	var fog_target:=Color(shade[2])
	if w.is_night:fog_target=fog_target.darkened(.48)
	var rate:=clampf(blend*amount*2.5,0,1)
	w.environment.fog_light_color=w.environment.fog_light_color.lerp(fog_target,rate)
	w.environment.ambient_light_color=w.environment.ambient_light_color.lerp(fog_target,rate*.51)
	for field in ["top_color","horizon_color"]:
		var previous:Color=FortVista.sky.get_shader_parameter(field)
		var goal:=Color(shade[0 if field=="top_color" else 1])
		if w.is_night:goal=goal.darkened(.7)
		FortVista.sky.set_shader_parameter(field,previous.lerp(goal,rate))

func spawn_weather(w:FortWorld,p:FortPlayer)->void:
	var rising:bool=weather_key in ["cinder","spore"]
	var petals:bool=weather_key in ["bloom","resin"]
	var size:=Vector2(.115,.065) if petals else Vector2.ONE*.055
	weather=FortParticles.emitter("ValleyWeather",230 if not petals else 125,6.,FortParticles.quad(size))
	weather.one_shot=false;weather.explosiveness=0.;weather.local_coords=false
	weather.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
	weather.emission_box_extents=Vector3(13,2.2,13)
	weather.direction=Vector3(.46,1 if rising else -1,.17)
	weather.spread=27.;weather.initial_velocity_min=1.35;weather.initial_velocity_max=2.52
	weather.gravity=Vector3(.05,.16 if rising else -.19,0)
	weather.angular_velocity_min=-95;weather.angular_velocity_max=115
	weather.scale_amount_curve=FortParticles.curve([.15,1.,.8,.1])
	var tint:=Color(PETALS[weather_key])
	weather.color_ramp=FortParticles.ramp([Color(tint,0),Color(tint,.93),Color(tint,.7),Color(tint,0)])
	weather.position=p.position+Vector3.UP*(.15 if rising else 9.)
	weather.preprocess=3.
	w.add_child(weather);weather.emitting=true

func direction(pos:Vector3,region:Dictionary)->String:
	var key:String=region.rare
	if marks.has(key):return "%s   ·   %d / 5 wonders bound"%[region.name,marks.size()]
	var nearest:=Vector3.INF
	for s in shrines:
		if s.rare!=key:continue
		var offset:Vector3=s.node.position-pos
		if offset.length_squared()<nearest.length_squared():nearest=offset
	if not nearest.is_finite():return str(region.name)
	var compass:=posmod(roundi(atan2(nearest.x,-nearest.z)*4./PI),8)
	return "%s   ·   %s  %s  %dm"%[region.name,NAMES[key],["N","NE","E","SE","S","SW","W","NW"][compass],roundi(nearest.length())]
