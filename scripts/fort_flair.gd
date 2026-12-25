class_name FortFlair
extends RefCounted
## Fort 57: everything a move looks and sounds like beyond the dwarf's own animation. Runs on every
## machine and never changes the outcome. `p` may be the local dwarf or a crewmate.
const GOLD:=Color("#ffc04a")
const JADE:=Color("#7df0c8")
## Vanguard gold, Warden blue, Engineer orange, Scout green, and the same four a shade off for the second crew.
const SIGNATURE:=[Color("#ffbf3f"),Color("#7fb8ff"),Color("#ff8a32"),Color("#6fe078"),Color("#ffa860"),Color("#b9a4ff"),Color("#ff9d4a"),Color("#8fe39c")]
const DUST:=Color("#ffd9a0")

static func shade(p:FortPlayer,move:String)->Color:
	if move=="signature":return SIGNATURE[clampi(p.class_id,0,7)]
	return FortTrail.TINTS.get(p.weapon,Color("#ffb45e"))

static func forward(p:FortPlayer)->Vector3:
	var way:=p.visual_root.global_basis.z;way.y=0.
	return way.normalized() if way.length_squared()>.001 else Vector3.FORWARD

## Lighter graphics settings get the shape of an effect without its crowd of loose pieces.
static func rich()->bool:return FortGraphics.level("shadows")>=2

## The ground under a point near this dwarf, indoors and out, and which way it leans.
static func ground(w:FortWorld,p:FortPlayer,at:Vector3)->Vector3:
	var y:float=w.castle.floor_at(Vector3(at.x,p.global_position.y+.6,at.z)) if w.castle else FortGround.height(at.x,at.z)
	return Vector3(at.x,y if absf(y-p.global_position.y)<1.6 else p.global_position.y,at.z)

static func lean(at:Vector3)->Basis:
	var h:=FortGround.height(at.x,at.z)
	if absf(h-at.y)>.3:return Basis.IDENTITY
	var up:=Vector3(FortGround.height(at.x-.8,at.z)-FortGround.height(at.x+.8,at.z),1.6,FortGround.height(at.x,at.z-.8)-FortGround.height(at.x,at.z+.8)).normalized()
	return Basis(Quaternion(Vector3.UP,up))

static func far(w:FortWorld,p:FortPlayer)->bool:
	return FortBurst.distant(w,p.global_position,48.)

## Something that belongs to the swing and must go with it if the dwarf dodges out.
static func _tie(p:FortPlayer,node:Node)->void:
	if not node:return
	var tied:Array=p.get_meta("flair_tied",[])
	tied=tied.filter(func(n):return is_instance_valid(n));tied.append(node)
	p.set_meta("flair_tied",tied)

static func cancel(p:FortPlayer)->void:
	p.set_meta("flair_swing",int(p.get_meta("flair_swing",0))+1)
	for node in p.get_meta("flair_tied",[]):
		if is_instance_valid(node):node.queue_free()
	p.set_meta("flair_tied",[])
	if p.trail:p.trail.stop()
	if p.has_meta("aura") and is_instance_valid(p.get_meta("aura")):p.get_meta("aura").douse()

## Do something `wait` seconds into this swing, unless the swing was given up by then.
static func _later(w:FortWorld,p:FortPlayer,wait:float,what:Callable)->void:
	var token:=int(p.get_meta("flair_swing",0))
	var timer:=p.create_tween()
	timer.tween_callback(func():
		if int(p.get_meta("flair_swing",0))==token and p.health>0:what.call()).set_delay(maxf(.001,wait))

