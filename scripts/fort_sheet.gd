class_name FortSheet
extends Control

## Personal progress and crew gifts. This panel stays live in multiplayer.
const U:=preload("res://scripts/fort_interface.gd")
const S:=preload("res://scripts/fort_stats.gd")
const LEFT:=0
const MIDDLE:=338
const RIGHT:=729
var world:FortWorld
var panel:PanelContainer
var page:Control
var gear:Label
var summary:Label
var xp_bar:ProgressBar
var rows:Dictionary={}
var points:Label
var title:Label
var crest:Label
var chapter:Label
var next_reward:Label
var footer:Label
var receipt:Tween
var cache_caption:Label
var cache_count:Label
var cache_buttons:Array[Button]=[]
var rune_buttons:Dictionary={}
var rune_slots:Label
var rune_tip:Label
var stamp:Array=[]
var serial:=0
var level:=1
const TIP:="Earn XP by exploring, building, gathering and fighting. Choose a gift for your crew every five levels."

func caption(parent:Control,at:Vector2,extent:Vector2,points_size:int,ink:Color,words:="",align:=HORIZONTAL_ALIGNMENT_LEFT)->Label:
	var label:=Label.new()
	label.position=at
	label.size=extent
	label.mouse_filter=Control.MOUSE_FILTER_IGNORE
	label.clip_text=true
	label.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	label.horizontal_alignment=align
	label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	label.text=words
	label.add_theme_font_size_override("font_size",points_size)
	label.add_theme_color_override("font_color",ink)
	parent.add_child(label)
	return label

func heading(at:Vector2,words:String)->Label:
	var label:=caption(page,at,Vector2(295,31),22,U.GOLD,words)
	U.heading(label,22)
	return label

func _ready()->void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	theme=U.theme()
	panel=PanelContainer.new()
	panel.position=Vector2(70,48)
	panel.size=Vector2(1140,624)
	U.panel(panel,30)
	add_child(panel)
	page=Control.new()
	panel.add_child(page)
	page.draw.connect(_draw_trim)
	_build_header()
	_build_gear()
	_build_stats()
	_build_runes()
	footer=caption(page,Vector2(0,542),Vector2(830,24),13,U.MUTED,TIP)
	caption(page,Vector2(885,542),Vector2(192,24),13,U.GOLD,"TAB  /  Esc     Close",HORIZONTAL_ALIGNMENT_RIGHT)
	hide()

func _build_header()->void:
	crest=caption(page,Vector2(0,10),Vector2(74,50),26,U.PAPER,"",HORIZONTAL_ALIGNMENT_CENTER)
	crest.add_theme_font_override("font",U.face())
	title=caption(page,Vector2(91,2),Vector2(280,38),26,U.GOLD)
	U.heading(title,26)
	summary=caption(page,Vector2(93,40),Vector2(282,23),14,U.PAPER)
	chapter=caption(page,Vector2(394,7),Vector2(350,25),15,U.JADE)
	xp_bar=ProgressBar.new()
	xp_bar.position=Vector2(392,41)
	xp_bar.size=Vector2(347,12)
	xp_bar.show_percentage=false
	xp_bar.step=.01
	var bg:=U.plate(Color("#081828"),Color("#78694f"))
	bg.profile=U.Metal.Profile.METER
	xp_bar.add_theme_stylebox_override("background",bg)
	var fill:=U.plate(Color("#31b1ab"),Color("#79e5cd"))
	fill.profile=U.Metal.Profile.METER
	xp_bar.add_theme_stylebox_override("fill",fill)
	page.add_child(xp_bar)
	caption(page,Vector2(774,5),Vector2(303,22),12,U.GOLD,"NEXT MILESTONE",HORIZONTAL_ALIGNMENT_RIGHT)
	next_reward=caption(page,Vector2(745,32),Vector2(332,25),15,U.PAPER,"",HORIZONTAL_ALIGNMENT_RIGHT)

