extends Control
## Read-only top-down view of the host's face-up table. Individual turns,
## joining, and all input stay in the Hearth & Home panel.
const U:=preload("res://scripts/fort_interface.gd")
const Games:=preload("res://scripts/fort_revelry_games.gd")
const Props:=preload("res://scripts/fort_revelry_props.gd")
const CX:=287.5
const RED:=Color("#a82b39")
const IVORY:=Color("#fff0cb")
const EDGE:=Color("#bf8952")
const DARK:=Color("#231926")
var felt:=U.plate(Color("#113b3a"),Color("#b78550"))
var border:=U.frame(true)
var ribbon:=U.banner(Color("#471e34"),U.GOLD)
var table:Dictionary={}
var local_id:=0
var stamp:=-1
var dealing:=0.
var landing:=-1
var lengths:Dictionary={}

func _ready()->void:
	name="TavernFelt"
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	position=Vector2(31,40)
	size=Vector2(575,640)
	visibility_changed.connect(func():
		if not is_visible_in_tree():
			stamp=-1
			lengths.clear()
			set_process(false))
	hide()

func present(id:int,row:Dictionary)->void:
	local_id=id
	show()
	var next:=hash(row)
	if next==stamp:return
	stamp=next
	# A player may leave while the last throw is animating. Keep this frame
	# independent of the host mutating or dropping the live seat dictionary.
	table=row.duplicate(true)
	landing=-1
	if not row.is_empty() and row.stage!="wait":
		for peer in [0,local_id]:
			var hand:Dictionary=row.house if peer==0 else row.seats.get(peer,{})
			var count:int=hand.get("hand",[]).size()
			if count>int(lengths.get(peer,0)):landing=peer
			lengths[peer]=count
	else:lengths.clear()
	if landing!=-1:
		dealing=1.
		set_process(true)
	queue_redraw()

func _process(delta:float)->void:
	dealing=maxf(0.,dealing-delta*2.7)
	if dealing==0.:set_process(false)
	queue_redraw()

func _words(at:Vector2,words:String,width:float,points:int,ink:Color,fancy:=false)->void:
	var font:Font=U.face() if fancy else ThemeDB.fallback_font
	draw_string(font,at-Vector2(width*.5,0),words,HORIZONTAL_ALIGNMENT_CENTER,width,points,ink)

func _poly(points:PackedVector2Array,ink:Color)->void:
	draw_colored_polygon(points,ink)

func _piece(half:Vector2,cut:float,tint:Color,at:=Vector2.ZERO)->void:
	var x:=half.x
	var y:=half.y
	var a:=x-cut
	var b:=y-cut
	_poly(PackedVector2Array([at+Vector2(-a,-y),at+Vector2(a,-y),at+Vector2(x,-b),at+Vector2(x,b),
		at+Vector2(a,y),at+Vector2(-a,y),at+Vector2(-x,b),at+Vector2(-x,-b)]),tint)

func _suit(suit:int,color:Color)->void:
	match suit:
		0:
			for s in [-1,1]:draw_circle(Vector2(s*6,-4),8.5,color,true,-1,true)
			_poly(PackedVector2Array([Vector2(-13,0),Vector2(13,0),Vector2(0,15)]),color)
		1:
			_poly(PackedVector2Array([Vector2(-13,-1),Vector2(13,-1),Vector2(0,-16)]),color)
			for s in [-1,1]:draw_circle(Vector2(s*6,1),7.5,color,true,-1,true)
			_poly(PackedVector2Array([Vector2(-6,15),Vector2(6,15),Vector2(0,-3)]),color)
		2:
			_poly(PackedVector2Array([Vector2(0,-17),Vector2(11,0),Vector2(0,17),Vector2(-11,0)]),color)
		3:
			draw_circle(Vector2(0,-8),7.8,color,true,-1,true)
			for s in [-1,1]:draw_circle(Vector2(s*7.5,2),7.6,color,true,-1,true)
			_poly(PackedVector2Array([Vector2(-6,15),Vector2(6,15),Vector2(0,-4)]),color)

func _card(at:Vector2,face:int,angle:float,flip:=0.)->void:
	var gap:=Vector2(72.,-40.)*flip
	var half:=Vector2(35.,49.)
	draw_set_transform(at+gap,angle-flip*.6,Vector2(maxf(.045,absf(cos(PI*flip))),1.))
	_piece(half+Vector2.ONE*1.5,6.,Color("#05171a9b"),Vector2(1.,5.))
	_piece(half,5.,EDGE)
	_piece(half-Vector2.ONE*1.5,4.,IVORY)
	_piece(half-Vector2.ONE*5.,3.,EDGE)
	if face<0 or flip>.5:
		_piece(half-Vector2.ONE*6.,3.,Color("#58305b"))
		for i in 4:
			draw_arc(Vector2.ZERO,9.+i*5.,0.,TAU,32,EDGE,1.,true)
			U.diamond(self,Vector2(0,32).rotated(i*PI/2.)*Vector2(.64,1.),4.,U.GOLD)
		U.diamond(self,Vector2.ZERO,15.,U.JADE)
	else:
		_piece(half-Vector2.ONE*6.,3.,IVORY)
		var suit:=floori(face/13.)
		var color:=RED if suit%2==0 else U.INK
		_suit(suit,color)
		_words(Vector2(-15,-18),Games.RANKS[face%13],32,19,color,true)
		_words(Vector2(15,34),Games.RANKS[face%13],32,19,color,true)
	draw_set_transform(Vector2.ZERO)