## A swing has begun; the blow arrives in `windup` seconds.
static func swing(w:FortWorld,p:FortPlayer,move:String,windup:float,charge:float)->void:
	if FortBurst.quiet():return
	cancel(p)
	if far(w,p):return
	var power:=int(FortMoves.MOVES[move].power) if FortMoves.MOVES.has(move) else 1
	var maul:=p.weapon in FortMoves.MAULS
	var tone:=shade(p,move)
	if not p.trail:p.trail=FortTrail.attach(p)
	var lead:float={"sweep":.30,"signature":.34,"launch":.20,"smash":.17}.get(move,.17 if maul else .14)
	p.trail.begin(windup-lead,windup+(.12 if power>=3 else .09),power)
	if move=="signature":p.trail.tint(tone,FortTrail.STRENGTH[4])
	elif move=="smash":p.trail.tint(tone.lerp(Color("#ff7a24"),charge*.7),FortTrail.STRENGTH[3]+charge*.3)
	_whoosh(w,p,move,windup,maul)
	var reach:=float(GameData.WEAPONS[p.weapon].get("range",3.))
	match move:
		"sweep":
			_later(w,p,windup-.16,func():
				var side:=turn_side(p)
				var at:=FortAura.head(p)-p.global_position
				_tie(p,FortBurst.throw(p,"arc",Vector3.UP*.72,.52,{"radius":clampf(reach*.80,2.3,2.9),"width":1.15,"rise":.62,"start":atan2(at.z,at.x),"sweep":TAU*1.02*side,"tint":tone,"quick":.44,"strength":.9},5.)))
		"launch":
			_later(w,p,windup-.10,func():_upright(p,1.95,1.05,-1.15,2.9,tone,.46,.35))
		"smash":
			_later(w,p,windup-.12,func():_upright(p,1.6+charge*.25,1.1,2.3,-3.0,tone.lerp(Color("#ff7a24"),charge*.6),.40,.35))
		"light1","light2","light3":
			if p.weapon=="Pike":_thrust(w,p,windup,1.3 if move=="light3" else 1.,tone)
			else:_later(w,p,windup-(.11 if maul else .08),_crescent.bind(p,FortMoves.LIGHTS.find(move),maul,tone))
		"signature":_wind_up(w,p,windup,tone)

## Which way the weapon is going round right now: 1 or -1, read from the arc itself.
static func turn_side(p:FortPlayer)->float:
	if p.trail and p.trail.tips.size()>=2:
		var n:=p.trail.tips.size();var a:=p.trail.tips[n-2];var b:=p.trail.tips[n-1]
		return -1. if a.z*b.x-a.x*b.z>0. else 1.
	return 1.

## The two light swings cross in front of the dwarf, the third comes down over the shoulder. Drawn
## wider than the blade itself, because the dwarf's own back hides most of what the blade does.
static func _crescent(p:FortPlayer,step:int,maul:bool,tint:Color)->void:
	if step==2:_upright(p,1.75 if maul else 1.55,1.05,2.2,-2.9,tint,.36,.40);return
	var side:=1. if step==0 else -1.
	var radius:=1.95 if maul else 1.75
	var spin:=3.3
	var node:=FortBurst.throw(p,"arc",Vector3.UP*.85+forward(p)*.2,.31+(.06 if maul else 0.),
		{"radius":radius,"width":.85*(1.2 if maul else 1.),"rise":.30,"start":PI*.5-side*spin*.5,"sweep":spin*side,"tint":tint,"quick":.40,"nearer":.9,"strength":.9},4.)
	if not node:return
	# Seen from above, +X is the dwarf's right and +Z straight ahead; then the far side is
	# lifted toward the lens and the whole plane rolled one way or the other.
	var ahead:=forward(p);var right:=ahead.cross(Vector3.UP)
	var flat:=Basis(right,right.cross(ahead)*-1.,ahead)
	node.basis=Basis(ahead,.42 if step==0 else -.36)*Basis(right,.62)*flat
	_tie(p,node)

## An arc standing up in front of the dwarf, turned enough to be seen from behind.
static func _upright(p:FortPlayer,radius:float,width:float,start:float,sweep:float,tint:Color,seconds:float,rise:float)->void:
	var ahead:=forward(p);var side:=ahead.cross(Vector3.UP)
	var node:=FortBurst.throw(p,"arc",Vector3.UP*1.05+ahead*.35,seconds,{"radius":radius,"width":width,"rise":rise,"start":start,"sweep":sweep,"tint":tint,"quick":.40,"nearer":.9},4.)
	if not node:return
	var x:=(side*.72+ahead*.70).normalized()
	node.basis=Basis(x,x.cross(Vector3.UP).normalized()*-1.,Vector3.UP)
	_tie(p,node)

