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
	var plans:=world.pieces.plans
	var state:=[world.build_tab,world.pieces.index,world.hearth_level,hash(world.shared),plans.active,plans.index,plans.line,world.expedition.realms.marks.size(),world.roads.revision]
	if state!=last_selection:
		last_selection=state
		queue_redraw()

func text(pos:Vector2,value:String,color:Color,size:int,width:=-1.0)->void:
	draw_string(ThemeDB.fallback_font,pos,value,HORIZONTAL_ALIGNMENT_LEFT,width,size,color)

const DRAWINGS:=preload("res://assets/patterns38.png")
func illustration(number:int,at:Vector2,size:float)->void:
	var from:=Rect2((number%8)*144,(number/8)*120,144,120)
	var dest:=Rect2(at,Vector2(size,size*5./6.))
	draw_texture_rect_region(DRAWINGS,Rect2(dest.position+Vector2(0,3),dest.size),from,Color(0,0,0,.56))
	draw_texture_rect_region(DRAWINGS,dest,from)

func _draw()->void:
	var plans:=world.pieces.plans
	var tabs:=world.build_tabs();var width:=375.0/tabs.size()
	if plans.active:
		draw_style_box(frame,Rect2(LEFT,30,370,36))
		text(Vector2(LEFT+16,53),"Z    /    MASTER PLANS",FortInterface.GOLD,15)
		text(Vector2(LEFT+239,52),"1–8   ·   Wheel",FortInterface.MUTED,13)
	else:
		for i in tabs.size():
			var rect:=Rect2(LEFT+i*width,34,width-3,26)
			draw_style_box(active if i==world.build_tab else frame,rect)
			draw_string(ThemeDB.fallback_font,rect.position+Vector2(0,17),tabs[i],HORIZONTAL_ALIGNMENT_CENTER,rect.size.x,10,FortInterface.PAPER if i==world.build_tab else FortInterface.MUTED)
	if world.build_tab<2:return
	var items:Array=plans.BOOK if plans.active else FortPieces.TABS[world.build_tab-2].items
	var selected:int=plans.index if plans.active else world.pieces.index
	var h:=99. if plans.active else 83.
	var start:=75. if plans.active else TOP
	var desc:=""
	var base:=8
	for j in range(world.build_tab-2):base+=FortPieces.TABS[j].items.size()
	for i in items.size():
		var rect:=Rect2(Vector2(LEFT+(i%2)*STEP.x,start+int(i/2)*h),Vector2(CARD.x,h-5))
		var chosen:=i==selected
		var at:=rect.position
		var spec:Dictionary={}
		if plans.active:
			var price:Dictionary={}
			for entry in plans.recipe(i,FortPieces.key(0,0,0,0),0):
				var fee:=FortPieces.cost(entry.kind)
				for r in fee:price[r]=int(price.get(r,0))+fee[r]
			spec={"name":items[i][0],"tier":items[i][2],"cost":price,"desc":items[i][1]}
		else:spec=FortPieces.KINDS[items[i]]
		if chosen:desc=spec.desc
		draw_style_box(active if chosen else frame,rect)
		text(at+Vector2(11,19),"%d  %s"%[(i+1)%10,spec.name],FortInterface.GOLD if chosen else FortInterface.PAPER,13,166)
		illustration(i if plans.active else base+i,at+(Vector2(101,24) if plans.active else Vector2(109,21)),74 if plans.active else 62)
		text(at+Vector2(10,44),FortGlyphs.cost(spec.cost),FortInterface.PAPER,12,108)
		var missing:Dictionary={}
		for resource in spec.cost:
			var short:=int(spec.cost[resource])-int(world.shared.get(resource,0))
			if short>0:missing[resource]=short
		var note:="Ready" if missing.is_empty() else "Need "+FortGlyphs.cost(missing)
		if world.hearth_level<int(spec.get("tier",1)):note="Hearth %d"%spec.tier
		if spec.has("gift") and world.roads.level(spec.gift)<spec.favor:
			note="%s  %d"%[world.roads.NAMES[spec.gift-6],spec.favor]
		if spec.get("station","") in GameData.RARE and not world.expedition.realms.marks.has(spec.station):
			note="Find  ·  Tier %d"%(3+world.expedition.rare_rank(spec.station))
		text(at+Vector2(10,65),note,FortInterface.JADE if note=="Ready" else FortInterface.WARNING,11,108)
	var box:=Rect2(LEFT,start+ceili(items.size()/2.0)*h+1,370,81)
	draw_style_box(frame,box)
	draw_multiline_string(ThemeDB.fallback_font,box.position+Vector2(12,18),desc,HORIZONTAL_ALIGNMENT_LEFT,345,12,3,FortInterface.PAPER)
	var guide:="Z   Pieces     ·     V   Find a site     ·     Q   Turn" if plans.active else "Z   Plans    ·    L   Line    ·    Y   Copy    ·    Ctrl + Z   Undo"
	text(box.position+Vector2(12,67),guide,FortInterface.GOLD,12,348)
