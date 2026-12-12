class_name FortPieceBar
extends Control
## Build menu chrome: the category tabs for every build page and the cards for building pieces.
## Tower cards are still drawn by the HUD; this draws beside them in the same grid.
var world:FortWorld
var frame:StyleBox
var active:StyleBox
var last_selection:=[]
const LEFT:=896.0
const TOP:=67.0
const CARD:=Vector2(182,82)
const STEP:=Vector2(188,88)

func _ready()->void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	frame=FortInterface.frame();active=FortInterface.frame(true)
	(active as FortInterface.Metal).bg_color=Color("#176365")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _process(_delta:float)->void:
	var p:=world.local_player()
	visible=world.local_build_mode and not world.menu_open and not world.ended and p!=null and p.health>0
	if not visible:return
	# Rebuild only on selection or stock changes, including co-op deposits.
	var state:=[world.build_tab,world.pieces.index,world.hearth_level,hash(world.shared)]
	if state!=last_selection:
		last_selection=state
		queue_redraw()

func text(pos:Vector2,value:String,color:Color,size:int,width:=-1.0)->void:
	draw_string(ThemeDB.fallback_font,pos,value,HORIZONTAL_ALIGNMENT_LEFT,width,size,color)

func _draw()->void:
	var tabs:=world.build_tabs();var width:=375.0/tabs.size()
	for i in tabs.size():
		var rect:=Rect2(LEFT+i*width,34,width-4,26)
		draw_style_box(active if i==world.build_tab else frame,rect)
		draw_string(ThemeDB.fallback_font,rect.position+Vector2(0,18),tabs[i],HORIZONTAL_ALIGNMENT_CENTER,rect.size.x,12,FortInterface.PAPER if i==world.build_tab else FortInterface.MUTED)
	if world.build_tab<2:return
	var items:Array=FortPieces.TABS[world.build_tab-2].items
	for i in items.size():
		var spec:Dictionary=FortPieces.KINDS[items[i]]
		var rect:=Rect2(Vector2(LEFT+(i%2)*STEP.x,TOP+int(i/2)*STEP.y),CARD)
		var chosen:bool=i==world.pieces.index
		draw_style_box(active if chosen else frame,rect)
		text(rect.position+Vector2(9,21),"%d  %s"%[i+1,spec.name],FortInterface.GOLD if chosen else FortInterface.PAPER,14,CARD.x-12)
		thumbnail(rect.position+Vector2(150,48),items[i],spec)
		text(rect.position+Vector2(9,45),FortGlyphs.cost(spec.cost),FortInterface.PAPER,13)
		var missing:PackedStringArray=[]
		for resource in spec.cost:
			var short:=int(spec.cost[resource])-int(world.shared.get(resource,0))
			if short>0:missing.append("%d%s"%[short,FortGlyphs.g(resource)])
		var note:="READY" if missing.is_empty() else "Short by "+" ".join(missing)
		if world.hearth_level<int(spec.get("tier",1)):note="NEEDS HEARTH TIER %d"%spec.tier
		text(rect.position+Vector2(9,69),note,FortInterface.JADE if note=="READY" else FortInterface.WARNING,12)
	var chosen_spec:Dictionary=FortPieces.KINDS[world.pieces.selected()]
	var rows:=ceili(items.size()/2.0)
	var box:=Rect2(LEFT,TOP+rows*STEP.y+2,370,60)
	draw_style_box(frame,box)
	draw_multiline_string(ThemeDB.fallback_font,box.position+Vector2(8,19),chosen_spec.desc,HORIZONTAL_ALIGNMENT_LEFT,350,13,3,FortInterface.MUTED)

