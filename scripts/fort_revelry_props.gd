extends RefCounted
const Art:=preload("res://scripts/fort_home_art.gd")
const Games:=preload("res://scripts/fort_revelry_games.gd")
const OAK:=Color("#b85e31")
const PLUM:=Color("#752340")
const GOLD:=Color("#f4b553")
const DARK:=Color("#382035")
const SKIN:=Color("#f7d39a")
const WHITE:=Color("#fff5d9")
const TEAL:=Color("#248784")
const RED:=Color("#b42535")
const PIPS:=[[],[4],[0,8],[0,4,8],[0,2,6,8],[0,2,4,6,8],[0,2,3,5,6,8]]
static var shared:Dictionary={}
static var paint:ShaderMaterial

static func make(kind:String)->MeshInstance3D:
	if not shared.has(kind):
		if not paint:
			paint=ShaderMaterial.new()
			paint.shader=preload("res://assets/shaders/kiln.gdshader")
			paint.set_shader_parameter("fill",.23)
		var kit:=Art.Atelier.new(1)
		match kind:
			"lute":_lute(kit)
			"drum":_drum(kit)
			"bell":_bell(kit)
			"toast":kit.mug(Vector3(-.16,-.11,.015),1.3)
			"note":
				kit.orb(Vector3.ZERO,Vector3(.042,.03,.022),GOLD,1.)
				kit.beam(Vector3(.03,0,0),Vector3(.05,.14,0),.016,GOLD,1.)
				kit.beam(Vector3(.05,.14,0),Vector3(.11,.1,0),.019,GOLD,1.)
			"card":
				kit.box(Vector3.ZERO,Vector3(.25,.008,.36),DARK)
				kit.box(Vector3.UP*.005,Vector3(.239,.004,.349),GOLD,.5)
				kit.box(Vector3.UP*.008,Vector3(.222,.004,.333),WHITE)
			_:
				var value:=int(kind)
				kit.box(Vector3.ZERO,Vector3.ONE*.22,WHITE)
				for side in 6:
					var orient:Basis=[Basis.IDENTITY,Basis(Vector3.RIGHT,PI),Basis(Vector3.RIGHT,PI*.5),
						Basis(Vector3.RIGHT,-PI*.5),Basis(Vector3.BACK,PI*.5),Basis(Vector3.BACK,-PI*.5)][side]
					# Orient a standard die so every pip count appears once,
					# opposite faces sum to seven and the host result is up.
					var pair:=(mini(value,7-value)-1+floori(side/2.))%3+1
					var face:int=pair if (side%2==0)==(value<=3) else 7-pair
					for pip:int in PIPS[face]:
						kit.orb(orient*Vector3((pip%3-1)*.061,.11,(floori(pip/3.)-1)*.061),Vector3.ONE*.018,RED if face==1 else DARK)
		shared[kind]=kit.bake(paint)
	var prop:=MeshInstance3D.new()
	prop.mesh=shared[kind]
	prop.visibility_range_end=34.
	return prop

static func _lute(k:Art.Atelier)->void:
	var flat:=Basis(Vector3.RIGHT,PI/2.)
	k.turn(Vector3.ZERO,[Vector3(-.11,.08,.08),Vector3(-.055,.205,.19),Vector3(.033,.214,.197)],PLUM,0.,14,flat)
	k.turn(Vector3.ZERO,[Vector3(.03,.219,.2),Vector3(.05,.218,.2)],GOLD,.5,14,flat)
	k.turn(Vector3.ZERO,[Vector3(.05,.201,.184),Vector3(.054,.201,.184)],OAK,0.,14,flat)
	k.rod(Vector3(-.04,0,.052),Vector3(-.04,0,.058),.072,.072,GOLD,.5,12)
	k.rod(Vector3(-.04,0,.057),Vector3(-.04,0,.061),.055,.055,DARK,0.,12)
	k.box(Vector3(-.36,0,.01),Vector3(.51,.102,.081),DARK)
	k.box(Vector3(.109,0,.071),Vector3(.035,.116,.024),DARK)
	k.box(Vector3(-.622,0,.02),Vector3(.135,.127,.066),PLUM)
	for j in 7:k.box(Vector3(-.51+j*.044,0,.057),Vector3(.008,.105,.012),GOLD,.5)
	for j in 4:
		var y:=(j-1.5)*.016
		k.beam(Vector3(-.623,y,.072),Vector3(.106,y,.089),.004,SKIN,.5)
		k.orb(Vector3(-.58-floorf(j/2.)*.06,.069*(1. if j%2==0 else -1.),.019),Vector3.ONE*.027,GOLD,.5)
	k.jewel(Vector3(-.67,0,.063),.033)