func _build_gear()->void:
	heading(Vector2(LEFT,96),"Equipment")
	var forge:=Button.new();forge.text="Gear   /   I";U.action(forge)
	forge.position=Vector2(173,94);forge.size=Vector2(126,36);page.add_child(forge)
	forge.pressed.connect(func():close_panel();world.hud.outfitter.open_panel())
	gear=caption(page,Vector2(LEFT,137),Vector2(307,142),14,U.PAPER)
	gear.add_theme_constant_override("line_spacing",5)
	gear.vertical_alignment=VERTICAL_ALIGNMENT_TOP
	gear.mouse_filter=Control.MOUSE_FILTER_PASS
	gear.max_lines_visible=6
	heading(Vector2(LEFT,284),"Crew cache")
	cache_count=caption(page,Vector2(139,288),Vector2(166,24),14,U.JADE,"",HORIZONTAL_ALIGNMENT_RIGHT)
	cache_caption=caption(page,Vector2(LEFT,320),Vector2(309,26),13,U.MUTED)
	for i in S.CACHE_NAMES.size():
		var button:=Button.new()
		button.position=Vector2(0,355+i*54)
		button.size=Vector2(307,47)
		page.add_child(button)
		button.pressed.connect(func():world.request_action("stat_point",{"stat":"cache/%d/%d"%[serial,i]}))
		caption(button,Vector2(16,0),Vector2(84,47),15,U.PAPER,S.CACHE_NAMES[i])
		caption(button,Vector2(98,0),Vector2(191,47),15,U.GOLD,"",HORIZONTAL_ALIGNMENT_RIGHT)
		cache_buttons.append(button)

func _build_stats()->void:
	heading(Vector2(MIDDLE,96),"Attributes")
	points=caption(page,Vector2(MIDDLE+129,99),Vector2(225,24),15,U.JADE,"",HORIZONTAL_ALIGNMENT_RIGHT)
	for i in S.STATS.size():
		var stat:String=S.STATS[i]
		var y:=137+i*54
		var name_label:=caption(page,Vector2(MIDDLE,y),Vector2(194,20),15,U.PAPER)
		caption(page,Vector2(MIDDLE,y+21),Vector2(317,19),12,U.MUTED,S.EFFECT[stat])
		var value:=caption(page,Vector2(MIDDLE+192,y),Vector2(110,20),13,U.JADE,"",HORIZONTAL_ALIGNMENT_RIGHT)
		var plus:=Button.new()
		plus.text="+"
		U.action(plus)
		plus.position=Vector2(MIDDLE+314,y+2)
		plus.size=Vector2(40,38)
		plus.tooltip_text="Spend one stat point on "+S.NAMES[stat]
		plus.pressed.connect(func():world.request_action("stat_point",{"stat":stat}))
		page.add_child(plus)
		rows[stat]={"name":name_label,"value":value,"plus":plus,"rank":0}

func _build_runes()->void:
	heading(Vector2(RIGHT,96),"Runestones")
	rune_slots=caption(page,Vector2(RIGHT+138,99),Vector2(209,24),14,U.JADE,"",HORIZONTAL_ALIGNMENT_RIGHT)
	for key in S.RUNES:
		var spec:Dictionary=S.RUNES[key]
		var button:=Button.new()
		button.position=Vector2(RIGHT,135+rune_buttons.size()*60)
		button.size=Vector2(350,54)
		page.add_child(button)
		var rune_name:=caption(button,Vector2(56,4),Vector2(152,22),15,U.PAPER,spec.name)
		var effect:=caption(button,Vector2(56,25),Vector2(288,22),13,U.MUTED,spec.effect)
		var badge:=caption(button,Vector2(205,5),Vector2(129,20),12,U.GOLD,"",HORIZONTAL_ALIGNMENT_RIGHT)
		button.pressed.connect(func():
			var p:=world.local_player()
			if p:world.request_action("stat_point",{"stat":"rune/"+S.toggle(p,key)}))
		button.draw.connect(_draw_rune.bind(button,key))
		rune_buttons[key]={"button":button,"badge":badge,"title":rune_name,"effect":effect,"chosen":false}
	rune_tip=caption(page,Vector2(RIGHT,496),Vector2(350,22),12,U.MUTED)

func _draw_trim()->void:
	for y in [81,531]:
		page.draw_line(Vector2(0,y),Vector2(1080,y),U.LINE,1.,true)
		for x in [322,711]:U.diamond(page,Vector2(x,y),6.,U.JADE)
	for x in [322,711]:
		page.draw_line(Vector2(x,89),Vector2(x,523),Color(U.LINE,.55),1.,true)
	for i in S.STATS.size():
		var rank:int=rows[S.STATS[i]].rank
		var y:=180+i*54
		for j in S.MAX_RANK:
			var x:=MIDDLE+j*30
			page.draw_rect(Rect2(x,y,27,2),U.JADE if j<rank else Color("#284153"))
	# The rim represents progress through the current set of ten levels.
	var centre:=Vector2(37,35)
	var sagas:=S.saga(level)
	var tint:Color=U.JADE if not sagas else S.RUNES[S.RUNES.keys()[(sagas-1)%S.RUNES.size()]].tint
	page.draw_circle(centre,34,U.LINE,true,-1,true)
	page.draw_circle(centre,32,Color("#0c1725"),true,-1,true)
	page.draw_circle(centre,24,tint.darkened(.73),true,-1,true)
	for i in 10:
		var angle:=TAU*i/10.-PI*.5
		var c:=tint if i<level%10 else Color("#5b5852")
		page.draw_arc(centre,28,angle+.045,angle+TAU/10.-.045,8,c,3.,true)
	for side in [-1,1]:
		U.diamond(page,centre+Vector2.RIGHT*side*33.,5.,tint)
	U.diamond(page,centre+Vector2.UP*33.,6.,tint)

