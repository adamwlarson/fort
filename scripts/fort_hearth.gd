class_name FortHearth
extends PanelContainer

var world:FortWorld
var detail:Label
var upgrade:Button
var boons:Dictionary={}
var tiers:=preload("res://scripts/fort_tiers.gd").new()
var attunement:Label
var district:Label
var balance:Label

func _ready()->void:
	position=Vector2(300,67);size=Vector2(680,0);theme=FortInterface.theme()
	FortInterface.panel(self,25)
	var stack:=VBoxContainer.new();stack.add_theme_constant_override("separation",10);add_child(stack)
	var header:=HBoxContainer.new()
	stack.add_child(header)
	var title:=Label.new();title.text="Hearth & frontier";FortInterface.heading(title,26);title.size_flags_horizontal=Control.SIZE_EXPAND_FILL;header.add_child(title)
	district=Label.new();district.add_theme_color_override("font_color",FortInterface.JADE);header.add_child(district)
	stack.add_child(tiers)
	detail=Label.new();detail.add_theme_constant_override("line_spacing",4);detail.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;detail.custom_minimum_size=Vector2(540,0);stack.add_child(detail)
	balance=Label.new()
	balance.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	balance.add_theme_color_override("font_color",FortInterface.GOLD)
	stack.add_child(balance)
	upgrade=Button.new();FortInterface.action(upgrade,true);upgrade.custom_minimum_size.y=46;upgrade.pressed.connect(func():world.request_action("upgrade_hearth",{"level":world.hearth_level}));stack.add_child(upgrade)
	# Fort 31: boons bought with each biome's own material.
	var heading:=Label.new();heading.name="BoonHeading";heading.text="ATTUNEMENT   /   Permanent crew bonuses unlock with biome materials";heading.add_theme_font_size_override("font_size",13);heading.add_theme_color_override("font_color",FortInterface.GOLD);stack.add_child(heading);attunement=heading
	var list:=VBoxContainer.new();list.add_theme_constant_override("separation",4);stack.add_child(list)
	for kind in GameData.RARE:
		var boon:=Button.new();boon.alignment=HORIZONTAL_ALIGNMENT_LEFT;boon.custom_minimum_size.y=30;boon.add_theme_font_size_override("font_size",12);list.add_child(boon);boons[kind]=boon
		boon.pressed.connect(func():world.request_action("attune",{"kind":kind,"rank":FortAttune.rank(world,kind)}))
	var close:=Button.new();close.text="BACK TO THE CREW";close.pressed.connect(close_panel);stack.add_child(close)
	hide()

func open_panel()->void:
	if world.menu_open or world.is_night or world.local_player().position.length()>5:return
	world.menu_open=true;show();Input.mouse_mode=Input.MOUSE_MODE_VISIBLE

func close_panel()->void:
	hide();world.menu_open=false;Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

func _process(_delta:float)->void:
	if not visible:return
	var p:=world.local_player()
	if not world.menu_open or not p or p.health<=0 or p.position.length()>5 or world.is_night or world.ended:close_panel();return
	size.y=get_combined_minimum_size().y
	position.y=maxf(20,(720.0-size.y)*.5)
	var level:=world.hearth_level
	tiers.show_tier(level,GameData.MAX_HEARTH)
	district.text="TIER  %d  /  %d"%[level,GameData.MAX_HEARTH]
	attunement.visible=false
	for kind in boons:
		var boon:Button=boons[kind];var rank:=FortAttune.rank(world,kind)
		boon.visible=world.expedition.has_rare(kind) or rank>0 or int(world.shared.get(kind,0))>0
		if boon.visible:attunement.visible=true
		var title:="%s  %s %s"%[FortGlyphs.g(kind),FortAttune.BOONS[kind].name,"I".repeat(rank) if rank>0 else ""]
		if rank>=FortAttune.MAX_RANK:boon.text=title+"   /   complete";boon.disabled=true;continue
		var price:=FortAttune.cost(kind,rank+1)
		boon.text="%s   ·   %s per rank   ·   %s"%[title,FortAttune.BOONS[kind].each,GameData.supplies_text(price,true)]
		boon.disabled=false
		for resource in price:
			if int(world.shared.get(resource,0))<int(price[resource]):boon.disabled=true
	balance.visible=level<GameData.MAX_HEARTH
	if level>=GameData.MAX_HEARTH:
		detail.text="TIER 8 / ETERNAL HEARTH\n4,500 health · 643m frontier · 340m build radius\nAll five randomized biomes revealed. Nights continue endlessly.\nPress G beside a defense to reinforce or salvage it."
		upgrade.text="HEARTH FULLY UPGRADED";upgrade.disabled=true;return
	var cost:=world.expedition.upgrade_cost(level)
	var region:String=["RUSTSCAR & ELDERWOOD","STORMGLASS & FROSTVEIN"][level-1] if level<3 else "UNEXPLORED RANDOM BIOME"
	var reach:float=[65,115][level-1] if level<3 else world.build_radius()+45
	detail.text="TIER %d → %d / %s\n+500 hearth health / Build radius %dm → %dm\n72 more deposits and higher equipment and tower levels.\nRaid pressure +10%%   ·   Enemy health +5%%\nRaids also grow with the fort you build (strength %d, raid +%d%%)."%[level,level+1,region,world.build_radius(),reach,roundi(FortBalance.strength(world)),roundi((FortBalance.pressure(FortBalance.strength(world),level)-1.0)*100.0)]
	detail.text+="\nEach upgrade adds 30 seconds of daylight and lengthens the night."
	var shortfall:Dictionary={}
	for kind in cost:
		var debt:=int(cost[kind])-int(world.shared.get(kind,0))
		if debt>0:shortfall[kind]=debt
	balance.text="Shared cost    "+FortGlyphs.cost(cost)
	if not shortfall.is_empty():balance.text+="      ·      Still needed    "+FortGlyphs.cost(shortfall)
	upgrade.disabled=not shortfall.is_empty()
	upgrade.text="UPGRADE TO TIER %d"%(level+1) if not upgrade.disabled else "DEPOSIT MORE SHARED SUPPLIES"