static func _thrust(w:FortWorld,p:FortPlayer,windup:float,size:float,tint:Color)->void:
	_later(w,p,windup-.07,func():
		var way:=forward(p);var from:=p.global_position+Vector3.UP*1.2+way*.5+way.cross(Vector3.UP)*.30
		var to:=from+way*(float(GameData.WEAPONS.Pike.range)-1.2)
		FortBurst.ribbon(w,[[[from,from.lerp(to,.35),from.lerp(to,.7),to],1.]],tint,.26*size,.28,.85)
		var ring:=FortBurst.throw(w,"arc",from.lerp(to,.72),.30,{"radius":.62*size,"width":.34,"rise":.12,"nearer":2.6,"sweep":TAU,"quick":.12,"tail":3.,"grow":.9,"tint":tint,"strength":.8},2.)
		if ring:ring.basis=Basis(Quaternion(Vector3.UP,way)))

## The part of a finisher that is seen before it lands.
static func _wind_up(w:FortWorld,p:FortPlayer,windup:float,tone:Color)->void:
	match p.role_id:
		0:
			_later(w,p,windup*.35,func():
				if is_instance_valid(p):FortBurst.sparks(w,p.global_position+Vector3.UP*1.1+forward(p)*.6,tone,2.6,.45,true,.05,{"pull":-2.,"reach":.9}))
		1:
			# The bell closes over the dwarf and strikes when the blow does.
			var toll:=.34
			_tie(p,FortBurst.throw(p,"bell",Vector3.ZERO,windup/toll,{"size":3.0,"toll":toll,"tint":tone},4.))
		2:
			FortAura.of(p).burn(windup*.30,windup+.04)
			w.sound.play_at("rocket",p.global_position+Vector3.UP,-4.)
		3:
			_tie(p,FortBurst.throw(p,"helix",Vector3.ZERO,windup+.38,{"radius":1.9,"height":2.7,"tint":tone,"spin":7.,"width":.24,"turns":1.0},4.))

static func _whoosh(w:FortWorld,p:FortPlayer,move:String,windup:float,maul:bool)->void:
	var heavy:=maul or not move in FortMoves.LIGHTS
	# The rush of air belongs just ahead of the blow, not at the click.
	_later(w,p,windup-(.20 if heavy else .13),_rush.bind(w,p,move,maul))

static func _rush(w:FortWorld,p:FortPlayer,move:String,maul:bool)->void:
	var here:=p.global_position+Vector3.UP
	match move:
		"sweep":w.sound.play_at("swing_spin",here,-3.,.86 if maul else 1.)
		"signature":w.sound.play_at("swing_spin",here,-3.,.8)
		"launch":w.sound.play_at("swing_heavy",here,-3.,1.18)
		"smash":w.sound.play_at("swing_heavy",here,-2.5,.86)
		_:
			var step:=maxi(0,FortMoves.LIGHTS.find(move))
			if maul:w.sound.play_at("swing_heavy",here,-5.,[1.,1.06,.9][step])
			else:w.sound.play_at("swing",here,-6. if step<2 else -4.,([1.2,1.3,1.1] if p.weapon=="Pike" else [1.,1.09,.86])[step])