func _die(at:Vector2,pips:int,angle:float,toss:=0.)->void:
	var offset:=Vector2(50.*toss,-40.*sin(PI*toss))
	draw_set_transform(at+offset,angle+toss*TAU*.8,Vector2.ONE*(1.+toss*.19))
	_piece(Vector2(30,30),9.,Color("#06151e99"),Vector2(1,8))
	_piece(Vector2(29,29),9.,EDGE,Vector2.DOWN*4.)
	_piece(Vector2(29,29),9.,IVORY)
	_piece(Vector2(26,26),7.,Color("#fff7de"))
	for i:int in Props.PIPS[pips]:
		var pt:=Vector2(i%3-1,floorf(i/3.)-1)*15.
		draw_circle(pt,5.,RED if pips==1 else DARK,true,-1,true)
		draw_circle(pt+Vector2(0,1.5),3.5,Color(1.,1.,1.,.10),true,-1,true)
	draw_set_transform(Vector2.ZERO)

func _hand(who:int,row:Dictionary,y:float)->void:
	var cards:bool=table.kind=="cards"
	var still:bool=table.stage=="play"
	var dealer:=who==0
	var label:String="House" if dealer else row.name
	if who==local_id:label="Your hand" if cards else "Your roll"
	var faces:Array=row.hand.duplicate()
	if dealer and still and cards:faces.append(-1)
	if not row.hand.is_empty():label+="   ·   "+Games._value(row)
	_words(Vector2(CX,y-68.),label,492,18,U.WARNING if row.bust else U.GOLD,true)
	if faces.is_empty():
		_words(Vector2(CX,y+6.),"The house rolls last" if dealer else "Roll to start",398,17,U.MUTED)
		return
	var gap:=minf(78.,405./maxf(1.,faces.size()-1))
	for i in faces.size():
		var index:=i-(faces.size()-1.)*.5
		var at:=Vector2(CX+index*gap,y+minf(12.,1.6*index*index))
		var t:=dealing if who==landing and i==row.hand.size()-1 else 0.
		if cards:_card(at,faces[i],index*.052,t)
		else:_die(at,faces[i],.21*sin(float(i)*2.1+.84),t)

func _trim()->void:
	draw_style_box(border,Rect2(Vector2.ZERO,size))
	draw_style_box(felt,Rect2(21,22,533,594))
	for i in 14:draw_circle(Vector2(CX,253),220.-i*11.,Color(.27,.7,.52,.014))
	for r in [182.,188.]:
		for start in [.0,PI]:draw_arc(Vector2(CX,252),r,start-1.1,start+1.1,48,Color("#d2ad6940"),1.,true)
	for side in [-1.,1.]:
		for n in 3:
			var edge:=Vector2(CX+232.*side,262.)
			U.diamond(self,edge+Vector2(0.,(n-1.)*23.),9. if n==1 else 4.,U.JADE)
		for y in [49.,589.]:U.diamond(self,Vector2(CX+238.*side,y),10.,U.GOLD)
	draw_style_box(ribbon,Rect2(110,27,355,51))
	_words(Vector2(CX,60),"The Gilded Stag",320,23,U.GOLD,true)

func _draw()->void:
	_trim()
	if table.is_empty() or table.stage=="wait":
		var invite:=table.is_empty()
		var label:String="Choose a game" if invite else Games.TITLES[table.kind]
		_words(Vector2(CX,136),label,480,25,U.PAPER,true)
		_card(Vector2(CX-65.,229.),12,-.27)
		_card(Vector2(CX,213.),13,0.)
		_card(Vector2(CX+65.,229.),28,.27)
		_die(Vector2(CX-37.,309.),6,.17)
		_die(Vector2(CX+37.,309.),4,-.2)
		_words(Vector2(CX,386),"Solo or with up to seven friends" if invite else "Waiting for the first round",460,17,U.GOLD,true)
		if invite:
			_words(Vector2(CX,480),"Win a crown by beating every other hand.",495,17,U.PAPER)
			_words(Vector2(CX,516),"The house joins every round.",484,16,U.MUTED)
			_words(Vector2(CX,546),"Crowns last as long as this gathering.",484,16,U.MUTED)
			return
	else:
		_hand(0,table.house,182.)
		var who:int=local_id if table.seats.has(local_id) else table.leader
		_hand(who,table.seats[who],354.)
	draw_line(Vector2(60.,428.),Vector2(514.,428.),U.LINE,1.5,true)
	var caption:String=table.result if table.stage=="result" else "Around the table"
	_words(Vector2(CX,463),caption,450,21,U.GOLD,true)
	var i:=0
	for id in table.seats:
		var s:Dictionary=table.seats[id]
		var x:=CX+(-118. if i%2==0 else 118.) if table.seats.size()>1 else CX
		var y:=494.+floorf(i/2.)*26.
		var status:String="Ready" if table.stage=="wait" else Games._value(s)
		if not s.done and table.stage=="play":status+=" ..."
		var name_tag:String="You" if id==local_id else s.name.left(12)
		_words(Vector2(x,y),name_tag+"   ·   "+status,227,15,U.JADE if id==local_id else U.PAPER)
		i+=1
