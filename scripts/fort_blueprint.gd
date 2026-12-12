extends RefCounted

## Draw the architect's graph paper underneath the playable footprint.
static func grid(paper:Control,origin:Vector2,cell:float)->void:
	var extent:=paper.size
	var spacing:=cell
	while spacing>42:spacing*=.5
	while spacing<15:spacing*=2
	paper.draw_rect(Rect2(Vector2.ZERO,extent),Color("#0a2032"))
	var lines:=PackedVector2Array()
	for col in ceili(extent.x/spacing):
		var x:=fposmod(origin.x,spacing)+col*spacing
		lines.append(Vector2(x,0));lines.append(Vector2(x,extent.y))
	for row in ceili(extent.y/spacing):
		var y:=fposmod(origin.y,spacing)+row*spacing
		lines.append(Vector2(0,y));lines.append(Vector2(extent.x,y))
	paper.draw_multiline(lines,Color("#294c584f"),1.)
	paper.draw_rect(Rect2(Vector2.ONE,extent-Vector2.ONE*2),Color("#536966"),false,1.)
	var seal:=Vector2(48,extent.y*.5)
	for radius in [24.,29.]:
		paper.draw_arc(seal,radius,0.,TAU,48,Color("#396069"),1.,true)
	for i in 8:
		var ray:=Vector2.UP.rotated(i*TAU/8.)
		var tip:=seal+ray*(31 if i%2==0 else 17)
		paper.draw_colored_polygon(PackedVector2Array([tip,seal-ray.orthogonal()*3.,seal]),Color("#967346") if i==0 else Color("#264b57"))
		paper.draw_colored_polygon(PackedVector2Array([tip,seal+ray.orthogonal()*3.,seal]),Color("#ffca76") if i==0 else Color("#487481"))
	FortInterface.diamond(paper,seal,5.,FortInterface.JADE)
	paper.draw_string(FortInterface.face(),seal+Vector2(-14,-32),"N",HORIZONTAL_ALIGNMENT_CENTER,28,11,FortInterface.GOLD)
	paper.draw_string(ThemeDB.fallback_font,Vector2(extent.x-99,extent.y-10),"20 m per cell",HORIZONTAL_ALIGNMENT_RIGHT,88,11,Color("#7798a6"))

static func tile(paper:Control,box:Rect2,cell:Dictionary,focus:bool,sign:bool,required:bool,hover:bool)->void:
	var c:=box.get_center()
	var r:=minf(box.size.x,box.size.y)*.5
	var status:String=cell.status
	var fill:=Color("#193042")
	var ink:=Color("#618292")
	match status:
		"finished":fill=Color("#214c5a");ink=Color("#9de8ec")
		"ready":fill=Color("#16463e");ink=Color("#78dbad")
		"locked":fill=Color("#4a2c33");ink=Color("#e09283")
		"project":fill=Color("#61482c");ink=FortInterface.GOLD
	if r<7.:
		paper.draw_rect(box,fill);return
	if hover:fill=fill.lightened(.16)
	var shell:=FortInterface.plate(fill,FortInterface.GOLD if sign else ink.darkened(.4))
	shell.inset=2 if sign else 1
	paper.draw_style_box(shell,box)
	if focus or required:
		var trim:=shell.contour(box.grow(1.),minf(10.,r*.5))
		trim.append(trim[0])
		paper.draw_polyline(trim,Color("#ff8470") if required else Color("#fef2cf"),1.4,true)
	var span:=minf(11.,r*.54)
	var dx:=Vector2(span,0.)
	var dy:=Vector2(0.,span)
	if status=="ready":
		paper.draw_line(c-dx,c+dx,ink,2.,true)
		paper.draw_line(c-dy,c+dy,ink,2.,true)
	elif status=="locked":
		paper.draw_arc(c-dy*.18,span*.49,PI,TAU,16,ink,1.5,true)
		paper.draw_rect(Rect2(c-Vector2(span*.66,0.),Vector2(span*1.32,span*.82)),ink)
	elif cell.data.get("kind")=="Keep":
		for i in [-1.,0.,1.]:
			var base:Vector2=c+dx*i*.72+dy*.76
			var eave:Vector2=base-dy*(1.52 if i==0. else 1.)
			paper.draw_rect(Rect2(base.x-span*.29,eave.y,span*.58,base.y-eave.y),FortInterface.GOLD)
			paper.draw_colored_polygon(PackedVector2Array([eave-dx*.43,eave-dy*.54,eave+dx*.43]),ink)
			paper.draw_line(base,base-dy*.45,fill,2.,true)
	elif cell.data.get("kind")=="Stairs":
		for i in 4:
			var a:=c+dx*(i*.5-.75)+dy*(.75-i*.5)
			paper.draw_line(a-dx*.22,a+dx*.22,ink,2.,true)
	else:
		var tag:=str(cell.data.get("kind","?")).left(1)
		paper.draw_string(FortInterface.face(),Vector2(box.position.x,c.y+span*.56),tag,HORIZONTAL_ALIGNMENT_CENTER,box.size.x,mini(20,roundi(span*1.6)),ink)
	if status=="project":
		var work:=clampf(float(cell.data.work)/maxf(1.,float(cell.data.total)),0.,1.)
		paper.draw_rect(Rect2(box.position.x,box.end.y-4.,box.size.x*work,4.),FortInterface.GOLD)
	if sign:FortInterface.diamond(paper,Vector2(c.x,box.position.y),4.5,FortInterface.GOLD)