## The blow arrived. `struck` are enemy ids (empty when it hit nothing), `at` is where it landed.
static func impact(w:FortWorld,p:FortPlayer,move:String,struck:Array,at:Vector3,charge:float)->void:
	if p.is_local_player():FortCombo.landed(w,p,move,struck,charge)
	if FortBurst.quiet() or far(w,p):return
	charge=clampf(charge,0.,1.)
	var maul:=p.weapon in FortMoves.MAULS
	var tone:=shade(p,move)
	var way:=forward(p)
	if not at.is_finite():at=p.global_position+way*1.8
	var spot:=ground(w,p,at)
	_marks(w,p,move,struck,at,way,tone,charge)
	_thud(w,p,move,struck,at,charge,maul)
	match move:
		"light3":
			if not struck.is_empty():FortBurst.dust(w,spot+Vector3.UP*.1,1.1,.42,.5)
		"sweep":
			var mid:=ground(w,p,p.global_position)
			FortBurst.wave(w,mid+Vector3.UP*.04,3.3,DUST,.48,.55,.8)
			FortBurst.dust(w,mid+Vector3.UP*.1,2.7,.55,.7,not rich())
			_kick(w,p,.0 if struck.is_empty() else 1.2)
		"launch":
			FortBurst.sparks(w,spot+Vector3.UP*.2,tone,6.6,.55,not rich(),.06,{"spread":.32,"pull":11.,"heading":Vector3.UP*.55,"reach":.35})
			FortBurst.throw(w,"wave",spot+Vector3.UP*.04,.42,{"radius":1.05,"height":2.5,"tint":tone,"strength":.8,"column":1.},4.)
			FortBurst.throw(w,"chunk",spot+Vector3.UP*.1,.8,{"seconds":.8,"speed":4.2,"size":.15,"tint":Color(.50,.38,.26),"alternate":Color(.34,.27,.22)},3.)
			FortBurst.dust(w,spot+Vector3.UP*.1,1.3,.5,.6)
			_kick(w,p,.0 if struck.is_empty() else 1.4)
		"smash":_smash(w,p,spot,tone,charge)
		"signature":_finisher(w,p,spot,at,way,tone)

static func _marks(w:FortWorld,p:FortPlayer,move:String,struck:Array,at:Vector3,way:Vector3,tone:Color,charge:float)->void:
	if struck.is_empty():return
	var spots:Array[Vector3]=[]
	var camera:=w.get_viewport().get_camera_3d()
	for id in struck:
		if spots.size()>=(5 if rich() else 3):break
		if not w.enemies.has(id):continue
		var e:Dictionary=w.enemies[id]
		if not is_instance_valid(e.node):continue
		var here:Vector3=e.node.global_position+Vector3.UP*(.95 if not e.get("big",false) else 1.5)
		if camera:here=here.move_toward(camera.global_position,.4)
		spots.append(here)
	if spots.is_empty():spots.append(at if at.y>p.global_position.y+.4 else at+Vector3.UP)
	var power:=int(FortMoves.MOVES[move].power)
	var maul:=p.weapon in FortMoves.MAULS
	var size:float=[.0,.85,1.10,1.05,.95][power]*(1.+charge*.15)
	var angle:float={"light1":-.55,"light2":3.60,"light3":-1.30,"sweep":.06,"launch":1.25,"smash":-1.5,"signature":-.35}.get(move,0.)
	var push:=way*.75
	if move=="launch":push=Vector3.UP*.8+way*.2
	# Whoever is straight ahead takes the full mark, the rest a smaller one each their own way.
	var nose:=p.global_position+way*1.8+Vector3.UP
	spots.sort_custom(func(a:Vector3,b:Vector3):return a.distance_squared_to(nose)<b.distance_squared_to(nose))
	for i in spots.size():
		var here:Vector3=spots[i]
		if i==0 and move in ["light3","launch","smash"]:here.y+=.45 # an upright mark dead ahead would cover the dwarf's back
		if move in ["sweep","signature"]:
			push=here-p.global_position;push.y=0.;push=push.normalized()*.7
		if maul or p.weapon=="Pike":FortBurst.throw(w,"pow",here,.20+.03*power,{"size":size*(.62 if maul else .42)*(1. if i==0 else .72),"spin":randf()*TAU,"tint":tone},2.)
		if not maul and (i==0 or i<3 and move!="smash"):FortBurst.throw(w,"slash",here,.22+.03*power,{"size":size*(1. if p.weapon!="Pike" else .7)*(1. if i==0 else randf_range(.55,.72)),"angle":angle+(randf_range(-.12,.12) if i==0 else randf_range(-.55,.55)),"tint":tone},2.)
		if i<2 or rich():
			FortBurst.sparks(w,here,tone.lerp(Color(1.,.7,.3),.4),4.6+power*.8,.36+.03*power,power<3 or not rich() or i>0,.045+.008*power,{"heading":push,"spread":.55})

