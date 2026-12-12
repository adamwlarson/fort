extends StyleBox
## Chiselled metal, enamel and inset glass. The profile scales to the final control
## bounds so growing inventories and translated labels keep their corners intact.
enum Profile { PLATE, CHARTER, BANNER, ACTION, SOCKET, FIELD, FOCUS, METER }
var profile:=Profile.PLATE
var bg_color:=Color("#0d2034f6")
var border_color:=Color("#976c40")
var inset:=1.0

func _get_draw_rect(box:Rect2)->Rect2:
	return box.grow(10.0 if profile==Profile.CHARTER else 4.0)

func contour(box:Rect2,corner:float)->PackedVector2Array:
	var c:=minf(corner,minf(box.size.y*.5,box.size.x*.45))
	var x:=box.position.x
	var y:=box.position.y
	var w:=box.end.x
	var h:=box.end.y
	if profile==Profile.BANNER or profile==Profile.SOCKET:
		var mid:=(y+h)*.5
		return PackedVector2Array([Vector2(x,mid),Vector2(x+c,y),Vector2(w-c,y),Vector2(w,mid),Vector2(w-c,h),Vector2(x+c,h)])
	return PackedVector2Array([Vector2(x+c,y),Vector2(w-c,y),Vector2(w,y+c),Vector2(w,h-c),Vector2(w-c,h),Vector2(x+c,h),Vector2(x,h-c),Vector2(x,y+c)])

func inlay(rid:RID,points:PackedVector2Array,light:Color,dark:Color)->void:
	var colors:=PackedColorArray()
	var middle:=0.0
	for p in points:middle+=p.y
	middle/=points.size()
	for p in points:
		colors.append(light if p.y<middle else (dark if p.y>middle else light.lerp(dark,.45)))
	RenderingServer.canvas_item_add_polygon(rid,points,colors)

func thread(rid:RID,a:Vector2,b:Vector2,c:Color,weight:=1.0)->void:
	RenderingServer.canvas_item_add_line(rid,a,b,c,weight,true)

func jewel(rid:RID,m:Vector2,r:float,gem:Color)->void:
	var x:=Vector2(r,0)
	var y:=Vector2(0,r)
	RenderingServer.canvas_item_add_polygon(rid,PackedVector2Array([m-y,m+x,m+y,m-x]),PackedColorArray([gem.lightened(.7),gem,gem.darkened(.6),gem.lightened(.28)]))

func _draw(rid:RID,box:Rect2)->void:
	var w:=box.size.x
	var h:=box.size.y
	if minf(w,h)<.5:return
	var charter:=profile==Profile.CHARTER and w>270 and h>120
	var hand:=profile==Profile.ACTION
	var c:=clampf(h*.24,2.,9.)
	if charter:c=23.
	elif profile in [Profile.BANNER,Profile.SOCKET]:c=h*.46
	elif hand:c=h*.32
	elif profile==Profile.FIELD:c=6.
	elif profile==Profile.METER:c=h*.46
	if profile==Profile.FOCUS:
		var outline:=contour(box,c)
		outline.append(outline[0])
		RenderingServer.canvas_item_add_polyline(rid,outline,PackedColorArray([border_color]),1.5,true)
		return
	var shell:=contour(box,c)
	if profile==Profile.METER or minf(w,h)<7:
		inlay(rid,shell,bg_color.lightened(.16),bg_color.darkened(.28))
		return
	if profile!=Profile.FIELD:
		var shadow:=Rect2(box.position+Vector2(0,2),box.size)
		RenderingServer.canvas_item_add_polygon(rid,contour(shadow.grow(.7),c),PackedColorArray([Color("#01071699")]))
	inlay(rid,shell,border_color.lightened(.20),border_color.darkened(.38))
	var bevel:=2.6 if charter else (2. if hand else inset)
	if charter or hand:
		inlay(rid,contour(box.grow(-bevel),c-bevel*.46),border_color.darkened(.68),border_color.lightened(.05))
		bevel+=1.25 if charter else .95
	var surface:=contour(box.grow(-bevel),c-bevel*.49)
	var lit:=bg_color.lightened(.12 if hand else (.035 if profile!=Profile.FIELD else 0.))
	inlay(rid,surface,lit,bg_color.darkened(.27))
	if w<38 or h<18:return
	var top:=box.position+Vector2(w*.5,bevel+.5)
	var low:=box.position+Vector2(w*.5,h-bevel-.5)
	var run:=Vector2(w*.5-c-1,0)
	if profile!=Profile.FIELD and run.x>2:
		thread(rid,top-run,top+run,Color(1,.85,.55,.34 if hand else .11))
	if hand and w>102:
		for step in [-1,1]:
			var mid:=box.get_center()+Vector2((w*.5-c-1)*step,0)
			var flank:=Vector2(-step*6,0)
			var size:=minf(6,h*.14)
			jewel(rid,mid,size,border_color.darkened(.48))
			jewel(rid,mid,size*.61,border_color.lightened(.23))
			for v in [-1,1]:
				thread(rid,mid+flank,mid+flank*2.+Vector2(0,v*4.),Color(border_color.darkened(.35),.58))
	if charter:
		var muted:=Color("#8d653a")
		for flip in [Vector2(1,1),Vector2(-1,1),Vector2(1,-1),Vector2(-1,-1)]:
			var corner:Vector2=box.get_center()-box.size*.5*flip
			var ornament:=PackedVector2Array()
			for point in [Vector2(92,5),Vector2(46,8),Vector2(35,13),Vector2(27,10),Vector2(10,27),Vector2(13,35),Vector2(8,46),Vector2(5,61)]:
				ornament.append(corner+point*flip)
			RenderingServer.canvas_item_add_polyline(rid,ornament,PackedColorArray([muted]),1.0,true)
			jewel(rid,corner+Vector2(16,16)*flip,6,Color("#ffd487"))
			jewel(rid,corner+Vector2(16,16)*flip,3.9,Color("#178991"))
		for mid in [top-Vector2(0,3),low+Vector2(0,3)]:
			for side in [-1,1]:
				var dir:=Vector2(side,0)
				var into:=Vector2.DOWN if mid.y<box.get_center().y else Vector2.UP
				inlay(rid,PackedVector2Array([mid-dir,mid+dir*57,mid+dir*22+into*3,mid+dir*13+into*6]),Color("#ffcf80"),muted)
			jewel(rid,mid,9,Color("#e3a557"))
			jewel(rid,mid,6,Color("#132c3f"))
			jewel(rid,mid,4,Color("#49ddd3"))
	elif profile==Profile.BANNER and w>125:
		for side in [-1,1]:
			var dir:=Vector2(side,0)
			var center:=box.get_center()+dir*(w*.5-c+2)
			jewel(rid,center,5.8,Color("#cf9653"))
			jewel(rid,center,3.8,Color("#224a5a"))
			jewel(rid,center,2.,Color("#80f5cf"))
	elif profile==Profile.CHARTER:
		thread(rid,low-Vector2(minf(53,w*.28),0),low+Vector2(minf(53,w*.28),0),Color("#ffcd82"),1.5)