static func _drum(k:Art.Atelier)->void:
	k.turn(Vector3.ZERO,[Vector3(-.18,.181,.181),Vector3(.15,.207,.207)],TEAL,0.,12)
	for i in 12:
		var dir:=Vector3.RIGHT.rotated(Vector3.UP,TAU*i/12.)
		var across:=dir.rotated(Vector3.UP,TAU/24.)
		k.beam(dir*.18-Vector3.UP*.144,across*.207+Vector3.UP*.126,.013,SKIN)
		k.beam(across*.207+Vector3.UP*.126,dir.rotated(Vector3.UP,TAU/12.)*.18-Vector3.UP*.144,.013,SKIN)
	k.rod(Vector3(0,-.19,0),Vector3(0,-.157,0),.196,.199,GOLD,.5,12)
	k.rod(Vector3(0,.125,0),Vector3(0,.162,0),.221,.221,GOLD,.5,12)
	k.rod(Vector3(0,.16,0),Vector3(0,.167,0),.202,.2,SKIN,0.,12)
	k.jewel(Vector3(0,0,.2),.06)

static func _bell(k:Art.Atelier)->void:
	k.rod(Vector3.DOWN*.12,Vector3.UP*.08,.024,.026,OAK)
	k.orb(Vector3.UP*.08,Vector3.ONE*.041,TEAL,1.)
	k.turn(Vector3.ZERO,[Vector3(-.29,.14,.14),Vector3(-.25,.115,.115),
		Vector3(-.14,.079,.079),Vector3(-.102,.03,.03)],GOLD,.5,12)
	k.rod(Vector3.DOWN*.272,Vector3.DOWN*.245,.132,.125,PLUM)
	k.orb(Vector3.DOWN*.304,Vector3.ONE*.045,GOLD,.5)
	k.jewel(Vector3(0,-.21,.099),.036)

static func token(parent:Node3D,table:Dictionary)->Node3D:
	var card:bool=table.kind=="cards"
	var prop:=make("card" if card else str(table.last))
	prop.name="CurrentPlay"
	parent.add_child(prop)
	if card:
		var glyph:=Label3D.new()
		glyph.text=Games.card(table.last)
		glyph.font_size=36
		glyph.pixel_size=.003
		glyph.outline_size=0
		glyph.modulate=RED if floori(table.last/13.)%2==0 else DARK
		glyph.rotation.x=-PI/2
		glyph.position.y=.012
		prop.add_child(glyph)
		prop.position=Vector3(-.29,1.04,-.2)
		prop.rotation.y=-1.
		var deal:=prop.create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		deal.tween_property(prop,"position",Vector3(.015,.993,.01),.24)
		deal.tween_property(prop,"rotation:y",.25,.24)
	else:
		prop.position=Vector3(-.21,1.16,.12)
		prop.rotation=Vector3(PI*2.,-2.,PI)
		var roll:=prop.create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		roll.tween_property(prop,"position:x",.045,.4)
		roll.tween_property(prop,"rotation",Vector3(0,.45,0),.45)
		roll.tween_property(prop,"position:y",1.42,.15)
		roll.tween_property(prop,"position:y",1.092,.29).from(1.42).set_delay(.15).set_trans(Tween.TRANS_BOUNCE)
	return prop