func _draw_rune(button:Button,key:String)->void:
	var tint:Color=S.RUNES[key].tint if not button.disabled else Color("#86939c")
	var centre:=Vector2(29,27)
	var chosen:bool=rune_buttons[key].chosen
	button.draw_circle(centre,18,tint if chosen else tint.darkened(.52),true,-1,true)
	button.draw_circle(centre,16,tint.darkened(.80),true,-1,true)
	# Small hand-drawn glyphs distinguish runes even without the gem colour.
	var strokes:Array
	match key:
		"stride":strokes=[[-7,10,3,-9,8,-3,-1,0],[-7,-5,-1,0]]
		"roots":strokes=[[0,-10,0,8],[-7,-6,0,-1,7,-6],[-7,7,0,1,7,7]]
		"ember":strokes=[[0,-11,7,1,0,10,-7,1,0,-11],[0,1,0,8]]
		"echo":strokes=[[-7,-4,0,-9,7,-4,0,1,-7,-4],[-7,4,0,9,7,4]]
		"spring":strokes=[[0,-10,0,10],[-8,-5,8,5],[-8,5,8,-5]]
		"lore":strokes=[[-8,-6,0,-2,8,-6,8,5,0,9,-8,5,-8,-6],[0,-2,0,9],[0,-8,0,-7]]
	for path in strokes:
		var line:=PackedVector2Array()
		for i in range(0,path.size(),2):line.append(centre+Vector2(path[i],path[i+1]))
		button.draw_polyline(line,tint,2.1,true)

func open_panel()->void:
	if world.menu_open or world.ended or not world.local_player():return
	world.menu_open=true
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	show()
	stamp=[]
	serial=0
	footer.text=TIP
	if receipt:receipt.kill()
	footer.modulate=Color.WHITE
	footer.add_theme_color_override("font_color",U.MUTED)
	refresh()

func close_panel()->void:
	if not visible:return
	hide()
	world.menu_open=false
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

func toggle()->void:
	if visible:close_panel()
	else:open_panel()

func _process(_delta:float)->void:
	if visible:refresh()

func refresh()->void:
	var p:=world.local_player()
	if not p:return
	var current:=[
		p.peer_id,p.level,p.stats_revision,p.stat_points,p.xp,p.legacy_claims,p.rune,
		p.progression_revision,p.weapon,p.weapon_revision,p.loadout_revision,
		p.carry_limit,p.max_health,world.hearth_level,p.health>0,
		FortCooking.has(p,"fiery"),FortCooking.has(p,"bountiful")]
	if current==stamp:return
	stamp=current
	level=p.level
	var data:=GameData.class_data(p.class_id)
	crest.text=str(level)
	crest.add_theme_font_size_override("font_size",26 if level<100 else (19 if level<10000 else 13))
	title.text=p.display_name
	summary.text="%s    ·    %s [F]"%[data.name,data.ability]
	var saga:=S.saga(level)
	chapter.text="Level %d    ·    %d / %d XP"%[level,p.xp,S.need(level)]
	if saga:chapter.text+="    ·    Saga %d"%saga
	xp_bar.value=100.*p.xp/S.need(level)
	next_reward.text=_forecast()
	_refresh_gear(p)
	_refresh_caches(p)
	_refresh_runes(p)
	points.text="%d point%s available"%[p.stat_points,"" if p.stat_points==1 else "s"]
	if level>S.STATS.size()*S.MAX_RANK and p.stat_points==0:points.text="Mastered    ·    +%d gold per level"%S.GOLD_PER_LEVEL
	for stat in S.STATS:
		var row:Dictionary=rows[stat]
		row.rank=S.rank(p,stat)
		row.name.text="%s   %d / %d"%[S.NAMES[stat],row.rank,S.MAX_RANK]
		row.value.text=S.value_text(p,stat)
		row.plus.disabled=p.stat_points<=0 or row.rank>=S.MAX_RANK or p.health<=0
	page.queue_redraw()