static func _smash(w:FortWorld,p:FortPlayer,spot:Vector3,tone:Color,charge:float)->void:
	var size:=lerpf(1.7,3.3,charge)
	var crack:=FortBurst.throw(w,"crack",spot+Vector3.UP*.07,1.0+charge*.9,{"radius":size,"heat":lerpf(.55,1.2,charge),"tint":Color("#ff8428")},size)
	if crack:crack.basis=lean(spot)*Basis(Vector3.UP,randf()*TAU)
	FortBurst.wave(w,spot+Vector3.UP*.04,size*1.25,DUST.lerp(Color("#ffb45c"),charge),.36+charge*.12,.45+charge*.25,.6+charge*.3)
	FortBurst.dust(w,spot+Vector3.UP*.1,size*.9,.5+charge*.35,.7+charge*.3,not (rich() and charge>.4))
	if charge>.35:
		FortBurst.throw(w,"spike",spot,.95,{"radius":size*.72,"height":.42+.45*charge,"tint":Color(.36,.29,.24),"tip":Color(.76,.63,.47)},size*1.4)
		FortBurst.throw(w,"chunk",spot+Vector3.UP*.1,.9,{"seconds":.9,"speed":3.6+charge*2.,"size":.13+charge*.10,"tint":Color(.52,.42,.32),"alternate":Color(.34,.28,.25),"glow":charge*.35},size*1.5)
	FortBurst.sparks(w,spot+Vector3.UP*.3,Color("#ffab48"),5.+charge*3.,.5,charge<.5 or not rich(),.05+.02*charge)
	if charge>.85:FortBurst.light(w,spot+Vector3.UP,Color(1.,.60,.26),3.4,7.,.3)
	FortStrike.quake(w,spot,.35+.45*charge,9.)
	_kick(w,p,1.+charge*2.)

static func _finisher(w:FortWorld,p:FortPlayer,spot:Vector3,at:Vector3,way:Vector3,tone:Color)->void:
	var mid:=ground(w,p,p.global_position)
	match p.role_id:
		0:
			var shield:=FortBurst.throw(w,"shield",p.global_position+Vector3.UP*1.45+way*.8,.74,{"size":1.5,"reach":1.7,"tint":tone},5.)
			if shield:shield.basis=Basis(Vector3.UP.cross(way),Vector3.UP,way)
			FortBurst.wave(w,spot+Vector3.UP*.04,3.9,tone,.55,1.0)
			FortBurst.sparks(w,p.global_position+Vector3.UP*1.1+way*1.2,tone,7.4,.6,not rich(),.07,{"heading":way*.9,"spread":.7})
			FortBurst.dust(w,spot+Vector3.UP*.1,3.1,.75,.9,not rich())
			FortBurst.light(w,p.global_position+Vector3.UP*1.4+way*1.6,tone,3.2,8.,.35)
		1:
			# Three rings, one behind the other, as a bell sounds.
			for i in 3:
				_ring(w,mid,i*.13,4.8-i*.55,tone.lerp(Color("#ffd890"),.0 if i!=1 else .75),1.-.18*i)
			FortBurst.dust(w,mid+Vector3.UP*.1,4.2,.5,.7)
			FortBurst.sparks(w,mid+Vector3.UP*1.1,Color("#ffe0a0"),6.,.6,not rich(),.055,{"reach":1.6})
			FortBurst.light(w,mid+Vector3.UP*1.6,tone,2.8,9.,.5)
		2:
			FortAura.of(p).douse()
			FortBurst.explosion(w,spot,3.1)
			var crack:=FortBurst.throw(w,"crack",spot+Vector3.UP*.07,1.9,{"radius":3.0,"heat":1.3,"tint":Color("#ff7420")},3.)
			if crack:crack.basis=lean(spot)*Basis(Vector3.UP,randf()*TAU)
		3:
			FortBurst.throw(w,"helix",mid,.62,{"radius":3.5,"height":2.2,"tint":tone,"spin":4.4,"width":.30,"turns":.8},5.)
			FortBurst.wave(w,mid+Vector3.UP*.04,4.2,tone,.55,.75,.85)
			FortBurst.throw(w,"arc",mid+Vector3.UP*.62,.50,{"radius":3.0,"width":1.2,"rise":.7,"start":atan2(way.z,way.x),"sweep":-TAU*1.02,"tint":tone,"quick":.36,"grow":.35},5.)
			# Leaves and turf torn up by the landing.
			FortBurst.throw(w,"chunk",mid+Vector3.UP*.2,1.1,{"seconds":1.1,"speed":4.4,"size":.12,"tint":Color(.36,.62,.22),"alternate":Color(.72,.80,.34)},5.)
			FortBurst.dust(w,mid+Vector3.UP*.1,2.8,.55,.7,not rich())
	FortStrike.quake(w,spot,.75,13.)
	_kick(w,p,3.4)

