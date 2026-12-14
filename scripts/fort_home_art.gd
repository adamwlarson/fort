extends RefCounted
## Furniture stands on the XZ plane, facing +Z. Dimensions also serve the
## placement ghost and host collision code, including on a headless host.
const DIMENSIONS := {
	"Bench":Vector3(2.2,1.9,1.2),"Smithy":Vector3(2.25,1.66,1.34),
	"Smelter":Vector3(1.84,2.46,1.65),"Tannery":Vector3(2.18,2.,1.14),
	"Enchanter":Vector3(1.85,2.,1.34),"Alchemy":Vector3(2.24,2.03,1.23),
	"Jeweler":Vector3(2.1,1.85,1.22),"Saddlery":Vector3(2.22,1.92,1.3),
	"Bed":Vector3(2.2,2.85,3.1), "Chair":Vector3(.84,1.47,.86),
	"Table":Vector3(2.8,1.26,1.38), "Chest":Vector3(1.54,1.08,.86),
	"Rug":Vector3(3.5,.035,2.5), "Painting":Vector3(2.5,2.5,.26),
	"Fireplace":Vector3(2.5,3.45,1.2), "Trophy":Vector3(1.65,2.15,.92),
	"Bar":Vector3(3.6,2.95,2.05), "Games":Vector3(1.84,1.09,1.84),
	"Stable":Vector3(3.7,3.8,3.35), "Planter":Vector3(2.38,.46,1.32),
	"Keg":Vector3(1.4,1.72,1.47), "Banner":Vector3(1.27,2.6,.61),
	"Lute":Vector3(1.08,1.8,.78)
}

static var cache:Dictionary={}
static var paint:ShaderMaterial
static var ember:QuadMesh

# The counter is static. Only this small mesh animates, without a script
# updating every frame on each off-screen bar or an RPC for every gesture.
class Taproom:
	extends Node3D
	var tapster:ShaderMaterial
	var greeting:Tween
	var salute:=0.:
		set(value):
			salute=value
			tapster.set_shader_parameter("salute",value)

	func toast()->void:
		if not is_inside_tree() or not tapster:return
		if greeting:greeting.kill()
		greeting=create_tween().set_trans(Tween.TRANS_SINE)
		greeting.tween_property(self,"salute",1.,.34)
		greeting.tween_interval(.66)
		greeting.tween_property(self,"salute",0.,.47)

static func size(kind:String)->Vector3:
	return DIMENSIONS.get(kind,Vector3.ZERO)

static func make(kind:String,variant:int=0,rank:int=1)->Node3D:
	if kind in FortSmith.C.STATIONS:return FortSmith.Wear.station(kind,variant,rank)
	var root:Node3D=Taproom.new() if kind=="Bar" else Node3D.new()
	root.name=kind
	if not DIMENSIONS.has(kind):return root
	var style:=posmod(variant,3)
	var key:=kind+str(style)
	if not cache.has(key):
		if not paint:
			paint=ShaderMaterial.new()
			paint.shader=preload("res://assets/shaders/kiln.gdshader")
			paint.set_shader_parameter("building",1.)
		var kit:=Atelier.new(style)
		cache[key]=kit.cast_piece(kind,paint)
	var display:=MeshInstance3D.new()
	display.name="Joinery"
	display.mesh=cache[key]
	display.visibility_range_end=90 if kind in ["Stable","Bar","Fireplace","Bed"] else 54
	if kind=="Rug":display.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(display)
	if kind=="Bar":
		var tavern:=root as Taproom
		var keeper:=MeshInstance3D.new()
		keeper.name="Innkeeper"
		tavern.tapster=ShaderMaterial.new()
		tavern.tapster.shader=preload("res://scripts/fort_home_art_keeper.gdshader")
		keeper.material_override=tavern.tapster
		if not cache.has("Brewer"+str(style)):
			var dwarf:=Atelier.new(style)
			dwarf.brewer()
			cache["Brewer"+str(style)]=dwarf.bake(paint)
		keeper.mesh=cache["Brewer"+str(style)]
		keeper.extra_cull_margin=.4
		keeper.visibility_range_end=43
		keeper.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tavern.add_child(keeper)
	elif kind=="Fireplace":
		var fire:=Node3D.new()
		fire.name="Hearth"
		root.add_child(fire)
		if not ember:
			ember=QuadMesh.new()
			ember.size=Vector2(1.428,1.166)
			var material:=ShaderMaterial.new()
			material.shader=preload("res://assets/shaders/hearth_flame.gdshader")
			ember.material=material
		var flame:=MeshInstance3D.new()
		flame.mesh=ember
		flame.position=Vector3(0,.989,.26)
		flame.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		flame.visibility_range_end=39
		fire.add_child(flame)
		var light:=OmniLight3D.new()
		light.name="RoomLight"
		light.position=Vector3(0,1.,.64)
		light.light_color=Color("#ffae59")
		light.light_energy=1.45
		light.omni_range=4.2
		light.distance_fade_enabled=true
		# The opening itself keeps glowing at range. Only illuminate the
		# immediate room while its furnishings are close enough to read.
		light.distance_fade_begin=8
		light.distance_fade_length=4
		fire.add_child(light)
	return root