## Miniature axonometric sketches in the recipe book.
func thumbnail(c:Vector2,kind:String,spec:Dictionary)->void:
	var ink:=Color("#0c2439")
	var gild:=FortInterface.GOLD
	var base:=Color("#be895b") if spec.mat=="wood" else Color("#8caabb")
	var shade:=base.darkened(.42)
	var face:=base.lightened(.28)
	if kind=="BannerPole":
		draw_line(c+Vector2(-8,-16),c+Vector2(-8,19),gild,2.,true)
		draw_colored_polygon(PackedVector2Array([c+Vector2(-7,-14),c+Vector2(14,-11),c+Vector2(8,-5),c+Vector2(12,4),c+Vector2(-7,1)]),Color("#be453a"))
		FortInterface.diamond(self,c+Vector2(1,-6),4,FortInterface.JADE)
	elif kind=="Brazier":
		draw_colored_polygon(PackedVector2Array([c+Vector2(-8,-2),c+Vector2(-5,-14),c+Vector2(-2,-9),c+Vector2(4,-19),c+Vector2(8,-2)]),Color("#e76733"))
		draw_colored_polygon(PackedVector2Array([c+Vector2(-4,-1),c+Vector2(3,-11),c+Vector2(5,-1)]),Color("#ffe797"))
		draw_rect(Rect2(c+Vector2(-3,3),Vector2(6,12)),base)
		draw_line(c+Vector2(-8,15),c+Vector2(8,15),face,3.,true)
		draw_colored_polygon(PackedVector2Array([c+Vector2(-12,-2),c+Vector2(12,-2),c+Vector2(6,5),c+Vector2(-6,5)]),gild)
	elif spec.get("roof",false) or spec.get("shape","")=="gable":
		var height:=20 if kind.ends_with("Spire") else (12 if kind.ends_with("Peak") else 6)
		var peak:=c+Vector2(-12 if kind.ends_with("Slope") else 0,-height)
		var eave:=c+Vector2(0,13)
		draw_colored_polygon(PackedVector2Array([peak,c+Vector2(-19,5),eave]),face)
		draw_colored_polygon(PackedVector2Array([peak,eave,c+Vector2(19,5)]),shade)
		draw_polyline(PackedVector2Array([c+Vector2(-19,5),eave,c+Vector2(19,5)]),gild,2.,true)
		if kind.ends_with("Spire") or kind.ends_with("Cap"):FortInterface.diamond(self,peak,3,gild)
	elif spec.slot=="deck" or spec.get("shape","")=="stairs":
		var stairs:bool=spec.get("shape","")=="stairs"
		var total:=4 if stairs else 1
		for i in total:
			var o:=c+Vector2(0,9-i*6 if stairs else -3)
			var x:=Vector2(18-2*i,0)
			var y:=Vector2(0,7-i)
			var h:=Vector2(0,8 if kind=="Foundation" else 4)
			draw_colored_polygon(PackedVector2Array([o-x,o-y,o+x,o+y]),face)
			draw_colored_polygon(PackedVector2Array([o-x,o+y,o+y+h,o-x+h]),base)
			draw_colored_polygon(PackedVector2Array([o+x,o+y,o+y+h,o+x+h]),shade)
			draw_line(o-x,o+y,base.lightened(.54),1.,true)
	elif spec.slot=="corner":
		draw_rect(Rect2(c+Vector2(-5,-14),Vector2(10,29)),base)
		draw_rect(Rect2(c+Vector2(0,-14),Vector2(5,29)),shade)
		for y in [-13,14]:draw_line(c+Vector2(-8,y),c+Vector2(8,y),face,4.,true)
	else:
		var height:=16 if spec.get("shape","")=="low" else 29
		var top:=c+Vector2(-14,14-height)
		draw_rect(Rect2(top,Vector2(28,height)),base)
		for i in [8,17,25]:
			if i<height:draw_line(top+Vector2(0,i),top+Vector2(28,i),shade,1.,true)
		draw_line(top-Vector2(2,0),top+Vector2(30,0),face,3.,true)
		if spec.get("shape","")=="doorway":
			draw_rect(Rect2(c+Vector2(-6,-4),Vector2(12,18)),ink)
			draw_circle(c+Vector2(0,-4),6,ink)
			if spec.get("door",false):draw_line(c+Vector2(-5,6),c+Vector2(5,6),gild,2.,true)
		elif kind.ends_with("Window") or kind.ends_with("Slit"):
			draw_rect(Rect2(c-Vector2(3,8),Vector2(6,12)),ink)
			draw_line(c+Vector2(0,-7),c+Vector2(0,3),gild,2.,true)