static func _ring(w:FortWorld,mid:Vector3,wait:float,radius:float,tint:Color,strength:float)->void:
	var go:=func()->void:
		FortBurst.wave(w,mid+Vector3.UP*.04,radius,tint,.62,.75,strength)
		FortBurst.throw(w,"arc",mid+Vector3.UP*1.15,.56,{"radius":radius*.44,"width":.42,"rise":.34,"sweep":TAU,"quick":.03,"tail":6.,"grow":1.15,"tint":tint,"strength":strength*.85},radius+1.)
	if wait<=0.:go.call()
	else:w.create_tween().tween_callback(go).set_delay(wait)

static func _thud(w:FortWorld,p:FortPlayer,move:String,struck:Array,at:Vector3,charge:float,maul:bool)->void:
	var s:FortSound=w.sound
	var hit:=not struck.is_empty()
	if hit:
		if maul:s.play_at("thud",at,-2.,1.)
		elif p.weapon=="Pike":s.play_at("cut",at,-4.,1.22)
		else:s.play_at("cut",at,-3.,{"light2":1.08,"light3":.88}.get(move,1.))
	match move:
		"light3":
			if hit and not maul:s.play_at("thud",at,-7.,1.25)
		"sweep":
			if hit:s.play_at("thud",at,-5.,1.12)
		"launch":
			if hit:s.play_at("thud",at,-3.,1.2)
			s.play_at("swing_heavy",at,-9.,1.5)
		"smash":
			s.play_at("quake",at,lerpf(-7.,0.,charge),lerpf(1.3,.92,charge))
			if hit:s.play_at("thud",at,-3.,.85)
		"signature":
			s.play_at("quake",at,-2.,1.)
			match p.role_id:
				0:s.play_at("shield_ring",at,-2.,1.)
				1:s.play_at("bell_toll",at,1.,1.18 if p.class_id<4 else 1.3)
				2:s.play_at("blast",at,0.,1.12)
				3:s.play_at("swing_spin",at,-2.,1.25);s.play_at("wings",at,-6.,1.4)

## The lens leans in for a moment. The camera eases itself back.
static func _kick(w:FortWorld,p:FortPlayer,amount:float)->void:
	if amount>0. and p.is_local_player() and FortGraphics.shake and is_instance_valid(p.camera) and not w.menu_open:p.camera.fov=minf(p.camera.fov,maxf(50.,p.camera.fov-amount))

## Holding heavy. Called every frame with 0 to 1, and once with -1 when it ends or is cancelled.
static func charging(w:FortWorld,p:FortPlayer,amount:float)->void:
	if FortBurst.quiet():return
	if amount<0. and not p.has_meta("aura"):return
	FortAura.of(p).charge(amount,amount>=0. and not far(w,p))

