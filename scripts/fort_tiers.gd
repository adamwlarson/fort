extends Control
## Illustration of the next stages of construction. The left-to-right row is
## drawn only on layout changes and while advancing a level.
var tier:=0
var stages:=8
var lit:=0.
var forge:Tween

func _ready()->void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	custom_minimum_size.y=79
	resized.connect(queue_redraw)

func show_tier(next:int,maximum:int)->void:
	if next==tier and maximum==stages:return
	var advance:=next==tier+1 and tier>0 and maximum==stages
	tier=next
	stages=maximum
	if forge and forge.is_valid():forge.kill()
	if advance:
		forge=create_tween()
		forge.tween_method(illuminate,lit,float(next),.62).set_trans(Tween.TRANS_SINE)
	else:illuminate(float(next))

func illuminate(level:float)->void:
	lit=level
	queue_redraw()

func tower(p:Vector2,n:int,width:float,height:float,stone:Color,roof:Color,trim:Color,window:Color)->void:
	var dx:=Vector2.RIGHT*width
	var rise:=Vector2.DOWN*height
	draw_rect(Rect2(p-dx-rise,Vector2(2*width,height)),stone)
	draw_rect(Rect2(p-rise,Vector2(width,height)),stone.darkened(.30))
	draw_line(p-dx,p-dx-rise,trim.darkened(.36),1.,true)
	var eave:=p-rise
	draw_line(eave-dx*1.24,eave+dx*1.24,trim,2.,true)
	if n<3:
		for i in [-1.,0.,1.]:draw_rect(Rect2(eave+dx*.93*i-Vector2(2,4),Vector2(4,4)),trim)
	else:
		var peak:=eave-Vector2(0,width*(1.+.09*n))
		draw_polygon(PackedVector2Array([eave-dx*1.38,peak,eave+dx*1.38]),PackedColorArray([roof.lightened(.32),roof,roof.darkened(.25)]))
		draw_line(eave-dx*1.38,peak,trim,1.,true)
		draw_line(peak,peak-Vector2(0,3.),trim,1.,true)
		if n>=6:
			var fin:=peak-Vector2(0,4)
			draw_colored_polygon(PackedVector2Array([fin,fin+Vector2(6,2.6),fin+Vector2(0,4)]),trim)
	if height>=9:
		var lamp:=eave+Vector2(-width*.55,3.)
		draw_rect(Rect2(lamp,Vector2(1.8,4)),window)
		if width>=6:draw_rect(Rect2(lamp+dx*.91,Vector2(1.8,4)),window)

func _draw()->void:
	if tier<=0:return
	var step:=size.x/stages
	var ink:=Color("#0c192a")
	var line:=Color("#4e6675")
	var start:=Vector2(step*.5,51.)
	var stop:=start+Vector2(step*(stages-1),0.)
	draw_line(start,stop,line,1.35,true)
	draw_line(start,start+Vector2(step*(lit-1.),0.),FortInterface.GOLD,2.,true)
	for i in stages:
		var complete:=clampf(lit-i,0.,1.)
		var n:=i+1
		var pos:=start+Vector2(i*step,0)
		var base:=pos-Vector2(0,7)
		var next:bool=n==tier+1
		var trim:=Color("#65d8cd") if next else line.lerp(FortInterface.GOLD,complete)
		var brick:=Color("#31515f") if next else Color("#283e52").lerp(Color("#bc7f44"),complete)
		var roof:=Color("#238489") if next else Color("#264457").lerp(Color("#218896"),complete)
		var windows:=Color("#77c8c7") if next else Color("#628293").lerp(Color("#ffefbb"),complete)
		if n>=2:
			for side in [-1.,1.]:
				var at:=base+Vector2(side*(9.+minf(4.,n-2)),0)
				tower(at,n-2,4.25,6.+1.7*n,brick,roof,trim,windows)
				if n>=5:tower(base+Vector2(side*21,0),n-3,3.5,3.+n,brick,roof,trim,windows)
		tower(base,n,7.,11.+n*2.,brick,roof,trim,windows)
		var span:=8. if n==1 else (25. if n>=5 else 16.)
		draw_line(base-Vector2(span,0),base+Vector2(span,0),trim,1.,true)
		draw_circle(pos,5.,ink)
		FortInterface.diamond(self,pos,7. if n==tier else 4.5,trim)
		draw_string(FortInterface.face(),pos+Vector2(-step*.5,23.),str(n),HORIZONTAL_ALIGNMENT_CENTER,step,14,trim.lightened(.35))