func _forecast()->String:
	var next:=(S.caches(level)+1)*5
	if level>=S.LEGEND and next%10==0:return "Level %d   /   Saga %d and double cache"%[next,S.saga(next)]
	if next==S.LEGEND:return "Level 60   /   Second rune slot and Saga 1"
	for spec in S.RUNES.values():
		if level<spec.level and spec.level<=next:
			return "Level %d   /   %s rune%s"%[spec.level,spec.name," and cache" if spec.level==next else ""]
	return "Level %d   /   Crew cache"%next

func _refresh_gear(p:FortPlayer)->void:
	var weapon:Dictionary=GameData.WEAPONS[p.weapon]
	var owned:=PackedStringArray()
	for kind in p.owned_weapons:
		if kind!=p.weapon:owned.append(GameData.WEAPONS[kind].name)
	var lines:=PackedStringArray()
	lines.append(GameData.weapon_title(p))
	lines.append("%d damage  ·  %.2fs cooldown  ·  %dm"%[roundi(float(weapon.damage)*p.weapon_power(p.weapon)),float(weapon.cooldown)*S.cooldown_multiplier(p),int(weapon.range)])
	lines.append("Also carried    "+(", ".join(owned) if not owned.is_empty() else "None"))
	lines.append("Armor    "+("Ironheart plate  (+40%s)"%FortGlyphs.g("hp") if p.armor else "Travelling clothes"))
	lines.append("Backpack    "+(GameData.BACKPACKS[p.backpack_level-1].name if p.backpack_level>0 else "Belt pouches"))
	lines.append("Relics    "+(", ".join(p.relics) if not p.relics.is_empty() else "None discovered"))
	gear.text="\n".join(lines)
	gear.tooltip_text=gear.text

func _refresh_caches(p:FortPlayer)->void:
	var pending:=S.caches(level)-p.legacy_claims
	if serial>0 and p.legacy_claims>=serial:
		# Confirm the host's reply, not just the local click.
		if receipt:receipt.kill()
		footer.text="Level %d cache delivered to shared storage."%(p.legacy_claims*5)
		footer.add_theme_color_override("font_color",U.JADE)
		receipt=create_tween()
		receipt.tween_property(footer,"modulate:a",1.,.18).from(.25)
		receipt.tween_interval(2.5)
		receipt.tween_callback(func():
			footer.text=TIP
			footer.add_theme_color_override("font_color",U.MUTED))
	serial=p.legacy_claims+1
	var big:=S.double_cache(serial)
	cache_count.text="%d ready"%pending if pending else "Unlocks at level %d"%(serial*5)
	cache_caption.text="Choose one gift for shared storage." if pending else "Preview the next three choices."
	if big:cache_caption.text="Saga %d    ·    Double supplies, choose one"%S.saga(serial*5)
	for i in cache_buttons.size():
		var button:=cache_buttons[i]
		var stock:=S.reward(world,serial,i)
		button.disabled=pending<=0 or p.health<=0
		button.mouse_default_cursor_shape=CURSOR_ARROW if button.disabled else CURSOR_POINTING_HAND
		button.get_child(1).text=GameData.supplies_text(stock,true)
		var contents:=PackedStringArray()
		for item in stock:contents.append("%d %s"%[stock[item],GameData.resource_name(item)])
		button.tooltip_text=", ".join(contents)
		button.modulate=Color.WHITE if pending else Color("#a5b6c8")

func _refresh_runes(p:FortPlayer)->void:
	var equipped:=p.rune.split(",",false)
	var cap:=S.slots(level)
	rune_slots.text="%d / %d equipped"%[equipped.size(),cap]
	for key in rune_buttons:
		var row:Dictionary=rune_buttons[key]
		var spec:Dictionary=S.RUNES[key]
		var button:Button=row.button
		button.disabled=level<spec.level or p.health<=0
		button.mouse_default_cursor_shape=CURSOR_ARROW if button.disabled else CURSOR_POINTING_HAND
		row.chosen=key in equipped
		row.title.add_theme_color_override("font_color",U.MUTED if button.disabled else spec.tint)
		row.badge.text="LEVEL %d"%spec.level if level<spec.level else ("EQUIPPED" if row.chosen else "EQUIP")
		row.badge.add_theme_color_override("font_color",U.MUTED if button.disabled else (U.GOLD if row.chosen else U.JADE))
		if row.chosen!=row.get("painted",null):
			var skin:=U.plate(Color("#103d48") if row.chosen else Color("#132b3e"),spec.tint if row.chosen else Color("#425870"))
			button.add_theme_stylebox_override("normal",skin)
			row.painted=row.chosen
			button.queue_redraw()
	rune_tip.text="Equip two runes from level 60."
	if level>=S.LEGEND:
		rune_tip.text="Select a rune to equip or remove it."
		if equipped.size()==2:rune_tip.text="Equipping another rune replaces "+S.RUNES[equipped[0]].name+"."