## The hold has reached full strength: a flash, a ring and a note, so nobody has to watch a meter.
static func charged(w:FortWorld,p:FortPlayer,at:Vector3)->void:
	FortBurst.throw(w,"star",at,.30,{"size":1.25,"spin":.4,"tint":Color("#ff9a3c")},2.)
	FortBurst.sparks(w,at,Color("#ffb04a"),4.6,.45,not rich(),.055,{"pull":4.})
	FortBurst.wave(w,ground(w,p,p.global_position)+Vector3.UP*.04,1.7,Color("#ffb458"),.40,.5)
	w.sound.play_at("charge_ready",at,-3. if p.is_local_player() else -9.)
	p.jolt(.16)

static func dodge(w:FortWorld,p:FortPlayer,direction:Vector3)->void:
	if FortBurst.quiet():return
	cancel(p);charging(w,p,-1.)
	if far(w,p):return
	var way:=Vector3(direction.x,0,direction.z)
	way=way.normalized() if way.length_squared()>.001 else forward(p)
	var foot:=ground(w,p,p.global_position)
	FortBurst.dust(w,foot+Vector3.UP*.12-way*.2,.95,.50,.60)
	FortBurst.sparks(w,foot+Vector3.UP*.2,Color("#d9c49a"),3.4,.4,true,.05,{"heading":-way*.7,"spread":.5})
	# Streaks of wind along the way the dwarf is going.
	var side:=way.cross(Vector3.UP);var paths:Array=[]
	for i in (5 if rich() else 3):
		var off:Vector3=side*[-.42,.40,-.12,.55,-.60][i]+Vector3.UP*[.55,.95,1.35,.30,1.05][i]
		var from:Vector3=foot+off-way*.5;var to:Vector3=from+way*(FortMoves.DODGE.distance*[.95,.85,1.,.7,.75][i])
		var points:Array=[]
		for k in 7:
			var t:=k/6.;points.append(from.lerp(to,t)+Vector3.UP*sin(t*PI)*-.12)
		paths.append([points,[1.,.8,.7,.6,.6][i]])
	FortBurst.ribbon(w,paths,Color(.96,.90,.74),.10,.40,.6)
	_ghost(w,p,Color(.95,.88,.74),.42,.75)
	_later(w,p,float(FortMoves.DODGE.time)*.62,func():FortBurst.dust(w,ground(w,p,p.global_position)+Vector3.UP*.1,.75,.36,.5))
	w.sound.play_at("roll",p.global_position+Vector3.UP*.5,-4.)

## The dwarf's outline as it stood this instant, left behind for a moment. A second skeleton takes
## over the pose and wears the same mesh; baking the pose into a new mesh took 14 ms.
static func _ghost(w:FortWorld,p:FortPlayer,tint:Color,seconds:float,strength:float)->void:
	if not rich() or not p.equipment.has("skeleton"):return
	var live:Skeleton3D=p.equipment.skeleton
	var rig:Skeleton3D=p.get_meta("ghost_rig") if p.has_meta("ghost_rig") else null
	if not is_instance_valid(rig):
		var body:MeshInstance3D=null
		for part in live.find_children("*","MeshInstance3D",false,false):
			if part.skin:body=part;break
		if not body:return
		rig=Skeleton3D.new();rig.name="Afterimage";rig.top_level=true
		for i in live.get_bone_count():
			rig.add_bone(live.get_bone_name(i));rig.set_bone_parent(i,live.get_bone_parent(i));rig.set_bone_rest(i,live.get_bone_rest(i))
		var shell:=MeshInstance3D.new();shell.name="Shell";shell.mesh=body.mesh;shell.skin=body.skin;shell.transform=body.transform
		shell.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shell.material_override=ShaderMaterial.new();shell.material_override.shader=FortBurst.SHADERS.ghost
		rig.add_child(shell);shell.skeleton=NodePath("..")
		p.add_child(rig);p.set_meta("ghost_rig",rig)
	for i in live.get_bone_count():rig.set_bone_pose(i,live.get_bone_pose(i))
	rig.global_transform=live.global_transform;rig.show()
	var paint:ShaderMaterial=rig.get_node("Shell").material_override
	paint.set_shader_parameter("tint",tint);paint.set_shader_parameter("strength",strength);paint.set_shader_parameter("age",0.)
	var last:Tween=rig.get_meta("fade") if rig.has_meta("fade") else null
	if last and last.is_valid():last.kill()
	var fade:=rig.create_tween();rig.set_meta("fade",fade)
	fade.tween_property(paint,"shader_parameter/age",1.,seconds)
	fade.tween_callback(rig.hide)