## Build one indexed, vertex-painted surface per design. No live nodes for
## individual boards, jewels, pressings, stitches or curls of the beard.
class Atelier:
	const OAK:=Color("#874630")
	const WALNUT:=Color("#522e2b")
	const CUT:=Color("#c77d44")
	const CHAR:=Color("#2b1d26")
	const STEEL:=Color("#455069")
	const BRONZE:=Color("#bf6e32")
	const GOLD:=Color("#f4b652")
	const BONE:=Color("#ffe0a0")
	const LINEN:=Color("#ffefc6")
	const STONE:=Color("#768095")
	const BRASS:=.5
	const LIT:=1.
	var style:int
	var motion:=0.
	var stain:Color
	var cloth:Color
	var hem:Color
	var gem:Color
	var v:=PackedVector3Array()
	var n:=PackedVector3Array()
	var c:=PackedColorArray()
	var uv:=PackedVector2Array()
	var idx:=PackedInt32Array()

	func _init(which:int)->void:
		style=which
		cloth=[Color("#a52c3d"),Color("#116e74"),Color("#4d428d")][style]
		hem=[Color("#e35e3f"),Color("#49b99d"),Color("#b963a2")][style]
		gem=[Color("#ffd769"),Color("#83ffe1"),Color("#ffb6e5")][style]
		stain=[Color.WHITE,Color("#497e77"),Color("#624464")][style]

	func cast_piece(kind:String,material:Material)->ArrayMesh:
		match kind:
			"Bed":bed()
			"Chair":chair()
			"Chest":chest()
			"Table":table()
			"Games":games()
			"Rug":rug()
			"Painting":painting()
			"Banner":banner()
			"Fireplace":fireplace()
			"Trophy":trophy()
			"Keg":keg()
			"Bar":bar()
			"Stable":stable()
			"Planter":planter()
			"Lute":lute()
		return bake(material)

	func bake(material:Material)->ArrayMesh:
		var arrays:=[]
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX]=v
		arrays[Mesh.ARRAY_NORMAL]=n
		arrays[Mesh.ARRAY_COLOR]=c
		arrays[Mesh.ARRAY_TEX_UV]=uv
		arrays[Mesh.ARRAY_INDEX]=idx
		var mesh:=ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		mesh.surface_set_material(0,material)
		return mesh

	# Author faces counter-clockwise; Godot's front triangles wind clockwise.
	func face(a:Vector3,b:Vector3,d:Vector3,e:Vector3,tint:Color,m:=0.)->void:
		var normal:=(b-a).cross(e-a).normalized()
		if style and (tint==OAK or tint==WALNUT or tint==CUT):
			tint=tint.lerp(stain,.27 if style==1 else .49)
		var linear:=tint.srgb_to_linear()
		var base:=v.size()
		var count:=3 if e==d else 4
		var finish:=Vector2(m,motion)
		for i in count:
			n.append(normal)
			c.append(linear)
			uv.append(finish)
		v.append(a);v.append(b);v.append(d)
		idx.append(base);idx.append(base+2);idx.append(base+1)
		if count==4:
			v.append(e)
			idx.append(base);idx.append(base+3);idx.append(base+2)

	func box(at:Vector3,span:Vector3,tint:Color,m:=0.,basis:=Basis.IDENTITY)->void:
		var x:=basis.x*span.x*.5
		var y:=basis.y*span.y*.5
		var z:=basis.z*span.z*.5
		var a:=at-x-y-z;var b:=at+x-y-z;var d:=at+x-y+z;var e:=at-x-y+z
		var u:=y*2.
		face(a,a+u,b+u,b,tint,m)
		face(b,b+u,d+u,d,tint,m)
		face(d,d+u,e+u,e,tint,m)
		face(e,e+u,a+u,a,tint,m)
		face(a+u,e+u,d+u,b+u,tint.lightened(.055),m)
		face(a,b,d,e,tint.darkened(.22),m)

	func beam(a:Vector3,b:Vector3,width:float,tint:Color,m:=0.,depth:=-1.)->void:
		box((a+b)*.5,Vector3(width,a.distance_to(b),width if depth<0 else depth),tint,m,Basis(Quaternion(Vector3.UP,a.direction_to(b))))

	# Each row of a turning is (height, radius X, radius Z). A variable
	# cross-section gives cauldrons, faceted pillows, finials and turned feet.
	func turn(at:Vector3,rings:Array,tint:Color,m:=0.,sides:=10,basis:=Basis.IDENTITY)->void:
		var prev:=PackedVector3Array()
		for row in rings.size():
			var profile:Vector3=rings[row]
			var origin:=at+basis.y*profile.x
			var loop:=PackedVector3Array()
			for i in sides:
				var angle:=TAU*(float(i)+.5)/sides
				loop.append(origin+basis.x*(cos(angle)*profile.y)+basis.z*(sin(angle)*profile.z))
			for i in sides:
				var j:=(i+1)%sides
				if row==0:face(origin,loop[i],loop[j],loop[j],tint.darkened(.17),m)
				else:face(prev[i],loop[i],loop[j],prev[j],tint,m)
				if row==rings.size()-1:face(origin,loop[j],loop[i],loop[i],tint.lightened(.08),m)
			prev=loop

	func rod(a:Vector3,b:Vector3,low:float,high:float,tint:Color,m:=0.,sides:=8)->void:
		turn(a,[Vector3(0,low,low),Vector3(a.distance_to(b),high,high)],tint,m,sides,Basis(Quaternion(Vector3.UP,a.direction_to(b))))

	func orb(at:Vector3,r:Vector3,tint:Color,m:=0.,sides:=8,basis:=Basis.IDENTITY)->void:
		turn(at,[Vector3(-.97*r.y,.24*r.x,.24*r.z),Vector3(-.6*r.y,.85*r.x,.85*r.z),
			Vector3(0,r.x,r.z),Vector3(.7*r.y,.77*r.x,.77*r.z),Vector3(.97*r.y,.24*r.x,.24*r.z)],tint,m,sides,basis)

	func disc(at:Vector3,r:float,tint:Color,m:=0.,sides:=8,half_depth:=.016)->void:
		rod(at-Vector3.BACK*half_depth,at+Vector3.BACK*half_depth,r,r*.91,tint,m,sides)

	func jewel(at:Vector3,r:float)->void:
		box(at,Vector3(r*1.42,r*1.42,r*.4),GOLD,BRASS,Basis(Vector3.BACK,PI/4))
		orb(at+Vector3.BACK*r*.26,Vector3(.5,.66,.37)*r,gem,LIT,6)

	func post(x:float,z:float,h:float,w:float)->void:
		box(Vector3(x,h*.5,z),Vector3(w,h-.008,w),WALNUT)
		box(Vector3(x,h*.5,z+w*.48),Vector3(.62*w,h*.83,.09*w),OAK)
		for y in [w*.46,h-w*.46]:
			box(Vector3(x,y,z),Vector3(w*1.22,w*.92,w*1.22),CUT)
			box(Vector3(x,y,z),Vector3(w*1.25,w*.47,w*1.25),BRONZE,BRASS)

	func mug(at:Vector3,scale:=1.)->void:
		turn(at,[Vector3(0,.087,.087)*scale,Vector3(.17,.101,.101)*scale],CUT,0.,8)
		for y in [.028,.155]:
			var start:Vector3=at+Vector3.UP*y*scale
			rod(start,start+Vector3.UP*.024*scale,.102*scale,.102*scale,STEEL,BRASS)
		orb(at+Vector3.UP*.188*scale,Vector3(.11,.037,.11)*scale,LINEN,0.,7)
		var rim:=at+Vector3(.126,.09,0)*scale
		box(rim,Vector3(.042,.129,.038)*scale,BRONZE,BRASS)
		for s in [-1,1]:box(rim+Vector3(-.024,.055*s,0)*scale,Vector3(.082,.027,.035)*scale,GOLD,BRASS)

	func bed()->void:
		box(Vector3(0,.35,0),Vector3(2.02,.36,2.93),WALNUT)
		box(Vector3(0,.48,0),Vector3(2.06,.096,2.97),CUT)
		box(Vector3(0,.6,0),Vector3(1.96,.22,2.79),BONE)
		# Leave the canopy open to the overhead camera and the sleeper.
		for s in [-1,1]:
			box(Vector3(0,2.56,s*1.437),Vector3(2.04,.17,.115),OAK)
			box(Vector3(0,2.53,s*1.437),Vector3(2.074,.051,.134),GOLD,BRASS)
			box(Vector3(.977*s,2.56,0),Vector3(.13,.17,2.9),OAK)
			box(Vector3(.977*s,2.53,0),Vector3(.157,.051,2.9),GOLD,BRASS)
			for t in [-1,1]:
				var x:float=s*.978
				var z:float=t*1.437
				post(x,z,2.68,.166)
				orb(Vector3(x,2.756,z),Vector3(.084,.092,.084),GOLD,BRASS)
				turn(Vector3(x*.926,0,z*.78),[Vector3(.56,.142,.316),Vector3(1.41,.082,.116),Vector3(2.47,.163,.395)],cloth,0.,8)
				turn(Vector3(x*.926,0,z*.78),[Vector3(1.31,.095,.163),Vector3(1.439,.095,.152)],GOLD,BRASS,8)
				beam(Vector3(x,1.45,z*.78),Vector3(x,2.466,z*.515),.03,hem)
			for j in 8:
				var a:=Vector3(1.019*s,2.57,-1.41+j*.3525)
				var b:=a+Vector3.BACK*.3525
				var d:=b-Vector3.UP*(.55-.248*sin(PI*(j+1)/8.))
				var e:=a-Vector3.UP*(.55-.248*sin(PI*j/8.))
				face(a,b,d,e,cloth.lightened(.026*(j%2)))
				beam(d,e,.032,BONE)
		for i in 5:
			var x:float=(i-2)*.35
			var h:=1.24+.24*(1-absf(x))
			box(Vector3(x,h*.5+.11,-1.383),Vector3(.342,h-.22,.118),OAK.lightened(.04*(i%2)))
			box(Vector3(x,h,-1.383),Vector3(.35,.068,.154),CUT)
		jewel(Vector3(0,1.221,-1.295),.166)
		for s in [-1,1]:
			orb(Vector3(s*.423,.773,-.865),Vector3(.499,.158,.411),LINEN,0.,10,Basis(Vector3.RIGHT,.13))
			box(Vector3(s*.705,.914,-.839),Vector3(.054,.016,.366),hem)
		box(Vector3(0,.72,.464),Vector3(1.959,.236,1.854),cloth)
		box(Vector3(0,.789,-.34),Vector3(1.986,.135,.246),hem)
		box(Vector3(0,.77,.926),Vector3(1.99,.144,.522),hem)
		for z in [.688,1.143]:
			box(Vector3(0,.814,z),Vector3(2.016,.066,.045),GOLD)
		for i in 7:
			box(Vector3(.248*(i-3),.847,.926),Vector3(.124,.009,.124),LINEN if i%2 else cloth,0.,Basis(Vector3.UP,PI/4))
		box(Vector3(0,.512,1.435),Vector3(1.965,.464,.112),OAK)
		box(Vector3(0,.738,1.435),Vector3(1.981,.072,.148),CUT)
		for s in [-1,1]:
			box(Vector3(.489*s,.519,1.497),Vector3(.664,.235,.031),WALNUT)
			box(Vector3(.489*s,.519,1.513),Vector3(.607,.178,.024),cloth)
			for i in 3:
				box(Vector3((.311+i*.179)*s,.519,1.528),Vector3(.068,.068,.022),GOLD,BRASS,Basis(Vector3.BACK,PI/4))
		jewel(Vector3(0,.527,1.472),.12)

	func chair()->void:
		for s in [-1,1]:
			post(s*.315,-.32,1.304,.112)
			post(s*.315,.315,.456,.112)
			beam(Vector3(s*.315,.2,-.32),Vector3(s*.315,.2,.315),.064,CUT)
		box(Vector3(0,.398,0),Vector3(.837,.094,.83),OAK)
		box(Vector3(0,.456,.04),Vector3(.795,.046,.742),GOLD,BRASS)
		box(Vector3(0,.51,.06),Vector3(.782,.08,.714),cloth)
		box(Vector3(0,.952,-.334),Vector3(.566,.667,.119),OAK)
		box(Vector3(0,.971,-.264),Vector3(.45,.514,.073),cloth)
		for s in [-1,1]:
			beam(Vector3(.36*s,1.255,-.317),Vector3(0,1.414,-.317),.1,CUT,0.,.155)
			disc(Vector3(.315*s,1.31,-.242),.042,GOLD,BRASS)
		jewel(Vector3(0,1.145,-.214),.097)

	func chest()->void:
		for s in [-1,1]:
			for t in [-1,1]:post(.599*s,.315*t,.19,.127)
		for i in 4:
			box(Vector3(0,.174+i*.128,0),Vector3(1.469,.122,.776),OAK.lightened(.045*i))
		var axle:=Basis(Vector3.BACK,PI/2)
		turn(Vector3(0,.627,0),[Vector3(-.725,.367,.379),Vector3(.725,.367,.379)],CUT,0.,14,axle)
		for x in [-.63,-.39,.39,.63]:
			turn(Vector3(x,.627,0),[Vector3(-.054,.381,.409),Vector3(.054,.381,.409)],STEEL,BRASS,14,axle)
			box(Vector3(x,.357,0),Vector3(.108,.544,.804),STEEL,BRASS)
			turn(Vector3(x,.627,0),[Vector3(-.034,.386,.416),Vector3(.034,.386,.416)],cloth,0.,14,axle)
			box(Vector3(x,.357,0),Vector3(.068,.544,.811),cloth)
			for y in [.244,.535,.731]:
				disc(Vector3(x,y,.408),.027,GOLD,BRASS)
		for y in [.117,.585]:
			box(Vector3(0,y,0),Vector3(1.534,.079,.84),BRONZE,BRASS)
			box(Vector3(0,y+.032,0),Vector3(1.536,.018,.848),GOLD,BRASS)
		box(Vector3(0,.563,.383),Vector3(.277,.278,.071),GOLD,BRASS,Basis(Vector3.BACK,PI/4))
		disc(Vector3(0,.602,.413),.061,CHAR)
		box(Vector3(0,.534,.418),Vector3(.061,.093,.015),CHAR)
		box(Vector3(0,.987,0),Vector3(.35,.051,.201),BRONZE,BRASS)
		box(Vector3(0,1.034,0),Vector3(.22,.068,.083),GOLD,BRASS)

	func table()->void:
		for s in [-1,1]:
			var x:float=s*.981
			box(Vector3(x,.069,0),Vector3(.253,.138,1.131),OAK)
			for t in [-1,1]:
				beam(Vector3(x,.078,t*.44),Vector3(x,.807,-t*.45),.154,CUT,0.,.188)
				box(Vector3(x,.089,t*.447),Vector3(.265,.135,.076),BRONZE,BRASS)
			rod(Vector3(.951*s,.41,0),Vector3(1.16*s,.41,0),.087,.074,GOLD,BRASS)
		box(Vector3(0,.391,0),Vector3(2.098,.143,.154),WALNUT)
		box(Vector3(0,.75,0),Vector3(2.543,.114,1.186),WALNUT)
		for i in 6:
			box(Vector3(0,.84,.227*(i-2.5)),Vector3(2.79,.111,.222),OAK.lightened(.072*(i%3)))
		box(Vector3(0,.904,0),Vector3(2.793,.015,.499),cloth)
		for s in [-1,1]:
			box(Vector3(0,.913,s*.199),Vector3(2.796,.008,.022),GOLD)
			box(Vector3(s*1.392,.726,0),Vector3(.016,.369,.499),cloth)
			box(Vector3(s*1.392,.586,0),Vector3(.016,.044,.505),GOLD)
			mug(Vector3(s*.921,.896,s*.37))
			var candle:=Vector3(s*.928,.919,0)
			rod(candle,candle+Vector3.UP*.044,.112,.086,BRONZE,BRASS)
			rod(candle,candle+Vector3.UP*.22,.047,.047,LINEN)
			orb(candle+Vector3.UP*.272,Vector3(.037,.064,.037),gem,LIT,6)
		turn(Vector3(0,.912,0),[Vector3(0,.264,.2),Vector3(.043,.46,.31),Vector3(.071,.48,.32)],GOLD,BRASS,12)
		for i in 6:
			var p:=Vector3(.312*cos(i*TAU/6),1.049,.164*sin(i*TAU/6))
			orb(p,Vector3(.098,.094,.098),Color("#c93b37") if i%2 else Color("#f2a22f"))
			beam(p,p+Vector3(.023,.131,0),.014,WALNUT)
		orb(Vector3(0,1.11,0),Vector3(.163,.115,.139),Color("#a5bb40"))

	func games()->void:
		turn(Vector3.ZERO,[Vector3(0,.699,.699),Vector3(.096,.691,.691),Vector3(.21,.348,.348),Vector3(.37,.22,.22),Vector3(.681,.234,.234),Vector3(.83,.63,.63)],OAK,0.,8)
		for y in [.272,.651]:rod(Vector3.UP*y,Vector3.UP*(y+.059),.319,.319,GOLD,BRASS)
		turn(Vector3.ZERO,[Vector3(.791,.737,.737),Vector3(.851,.936,.936),Vector3(.946,.936,.936)],WALNUT,0.,12)
		rod(Vector3.UP*.942,Vector3.UP*.971,.934,.915,GOLD,BRASS,12)
		rod(Vector3.UP*.971,Vector3.UP*.98,.832,.832,cloth,0.,12)
		for i in 12:
			var a:=TAU*i/12.
			var center:=Vector3(.747*cos(a),.982,.747*sin(a))
			box(center,Vector3(.041,.004,.041),BONE,0.,Basis(Vector3.UP,-a+PI/4))
		for s in [-1,1]:
			var p:=Vector3(.589*s,.98,.239)
			box(p+Vector3.UP*.018,Vector3(.119,.036,.163),LINEN)
			box(p+Vector3.UP*.039,Vector3(.081,.007,.117),hem)
			var d:=Vector3(s*.65,1.029,-.146)
			box(d,Vector3.ONE*.098,LINEN)
			for f in [-1,1]:box(d+Vector3(f*.02,.05,f*.02),Vector3(.02,.005,.02),CHAR)
			for i in 4:
				var coin:=Vector3(.303*s,.98+.024*i,-.559)
				rod(coin,coin+Vector3.UP*.021,.068,.068,GOLD if i%2 else BRONZE,BRASS)

	func rug()->void:
		box(Vector3(0,.011,0),Vector3(3.252,.018,2.476),cloth.darkened(.36))
		for i in 4:
			var tone:Color=[GOLD,cloth,hem,cloth][i]
			box(Vector3(0,.021+i*.002,0),Vector3(3.16-i*.148,.002,2.38-i*.148),tone)
		for s in [-1,1]:
			for i in 25:
				var z:=.094*(i-12)
				box(Vector3(s*1.676,.016,z),Vector3(.146,.018,.058),BONE if i%2 else GOLD)
			for i in 13:
				box(Vector3((i-6)*.22,.029,s*1.079),Vector3(.093,.001,.093),BONE,0.,Basis(Vector3.UP,PI/4))
			for i in 9:
				box(Vector3(1.469*s,.029,(i-4)*.221),Vector3(.093,.001,.093),BONE,0.,Basis(Vector3.UP,PI/4))
		for j in 4:
			var k:=1.-j*.155
			var y:=.029+j*.001
			face(Vector3(0,y,-.848*k),Vector3(-1.258*k,y,0),Vector3(0,y,.848*k),Vector3(1.258*k,y,0),[GOLD,cloth.darkened(.33),hem,cloth][j])
		for j in 8:
			var dir:=Basis(Vector3.UP,j*PI/4)
			var center:=Vector3(0,.034,0)
			var tip:=center+dir.x*(.433 if j%2==0 else .272)
			var left:=center+dir.z*.091+dir.x*.102
			var right:=center-dir.z*.091+dir.x*.102
			face(center,left,tip,right,LINEN if j%2==0 else GOLD)

	func painting()->void:
		# Layers of cut enamel form a tiny dawn, sea or moonlit valley.
		for s in [-1,1]:
			box(Vector3(s*.82,.9,-.032),Vector3(.087,1.8,.1),WALNUT)
			box(Vector3(s*.82,.044,0),Vector3(.269,.088,.259),BRONZE,BRASS)
		box(Vector3(0,1.656,-.049),Vector3(2.495,1.677,.129),WALNUT)
		box(Vector3(0,1.656,.017),Vector3(2.431,1.612,.057),GOLD,BRASS)
		box(Vector3(0,1.656,.037),Vector3(2.335,1.529,.037),OAK)
		box(Vector3(0,1.656,.056),Vector3(2.259,1.444,.027),BONE)
		var air:Color=[Color("#eb7f47"),Color("#93d7d6"),Color("#474693")][style]
		box(Vector3(0,1.656,.072),Vector3(2.154,1.333,.012),air)
		var sun:float=[.497,-.4,.04][style]
		disc(Vector3(sun,1.998,.082),.219,gem,LIT,18,.002)
		for i in 7:
			var x:float=i*.277-.838
			if absf(x-sun)>.301:box(Vector3(x,2.131-.139*(i%3),.084),Vector3(.212,.028,.006),LINEN)
		for i in 4:
			var height:float=[1.901,2.182,1.746,1.921][i]
			var x:float=[-.815,-.237,.179,.77][i]
			var z:=.091+i*.002
			var l:=Vector3(maxf(x-.467,-1.068),1.462,z)
			var r:=Vector3(minf(x+.492,1.068),1.462,z)
			var peak:=Vector3(x,height,z)
			var mid:=l.lerp(r,.617)
			face(l,mid,peak,peak,STEEL.lightened(.044*i))
			face(mid,r,peak,peak,STEEL.darkened(.08+.042*i))
			var snow:=Vector3.BACK*.001
			face(l.lerp(peak,.644)+snow,r.lerp(peak,.644)+snow,peak+snow,peak+snow,LINEN)
		box(Vector3(0,1.273,.101),Vector3(2.143,.545,.007),Color("#2b6b81"))
		for j in 6:
			box(Vector3(sun+.035*(j%3),1.514-j*.08,.107),Vector3(.31-.03*j,.032,.004),gem)
		for s in [-1,1]:
			var a:=Vector3(1.071*s,1.646,.111)
			var b:=Vector3(1.071*s,.998,.111)
			var edge:=Vector3(.245*s,.998,.111)
			face(a,b,edge,edge,CHAR)
			for i in 3:
				var left:=Vector3((.47+i*.182)*s,1.112+i*.082,.112+i*.003)
				var top:=left+Vector3(.113*s,.46+i*.105,0)
				face(left,left+Vector3(.222*s,0,0),top,top,CHAR)
			for t in [-1,1]:
				box(Vector3(s*1.155,1.657+.737*t,.081),Vector3(.125,.125,.061),GOLD,BRASS,Basis(Vector3.BACK,PI/4))

	func banner()->void:
		post(0,-.087,2.451,.083)
		turn(Vector3.ZERO,[Vector3(0,.316,.316),Vector3(.071,.316,.316),Vector3(.119,.231,.231),Vector3(.21,.167,.167)],STEEL,BRASS,8)
		rod(Vector3(0,.147,0),Vector3(0,.189,0),.218,.201,GOLD,BRASS)
		beam(Vector3(-.589,2.33,0),Vector3(.589,2.33,0),.082,CUT)
		for s in [-1,1]:
			orb(Vector3(.568*s,2.33,0),Vector3.ONE*.072,GOLD,BRASS)
		jewel(Vector3(0,2.445,0),.141)
		for i in 9:
			var x:=.104*(i-4)
			var z:=.074+.014*cos(3.3*i)
			var y:=.468+.57*absf(x)
			box(Vector3(x,(2.238+y)*.5,z),Vector3(.108,2.238-y,.032),hem if i%2 else cloth)
			box(Vector3(x,y,z),Vector3(.106,.072,.044),GOLD)
			if i%2==0:box(Vector3(x,2.281,.042),Vector3(.093,.218,.129),GOLD,BRASS)
		box(Vector3(0,2.2,.097),Vector3(.949,.051,.03),BONE)
		for s in [-1,1]:
			box(Vector3(s*.423,1.463,.091),Vector3(.044,1.536,.041),GOLD)
			beam(Vector3(s*.337,1.244,.124),Vector3(0,.862,.124),.067,BONE)
			beam(Vector3(s*.283,1.97,.124),Vector3(0,1.44,.124),.057,BONE)
		jewel(Vector3(0,1.499,.133),.221)

	func fireplace()->void:
		box(Vector3(0,.104,0),Vector3(2.49,.208,1.196),STEEL)
		box(Vector3(0,.227,0),Vector3(2.396,.061,1.154),STONE)
		box(Vector3(0,1.,-.384),Vector3(2.03,1.493,.314),CHAR)
		for s in [-1,1]:
			for i in 4:
				box(Vector3(s*.907,.429+i*.321,-.058),Vector3(.414+.056*(i%2),.309,.931),STONE.darkened(.151*(i%2)))
			box(Vector3(s*.911,1.433,-.058),Vector3(.541,.153,1.013),CUT)
			box(Vector3(s*.911,1.414,-.058),Vector3(.559,.056,1.045),GOLD,BRASS)
			box(Vector3(s*.911,1.592,-.052),Vector3(.58,.227,.921),STEEL)
			jewel(Vector3(s*.911,.95,.407),.121)
			# Bright cut end-grain and a charred split through each billet.
			var a:=Vector3(-.533,.391,.178+s*.192)
			var b:=Vector3(.533,.391,.178+s*.192)
			rod(a,b,.102,.105,WALNUT,0.,8)
			rod(a+Vector3.UP*.076,b+Vector3.UP*.074,.037,.041,Color("#ff611c"),LIT)
			var log_start:=Vector3(s*.46,.515,-.135)
			var log_end:=Vector3(s*.29,.559,.481)
			rod(log_start,log_end,.093,.109,CHAR)
			disc(log_end,.098,CUT)
			disc(log_end+Vector3.BACK*.004,.051,Color("#ff833f"),LIT)
			for i in 4:
				box(Vector3(s*(.112+.17*i),.368,.5),Vector3(.051,.289,.053),STEEL,BRASS)
		for i in 7:
			var angle:=(i-3)*.329
			var center:=Vector3(sin(angle)*.849,.881+.779*cos(angle),-.044)
			box(center,Vector3(.289,.32,.897),STONE.lightened(.078*(i%3)),0.,Basis(Vector3.BACK,-angle))
		box(Vector3(0,.467,.507),Vector3(1.482,.075,.053),STEEL,BRASS)
		box(Vector3(0,1.846,-.022),Vector3(2.482,.19,1.106),WALNUT)
		box(Vector3(0,1.922,-.022),Vector3(2.493,.089,1.142),CUT)
		jewel(Vector3(0,1.806,.496),.15)
		for j in 6:
			var w:=1.901-minf(j*.242,1.041)
			for s in [-1,1]:
				box(Vector3(s*w*.247,2.071+.217*j,-.241),Vector3(w*.486,.208,.641),STONE.darkened(.087*((j+1)%3)))
		box(Vector3(0,3.342,-.222),Vector3(1.185,.208,.734),STEEL)
		box(Vector3(0,3.371,-.222),Vector3(1.201,.057,.746),GOLD,BRASS)
		disc(Vector3(0,2.396,.118),.388,WALNUT)
		disc(Vector3(0,2.396,.158),.324,BRONZE,BRASS)
		disc(Vector3(0,2.396,.19),.278,cloth)
		jewel(Vector3(0,2.396,.231),.172)

	func trophy()->void:
		turn(Vector3.ZERO,[Vector3(0,.605,.451),Vector3(.116,.601,.451),Vector3(.225,.414,.336),Vector3(.69,.341,.308),Vector3(.81,.495,.392)],WALNUT,0.,8)
		for y in [.113,.762]:
			turn(Vector3.UP*y,[Vector3(0,.52,.417),Vector3(.066,.536,.436)],BRONZE,BRASS,8)
		box(Vector3(0,.454,.316),Vector3(.386,.175,.036),GOLD,BRASS)
		for s in [-1,1]:
			beam(Vector3(.288*s,.735,.208),Vector3(.246*s,.197,.276),.139,cloth,0.,.041)
		for j in 3:
			box(Vector3(0,.421+j*.035,.338),Vector3(.284-.034*j,.014,.009),WALNUT)
		orb(Vector3(0,1.225,-.125),Vector3(.457,.462,.332),OAK)
		orb(Vector3(0,1.492,.012),Vector3(.417,.388,.317),WALNUT)
		for s in [-1,1]:
			var pts:=[Vector3(s*.277,1.639,-.012),Vector3(s*.561,1.635,.036),Vector3(s*.717,1.833,.087),Vector3(s*.656,2.013,.134),Vector3(s*.535,2.146,.158)]
			var radii:=[.166,.134,.094,.054,.004]
			for i in 4:
				rod(pts[i],pts[i+1],radii[i],radii[i+1],BONE.lightened(.093*i))
			rod(pts[0],pts[0].lerp(pts[1],.441),.176,.162,BRONZE,BRASS)
			orb(Vector3(s*.281,1.272,.145),Vector3(.137,.291,.152),CUT,0.,7,Basis(Vector3.BACK,.42*s))
			disc(Vector3(s*.186,1.49,.294),.064,gem,LIT)
			beam(Vector3(s*.085,1.543,.311),Vector3(s*.321,1.616,.23),.089,CUT)
		orb(Vector3(0,1.293,.254),Vector3(.231,.191,.208),BRONZE)
		orb(Vector3(0,1.334,.384),Vector3(.126,.074,.081),CHAR)
		jewel(Vector3(0,1.727,.273),.107)

	func barrel(at:Vector3,scale:float)->void:
		# Cask axis runs toward the customer. The stave belly clears the trestle.
		var axis:=Basis(Vector3.RIGHT,PI/2)
		var rows:=[Vector3(-.537,.421,.421),Vector3(-.419,.482,.482),Vector3(0,.53,.53),Vector3(.419,.482,.482),Vector3(.537,.421,.421)]
		for i in rows.size():rows[i]*=scale
		turn(at,rows,CUT,0.,14,axis)
		for i in 14:
			var a:=TAU*(i+.5)/14.
			var edge:=Vector3(cos(a),sin(a),0)
			for j in 4:
				var p:Vector3=rows[j]
				var q:Vector3=rows[j+1]
				beam(at+edge*p.y+Vector3.BACK*p.x,at+edge*q.y+Vector3.BACK*q.x,.015*scale,WALNUT)
		for z in [-.461,-.189,.189,.461]:
			var r:float=.543 if absf(z)<.21 else .495
			turn(at,[Vector3(z-.039,r,r)*scale,Vector3(z+.039,r,r)*scale],STEEL,BRASS,14,axis)
		for i in 3:
			disc(at+Vector3.BACK*(.537+i*.009)*scale,(.439-.046*i)*scale,[GOLD,WALNUT,OAK][i],BRASS if i==0 else 0.,14)
		var tap:=at+Vector3(0,-.139,.554)*scale
		disc(tap,.123*scale,GOLD,BRASS)
		rod(tap,tap+Vector3.BACK*.174*scale,.066*scale,.05*scale,BRONZE,BRASS)
		rod(tap+Vector3(0,-.082,.155)*scale,tap+Vector3(0,.137,.155)*scale,.039*scale,.023*scale,GOLD,BRASS)
		box(tap+Vector3(0,.137,.155)*scale,Vector3(.21,.063,.065)*scale,cloth)

	func keg()->void:
		for s in [-1,1]:
			for t in [-1,1]:
				beam(Vector3(.596*s,.04,.359*t),Vector3(.204*s,.624,.359*t),.14,OAK)
				box(Vector3(.49*s,.192,.359*t),Vector3(.252,.097,.183),BRONZE,BRASS)
			box(Vector3(0,.299,.359*s),Vector3(.934,.138,.148),WALNUT)
		barrel(Vector3(0,.905,-.095),1.097)
		jewel(Vector3(0,1.18,.526),.106)
		rod(Vector3(0,1.444,-.095),Vector3(0,1.587,-.095),.107,.073,STEEL,BRASS)
		beam(Vector3(-.285,1.577,-.095),Vector3(.285,1.577,-.095),.078,BRONZE,BRASS)
		for s in [-1,1]:orb(Vector3(s*.273,1.577,-.095),Vector3.ONE*.097,gem,LIT)

	func brewer()->void:
		# A wide-cheeked barkeep leaning over the counter, mug in hand.
		var skin:=Color("#ed9d64")
		var beard:Color=[Color("#c05227"),Color("#dcad66"),Color("#a8a4b3")][style]
		orb(Vector3(0,1.113,0),Vector3(.46,.441,.282),cloth)
		motion=1.
		orb(Vector3(0,1.412,0),Vector3(.289,.319,.239),skin)
		for s in [-1,1]:
			orb(Vector3(s*.272,1.436,.038),Vector3(.069,.088,.081),skin)
			motion=0.
			orb(Vector3(s*.361,1.242,.055),Vector3(.176,.162,.175),LINEN)
			motion=3. if s>0 else 0.
			rod(Vector3(s*.399,1.216,.103),Vector3(s*.418,1.179,.348),.125,.096,skin)
			motion=4. if s>0 else 0.
			orb(Vector3(s*.422,1.203,.419),Vector3(.107,.106,.103),skin)
			motion=2.
			disc(Vector3(s*.096,1.464,.214),.031,CHAR)
			motion=1.
			beam(Vector3(.045*s,1.518,.221),Vector3(.168*s,1.546,.183),.047,beard)
			orb(Vector3(.212*s,1.35,.135),Vector3(.105,.133,.113),beard)
			orb(Vector3(.125*s,1.19,.231),Vector3(.142,.194,.132),beard.darkened(.111))
			rod(Vector3(.157*s,1.185,.223),Vector3(.127*s,1.124,.241),.142,.127,BRONZE,BRASS)
			orb(Vector3(.131*s,1.322,.288),Vector3(.152,.082,.085),beard.lightened(.18),0.,8,Basis(Vector3.BACK,-s*.33))
		orb(Vector3(0,1.233,.27),Vector3(.138,.19,.113),beard)
		orb(Vector3(0,1.393,.24),Vector3(.094,.081,.108),Color("#ea8a5a"))
		turn(Vector3.ZERO,[Vector3(1.589,.286,.278),Vector3(1.717,.336,.302),Vector3(1.852,.205,.196),Vector3(1.868,.062,.074)],cloth,0.,10)
		rod(Vector3(0,1.56,0),Vector3(0,1.631,0),.292,.309,hem)
		jewel(Vector3(0,1.616,.291),.082)
		motion=4.
		mug(Vector3(.418,1.182,.562),1.19)
		motion=0.

	func bottle(at:Vector3,tint:Color)->void:
		turn(at,[Vector3(0,.078,.078),Vector3(.196,.077,.077),Vector3(.25,.041,.041),Vector3(.357,.038,.038)],tint,BRASS,7)
		rod(at+Vector3.UP*.059,at+Vector3.UP*.155,.08,.08,BONE)
		rod(at+Vector3.UP*.327,at+Vector3.UP*.384,.046,.046,BRONZE)

	func lantern(at:Vector3)->void:
		turn(at,[Vector3(-.221,.056,.056),Vector3(-.146,.134,.134),Vector3(.117,.122,.122),Vector3(.207,.05,.05)],STEEL,BRASS,6)
		rod(at-Vector3.UP*.119,at+Vector3.UP*.11,.142,.138,Color("#ffbf4f"),LIT,6)
		for s in [-1,1]:
			rod(at+Vector3.UP*.125*s,at+Vector3.UP*(.125*s+.03),.153,.153,GOLD,BRASS,6)
			beam(at+Vector3(.071*s,-.114,.121),at+Vector3(.071*s,.137,.121),.019,STEEL,BRASS)

	func bar()->void:
		box(Vector3(0,.545,.666),Vector3(3.349,1.09,.564),WALNUT)
		box(Vector3(0,.119,.656),Vector3(3.477,.202,.663),CUT)
		for i in 17:
			box(Vector3((i-8)*.193,.614,.967),Vector3(.182,.786,.072),OAK.lightened(.074*(i%3)))
		for i in 5:
			var x:=.802*(i-2)
			box(Vector3(x,.623,.98),Vector3(.114,.917,.089),WALNUT)
			for y in [.253,.919]:box(Vector3(x,y,.98),Vector3(.128,.082,.09),GOLD,BRASS)
		for i in 4:
			var x:=(i-1.5)*.802
			box(Vector3(x,.593,1.006),Vector3(.348,.348,.014),WALNUT,0.,Basis(Vector3.BACK,PI/4))
			box(Vector3(x,.593,1.014),Vector3(.287,.287,.014),cloth,0.,Basis(Vector3.BACK,PI/4))
			box(Vector3(x,.593,1.02),Vector3(.117,.117,.008),GOLD,BRASS,Basis(Vector3.BACK,PI/4))
		for z in [.459,.816]:
			box(Vector3(0,1.117,z),Vector3(3.593,.13,.351),CUT)
		box(Vector3(0,1.029,.673),Vector3(3.536,.072,.691),BRONZE,BRASS)
		box(Vector3(0,1.316,-.936),Vector3(3.279,2.632,.14),WALNUT)
		for i in 15:
			box(Vector3(.195*(i-7),1.472,-.844),Vector3(.184,2.198,.062),OAK.darkened(.07*(i%3)))
		for s in [-1,1]:
			post(s*1.556,-.756,2.73,.241)
			beam(Vector3(s*1.568,1.963,-.674),Vector3(s*.882,2.632,-.674),.133,CUT)
			box(Vector3(s*.956,1.689,-.591),Vector3(.886,.101,.511),CUT)
			barrel(Vector3(s*.956,2.017,-.644),.582)
			beam(Vector3(s*1.452,2.664,-.537),Vector3(s*1.452,2.664,.086),.1,STEEL,BRASS)
			beam(Vector3(s*1.452,2.664,.086),Vector3(s*1.452,2.273,.086),.032,GOLD,BRASS)
			lantern(Vector3(s*1.452,2.117,.086))
			for i in 4:
				bottle(Vector3(s*(.723+i*.185),1.145,-.611),[cloth,Color("#316c62"),Color("#365d94"),BRONZE][i])
		box(Vector3(0,1.086,-.595),Vector3(3.122,.118,.546),CUT)
		box(Vector3(0,2.671,-.723),Vector3(3.513,.213,.521),OAK)
		box(Vector3(0,2.746,-.723),Vector3(3.573,.079,.566),GOLD,BRASS)
		disc(Vector3(0,2.421,-.369),.519,BRONZE,BRASS,12)
		disc(Vector3(0,2.421,-.335),.469,GOLD,BRASS,12)
		disc(Vector3(0,2.421,-.303),.427,cloth,0.,12)
		# Tankard silhouette, brass handle and foam on the guild sign.
		disc(Vector3(.141,2.391,-.262),.144,BONE,BRASS)
		disc(Vector3(.141,2.391,-.238),.09,cloth)
		box(Vector3(-.039,2.368,-.242),Vector3(.324,.334,.069),GOLD,BRASS)
		for i in 3:
			box(Vector3(-.141+.1*i,2.368,-.198),Vector3(.032,.299,.022),BRONZE)
			disc(Vector3(-.161+.122*i,2.55+.06*(i%2),-.191),.088,LINEN)
		mug(Vector3(-1.134,1.182,.66))
		mug(Vector3(-.851,1.182,.521),.807)
		bottle(Vector3(1.274,1.182,.523),cloth)
		bottle(Vector3(1.018,1.182,.609),hem)

	func stable()->void:
		# Space inside the open bays is reserved for live residents.
		for s in [-1,1]:
			for t in [-1,1]:
				post(s*1.53,t*1.33,2.642,.26)
				beam(Vector3(s*1.53,1.968,t*1.33),Vector3(s*1.53,2.612,t*.695),.155,CUT)
				beam(Vector3(s*1.53,2.051,t*1.33),Vector3(s*.918,2.578,t*1.33),.155,CUT,0.,.187)
			box(Vector3(s*1.53,2.549,0),Vector3(.23,.224,3.138),WALNUT)
			box(Vector3(0,2.575,s*1.33),Vector3(3.281,.241,.241),OAK)
			for z in [-1.549,1.549]:
				beam(Vector3(s*1.762,2.561,z),Vector3(0,3.634,z),.206,CUT,0.,.148)
				beam(Vector3(s*1.721,2.519,z),Vector3(0,3.558,z),.066,GOLD,BRASS,.163)
				beam(Vector3(s*.68,2.64,z*.89),Vector3(0,3.528,z*.89),.099,OAK)
			var pitch:=Basis(Vector3.BACK,-.549*s)
			for i in 5:
				for j in 7:
					var p:=Vector3(s*(1.605-i*.349),2.711+i*.211,(j-3)*.447)
					box(p,Vector3(.474,.11,.44),cloth.lightened(.035*((i*2+j)%4)),0.,pitch)
					box(p+Vector3(s*.17,-.072,0),Vector3(.058,.101,.441),hem,0.,pitch)
			lantern(Vector3(s*1.535,2.196,1.516))
		box(Vector3(0,3.683,0),Vector3(.246,.228,3.332),BRONZE,BRASS)
		for i in 7:
			box(Vector3(0,.22+i*.303,-1.391),Vector3(2.871,.29,.126),OAK.lightened(.072*(i%2)))
		# Brass horseshoe on a crest and hay poking out of the trough.
		disc(Vector3(0,2.979,1.511),.377,WALNUT)
		disc(Vector3(0,2.979,1.542),.322,cloth)
		for i in 8:
			var a:=(i-4)*.529
			var b:=a+.529
			beam(Vector3(sin(a)*.206,2.973-cos(a)*.206,1.594),Vector3(sin(b)*.206,2.973-cos(b)*.206,1.594),.079,GOLD,BRASS)
		box(Vector3(0,.221,-1.132),Vector3(2.981,.442,.667),WALNUT)
		for i in 12:
			box(Vector3(.241*(i-5.5),.412,-.799),Vector3(.233,.509,.072),CUT.darkened(.077*(i%3)))
			orb(Vector3(.228*(i-5.5),.608,-1.077),Vector3(.212,.135+.042*(i%3),.213),GOLD.lightened(.09*(i%3)),0.,6)
		box(Vector3(0,.595,-.797),Vector3(3.01,.095,.082),STEEL,BRASS)

	func planter()->void:
		box(Vector3(0,.222,0),Vector3(2.187,.349,1.19),WALNUT)
		for s in [-1,1]:
			for y in [.118,.324]:
				box(Vector3(0,y,.591*s),Vector3(2.324,.193,.097),CUT if y>.2 else OAK)
				box(Vector3(1.117*s,y,0),Vector3(.107,.193,1.171),CUT if y>.2 else OAK)
			for t in [-1,1]:
				post(1.095*s,.566*t,.458,.147)
			box(Vector3(s*.571,.226,0),Vector3(.17,.415,1.296),STEEL,BRASS)
			box(Vector3(s*.571,.226,0),Vector3(.114,.427,1.305),cloth)
			for t in [-1,1]:
				box(Vector3(s*.571,.212,t*.652),Vector3(.084,.084,.014),GOLD,BRASS,Basis(Vector3.BACK,PI/4))
		for i in 6:
			var x:=.342*(i-2.5)
			box(Vector3(x,.392,0),Vector3(.314,.036,1.048),Color("#58362d").lightened(.022*(i%2)))
			for j in 4:
				var p:=Vector3(x+.087*sin(i+2.*j),.412,.241*(j-1.5))
				orb(p,Vector3(.044,.018,.031),OAK if i%2 else WALNUT,0.,5)

	func lute()->void:
		turn(Vector3.ZERO,[Vector3(0,.534,.389),Vector3(.09,.534,.389),Vector3(.181,.411,.312)],OAK,0.,10)
		turn(Vector3.ZERO,[Vector3(.079,.545,.388),Vector3(.131,.545,.388)],BRONZE,BRASS,10)
		post(0,-.218,1.319,.116)
		for s in [-1,1]:
			beam(Vector3(.327*s,.187,-.142),Vector3(.274*s,.492,.086),.073,WALNUT)
			orb(Vector3(.274*s,.498,.088),Vector3.ONE*.054,GOLD,BRASS)
		orb(Vector3(0,.633,-.004),Vector3(.382,.41,.246),WALNUT,0.,12)
		orb(Vector3(0,.852,.042),Vector3(.271,.339,.186),OAK,0.,10)
		orb(Vector3(0,.644,.198),Vector3(.353,.409,.075),CUT,0.,12)
		orb(Vector3(0,.859,.205),Vector3(.238,.277,.067),CUT,0.,10)
		box(Vector3(0,1.307,.174),Vector3(.162,.643,.131),WALNUT)
		box(Vector3(0,1.607,.15),Vector3(.178,.251,.117),cloth)
		for i in 6:
			box(Vector3(0,1.056+.074*i,.241),Vector3(.166,.014,.016),GOLD,BRASS)
			var side:=1. if i%2 else -1.
			beam(Vector3(0,1.484+i*.042,.163),Vector3(side*.147,1.499+i*.042,.163),.021,GOLD,BRASS)
			orb(Vector3(side*.151,1.499+i*.042,.163),Vector3(.039,.035,.03),BONE,0.,6)
		jewel(Vector3(0,1.711,.2),.081)
		disc(Vector3(0,.771,.272),.133,GOLD,BRASS,12)
		disc(Vector3(0,.771,.286),.106,CHAR,0.,12)
		box(Vector3(0,.468,.264),Vector3(.258,.064,.132),WALNUT)
		for j in 5:
			var x:=(j-2)*.021
			beam(Vector3(x*1.65,.473,.327),Vector3(x,1.555,.251),.008,LINEN,BRASS)