## A blow passed through a dodging dwarf.
static func evaded(w:FortWorld,p:FortPlayer)->void:
	if FortBurst.quiet() or far(w,p):return
	var at:=p.global_position+Vector3.UP*1.05
	FortBurst.throw(w,"star",at+Vector3.UP*.35,.34,{"size":1.35,"spin":.25,"tint":JADE},2.)
	FortBurst.throw(w,"arc",at,.46,{"radius":1.25,"width":.34,"rise":.22,"sweep":TAU,"quick":.10,"tail":4.,"grow":.8,"tint":JADE,"strength":.9},3.)
	FortBurst.sparks(w,at,JADE,4.4,.5,true,.05,{"pull":2.})
	_ghost(w,p,JADE,.55,.8)
	var word:=Visuals.label_3d("DODGED",Color("#7dffd0"),0.)
	word.font=FortInterface.face();word.font_size=80;word.outline_size=22;word.render_priority=2;word.outline_render_priority=1;word.outline_modulate=Color(.02,.10,.10,.9);word.no_depth_test=true
	word.position=p.global_position+Vector3.UP*2.25;w.add_child(word)
	var tween:=word.create_tween()
	word.scale=Vector3.ONE*.5
	tween.tween_property(word,"scale",Vector3.ONE,.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(word,"position:y",word.position.y+.45,.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(word,"modulate:a",0.,.35).set_delay(.45)
	tween.parallel().tween_property(word,"outline_modulate:a",0.,.35).set_delay(.45)
	tween.tween_callback(word.queue_free)
	w.sound.play_at("perfect",at,-2.)
	if not p.is_local_player():return
	# Time seems to stop for whoever stands closest. Only their poses wait; nothing in the game does.
	if FortGraphics.shake:
		for id in w.enemies_near(p.global_position,3.2):
			if w.enemies.has(id):w.enemies[id].hold=maxf(float(w.enemies[id].get("hold",0.)),w.clock+.20)
		_kick(w,p,5.)

## The first lamp on a meadow and the first copy of a dwarf each cost a tenth of a second. Pay it as
## the dwarf arrives instead of in the first fight; nothing of it can be seen.
static func _prime(w:FortWorld,p:FortPlayer)->void:
	w.set_meta("flair_primed",true)
	var lamp:=OmniLight3D.new();lamp.light_energy=.01;lamp.omni_range=9.;lamp.position=Vector3.UP;p.add_child(lamp)
	var done:=lamp.create_tween();done.tween_interval(.5);done.tween_callback(lamp.queue_free)
	_ghost(w,p,JADE,.3,.004)
	if FortGraphics.level("shadows")>0:
		var aura:=FortAura.of(p)
		aura.charge(.01,true);aura.charge(-1.,false)

## Once a frame on every machine: combo counter, raiders fading in front of the lens.
static func tick(w:FortWorld,delta:float)->void:
	if FortBurst.quiet():return
	FortCombo.attend(w)
	if not w.has_meta("flair_primed") and w.local_player():_prime(w,w.local_player())
	FortSight.tick(w,delta)
	var p:=w.local_player()
	if p and not FortBurst.posted.is_empty():FortBurst.clear_feet(p.global_position)
	# A dwarf whose swing ended without a blow (a dodge, a fall) stops drawing it.
	if p and p.trail and p.trail.until>0. and p.health<=0:cancel(p)
