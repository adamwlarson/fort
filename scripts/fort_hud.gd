class_name FortHUD
extends CanvasLayer

var stable:=preload("res://scripts/fort_stable.gd").new()
var journal:=preload("res://scripts/fort_journal.gd").new()
var outfitter:=preload("res://scripts/fort_outfitter.gd").new()
var house:=preload("res://scripts/fort_home_menu.gd").new()
var world: Node3D
var top:PanelContainer
var lower:PanelContainer
var portrait_ready:=false
var build_detail:Label
var phase: Label
var economy: Label
var crew: Label
var crew_right:Label
var objective: Label

func _marshal_bar()->void:
	if not objective.text.begins_with("VARGAN"):return
	var boss:Dictionary=world.enemies.get(FortEncounters.Legion.MARSHAL,{})
	if boss.get("kind")!="Vargan":return
	var hp:=clampf(float(boss.hp)/boss.max_hp,0.,1.)
	var y:=objective.size.y-3.
	var span:=objective.size.x-82.
	objective.draw_rect(Rect2(40.,y-1.,span+2.,6.),Color("150f1b"))
	objective.draw_rect(Rect2(41.,y,span,4.),Color("5b2332"))
	objective.draw_rect(Rect2(41.,y,span*hp,4.),Color("ff8758") if hp<.5 else Color("ed4661"))
	for x in [41.,objective.size.x*.5,41.+span]:
		var point:=Vector2(x,y+2.)
		objective.draw_colored_polygon(PackedVector2Array([point+Vector2.UP*5,point+Vector2.RIGHT*4,point+Vector2.DOWN*5,point+Vector2.LEFT*4]),FortInterface.GOLD)

var guide_marker:Label
var prompt: Label
var pack: Label
var ability: Label
var ribbon_keys:=preload("res://scripts/fort_ribbon.gd").new()
var notice: Label
var build: Label
var vitals: ProgressBar
var hearth: ProgressBar
var menu: PanelContainer
var damage: ColorRect
var compass: Label
var map: FortMinimap
var build_cards: Array[PanelContainer] = []
var card_costs: Array[Label] = []
var card_status: Array[Label] = []
var stock_panel: PanelContainer
var stock_contents: Label
var stock_action: Label
var stock_progress: Label
var stock_meter: ProgressBar
var hints: Label
var menu_scrim: ColorRect
var graphics:FortGraphicsPanel
var stock_icons:HFlowContainer
var forge:FortForge
var weapon_label:Label
var hearth_menu:FortHearth
var upgrade_menu:FortUpgradeMenu
var combat_overlay:FortCombatOverlay
var siege_indicators:FortSiegeIndicators
var fps_toggle:CheckButton
var fps_counter:Label
var fps_refresh:=0.0
var controls:FortControls
var merchant:FortMerchant
var cook:FortCookMenu
var boosts:Label
var sheet:FortSheet
var down_banner:Label
var hp_text:Label
var xp_bar:ProgressBar
var stock_labels:Dictionary={}
static var test_settings_file:=""

static func fps_settings_path()->String:
	if "--fort-test" in OS.get_cmdline_user_args():return test_settings_file if test_settings_file!="" else "res://build/fps_settings_%d.cfg"%OS.get_process_id()
	return "user://display_settings.cfg"

func set_fps_display(enabled:bool)->void:
	fps_counter.visible=enabled;fps_refresh=0
	save_display_preference("show_fps",enabled)

func save_display_preference(key:String,enabled:bool)->void:
	var config:=ConfigFile.new();config.load(fps_settings_path());config.set_value("display",key,enabled)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(fps_settings_path()).get_base_dir())
	if config.save(fps_settings_path())!=OK:world.show_toast("Setting changed for this game only. Could not save the preference.")

func _ready() -> void:
	world=get_parent()
	top=panel(Vector2(12,12),Vector2(352,76))
	phase=label(top,Vector2(38,9),14,FortInterface.GOLD)
	phase.draw.connect(_draw_phase)
	phase.add_theme_font_override("font",FortInterface.face())
	hearth=bar(top,Vector2(190,10),Vector2(147,8),FortInterface.GOLD)
	economy=label(top,Vector2(190,20),12,FortInterface.PAPER)
	stock_icons=HFlowContainer.new()
	stock_icons.position=Vector2(14,42)
	stock_icons.size=Vector2(326,22)
	stock_icons.add_theme_constant_override("h_separation",12)
	stock_icons.add_theme_constant_override("v_separation",3)
	top.get_node("Content").add_child(stock_icons)
	for kind in GameData.RESOURCES+["gold"]:
		var chip:=Label.new();chip.name=kind;chip.add_theme_font_size_override("font_size",14);chip.add_theme_color_override("font_color",FortInterface.PAPER)
		chip.tooltip_text=kind.capitalize()+" in the shared stockpile";chip.mouse_filter=Control.MOUSE_FILTER_PASS;stock_icons.add_child(chip);stock_labels[kind]=chip
	objective=label(null,Vector2(381,12),15,FortInterface.PAPER)
	objective.size=Vector2(518,37)
	objective.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	objective.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	var ribbon:=FortInterface.banner()
	objective.add_theme_stylebox_override("normal",ribbon)
	objective.draw.connect(_marshal_bar)
	objective.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	guide_marker=label(null,Vector2.ZERO,14,Color("#ffe19a"))
	guide_marker.size=Vector2(170,48)
	guide_marker.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	guide_marker.hide()
	down_banner=label(null,Vector2(330,71),15,Color("#ff9c87"))
	down_banner.size=Vector2(620,22);down_banner.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	crew=label(null,Vector2(-400,-400),12,Color("#c3d7cd"));crew.hide()
	crew_right=label(null,Vector2(-400,-400),12,Color("#c3d7cd"));crew_right.hide()
	lower=panel(Vector2(12,642),Vector2(308,66))
	hp_text=label(lower,Vector2(243,6),15,FortInterface.PAPER)
	vitals=bar(lower,Vector2(69,13),Vector2(164,10),Color("#e5795d"))
	pack=label(lower,Vector2(69,30),13,FortInterface.PAPER)
	xp_bar=bar(lower,Vector2(69,54),Vector2(225,4),FortInterface.JADE)
	ability=label(null,Vector2(330,669),14,FortInterface.PAPER)
	ability.size=Vector2(620,43);ability.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	ability.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	ability.add_theme_stylebox_override("normal",FortInterface.banner(Color("#0b1a2bf5"),Color("#b49054")))
	ability.position.y=665
	ribbon_keys.size=ability.size
	ability.add_child(ribbon_keys)
	prompt=label(null,Vector2(340,612),16,FortInterface.GOLD)
	prompt.size=Vector2(600,37);prompt.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	prompt.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	prompt.add_theme_stylebox_override("normal",FortInterface.banner(Color("#172433ef")))
	prompt.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	notice=label(null,Vector2(340,66),15,Color("#f1ce8f"))
	notice.size=Vector2(600,60);notice.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;notice.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	build=label(null,Vector2(370,473),13,Color("#efd39f"))
	build.size=Vector2(530,75);build.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	compass=label(null,Vector2(1000,150),13,Color("#d1dfcd"))
	compass.size=Vector2(266,44);compass.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;compass.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	hints=label(null,Vector2(920,618),13,Color("#c8d0c6"))
	hints.hide()
	damage=ColorRect.new();damage.color=Color(0.7,0.05,0.01,0);damage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);damage.mouse_filter=Control.MOUSE_FILTER_IGNORE;damage.material=ShaderMaterial.new();damage.material.shader=preload("res://assets/shaders/hurt_edge.gdshader");add_child(damage)
	map=FortMinimap.new();map.world=world;add_child(map)
	menu_scrim=ColorRect.new()
	menu_scrim.color=Color(0.015,0.035,0.04,0.6)
	menu_scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu_scrim.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(menu_scrim);menu_scrim.hide()
	menu=panel(Vector2(220,90),Vector2(840,540))
	menu.mouse_filter=Control.MOUSE_FILTER_STOP
	FortInterface.panel(menu,28)
	menu.theme=FortInterface.theme()
	var columns:=HBoxContainer.new();columns.add_theme_constant_override("separation",36);menu.add_child(columns)
	var stack:=VBoxContainer.new();stack.size_flags_horizontal=Control.SIZE_EXPAND_FILL;stack.add_theme_constant_override("separation",13);columns.add_child(stack)
	var settings:=VBoxContainer.new();settings.size_flags_horizontal=Control.SIZE_EXPAND_FILL;settings.add_theme_constant_override("separation",8);columns.add_child(settings)
	var title:=Label.new();title.text="At camp";FortInterface.heading(title,30);stack.add_child(title)
	var options:=Label.new();options.text="Settings";FortInterface.heading(options,24);settings.add_child(options)
	var resume:=Button.new();resume.text="Resume expedition";FortInterface.action(resume,true);resume.custom_minimum_size.y=46;resume.pressed.connect(world.toggle_pause);stack.add_child(resume)
	controls=FortControls.new();controls.hud=self;add_child(controls)
	merchant=FortMerchant.new();merchant.world=world;add_child(merchant)
	cook=FortCookMenu.new();cook.world=world;add_child(cook)
	boosts=label(null,Vector2(14,612),12,Color("#9fe3cb"));boosts.size=Vector2(520,18)
	sheet=FortSheet.new();sheet.world=world;add_child(sheet)
	var controls_button:=Button.new();controls_button.name="ControlsButton";controls_button.text="Controls";controls_button.pressed.connect(controls.open_panel);stack.add_child(controls_button)
	graphics=FortGraphicsPanel.new();graphics.viewport=world.get_viewport();graphics.world=world;add_child(graphics)
	graphics.closed.connect(menu.show)
	var graphics_button:=Button.new();graphics_button.name="GraphicsButton";graphics_button.text="Graphics"
	graphics_button.pressed.connect(func():graphics.open_panel();menu.hide());stack.add_child(graphics_button)
	var unstuck:=Button.new();unstuck.name="UnstuckButton";unstuck.text="I'm stuck / move to safe ground";unstuck.custom_minimum_size.y=40
	unstuck.tooltip_text="Find clear ground nearby, or near the hearth if necessary. Keeps your pack and health. 15-second cooldown."
	unstuck.pressed.connect(func():world.request_action("unstuck");world.toggle_pause());stack.add_child(unstuck)
	var sensitivity:=Label.new();sensitivity.text="Mouse sensitivity";settings.add_child(sensitivity)
	var slider:=HSlider.new();slider.min_value=0.001;slider.max_value=0.005;slider.step=0.0001;slider.value=world.mouse_sensitivity;slider.value_changed.connect(func(value):world.mouse_sensitivity=value);settings.add_child(slider)
	var sound:=CheckButton.new();sound.text="Sound effects";sound.button_pressed=true;sound.toggled.connect(func(value):world.sound.enabled=value);settings.add_child(sound)
	var tunes:=CheckButton.new();tunes.text="Music";tunes.button_pressed=true;settings.add_child(tunes)
	tunes.toggled.connect(func(value):
		var music=world.get_parent().get("music")
		if music:music.enabled=value)
	for bus_title in ["Music","SFX","Voice","Ambience"]:
		var caption:=Label.new();caption.text={"Music":"Music volume","SFX":"Effects volume","Voice":"Voices volume","Ambience":"Ambience volume"}[bus_title];settings.add_child(caption)
		var level:=HSlider.new();level.min_value=0.0;level.max_value=1.0;level.step=.05;level.value=.8;settings.add_child(level)
		level.value_changed.connect(func(value):
			var bus:=AudioServer.get_bus_index(bus_title)
			if bus>=0:AudioServer.set_bus_volume_db(bus,linear_to_db(maxf(value/.8,.0001)));AudioServer.set_bus_mute(bus,value<=0.0))
	fps_toggle=CheckButton.new();fps_toggle.text="FPS and ping   ·   F3";fps_toggle.tooltip_text="Local frame rate and round-trip time to the host. Hosts see the highest crew ping.";settings.add_child(fps_toggle)
	var relay:=get_node("/root/Buildcade")
	if relay.role=="host":
		world.get_parent().invites.add_button(stack)
		var invite:=Button.new()
		invite.name="CopyRoomCode"
		invite.text="Copy room code   ·   "+relay.code
		invite.pressed.connect(func():
			DisplayServer.clipboard_set(relay.code)
			invite.text="Code copied   ·   "+relay.code)
		relay.room_lost.connect(invite.hide)
		settings.add_child(invite)
	var exit_button:=Button.new();exit_button.text="Leave fort";exit_button.custom_minimum_size.y=44;exit_button.pressed.connect(func():world.return_to_menu.emit("Returned to title."));stack.add_child(exit_button)
	if multiplayer.is_server():
		var save_button:=Button.new();save_button.text="Save expedition…";save_button.custom_minimum_size.y=40;stack.add_child(save_button);stack.move_child(save_button,stack.get_child_count()-2)
		save_button.pressed.connect(func():world.get_parent().save_menu.open_panel(true))
		var save_exit:=Button.new();save_exit.text="Save & return to title";save_exit.custom_minimum_size.y=40;stack.add_child(save_exit);stack.move_child(save_exit,stack.get_child_count()-2)
		save_exit.pressed.connect(world.get_parent().save_and_leave)
		exit_button.text="Leave without saving (click twice)"
		for connection in exit_button.pressed.get_connections():exit_button.pressed.disconnect(connection.callable)
		exit_button.pressed.connect(func():
			if not exit_button.has_meta("confirmed"):exit_button.set_meta("confirmed",true);exit_button.text="Confirm leave WITHOUT saving";return
			world.return_to_menu.emit("Left without a new save."))
	var flash:=CheckBox.new()
	flash.text="Reduce hit flashes"
	flash.toggled.connect(func(value:bool):
		world.reduced_flash=value
		save_display_preference("reduced_flash",value))
	settings.add_child(flash)
	var note:=Label.new();note.text="Time keeps moving while this menu is open.";note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;note.add_theme_color_override("font_color",FortInterface.MUTED);note.add_theme_font_size_override("font_size",13);stack.add_child(note)
	menu.hide()
	_build_work_panels()
	forge=FortForge.new();forge.world=world;add_child(forge)
	hearth_menu=FortHearth.new();hearth_menu.world=world;add_child(hearth_menu)
	upgrade_menu=FortUpgradeMenu.new();upgrade_menu.world=world;add_child(upgrade_menu)
	combat_overlay=FortCombatOverlay.new();combat_overlay.world=world;add_child(combat_overlay)
	siege_indicators=FortSiegeIndicators.new();siege_indicators.world=world;add_child(siege_indicators)
	var piece_bar:=FortPieceBar.new();piece_bar.world=world;piece_bar.name="PieceBar";add_child(piece_bar)
	weapon_label=label(null,Vector2(-400,-400),12,FortInterface.GOLD);weapon_label.hide()
	var metrics:=CanvasLayer.new();metrics.layer=30;world.add_child.call_deferred(metrics)
	fps_counter=label(null,Vector2(18,579),13,FortInterface.PAPER)
	remove_child(fps_counter);metrics.add_child(fps_counter)
	fps_counter.size=Vector2(206,26);fps_counter.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	fps_counter.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	fps_counter.add_theme_stylebox_override("normal",FortInterface.banner(Color("081722e8"),Color("93734c")))
	var config:=ConfigFile.new();config.load(fps_settings_path());var preference:Variant=config.get_value("display","show_fps",true)
	fps_toggle.button_pressed=preference is bool and preference;fps_counter.visible=fps_toggle.button_pressed
	fps_toggle.toggled.connect(set_fps_display)
	var reduced:Variant=config.get_value("display","reduced_flash",false)
	world.reduced_flash=reduced is bool and reduced
	flash.set_pressed_no_signal(world.reduced_flash)
	build_detail=label(null,Vector2(896,511),13,FortInterface.PAPER)
	build_detail.size=Vector2(370,63)
	build_detail.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var info_style:=FortInterface.frame();info_style.set_content_margin_all(10)
	build_detail.add_theme_stylebox_override("normal",info_style)
	build_detail.hide()
	build.add_theme_stylebox_override("normal",FortInterface.banner())
	build.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	build.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	journal.world=world;add_child(journal)
	house.w=world;add_child(house)
	stable.w=world;add_child(stable)
	outfitter.w=world;add_child(outfitter)

func icon(parent: Control, kind: String, pos: Vector2, extent := 48.0) -> void:
	var glyph := FortIcon.new()
	glyph.kind=kind;glyph.position=pos;glyph.size=Vector2.ONE*extent
	glyph.tint=GameData.resource_color(kind) if kind in ["wood","stone","crystal"] else FortInterface.GOLD
	parent.add_child(glyph)

func _build_work_panels() -> void:
	for i in GameData.BUILD_ORDER.size():
		var card := panel(Vector2(896+(i%2)*188,67+int((i%10)/2)*88),Vector2(182,82))
		var heading:=label(card,Vector2(36,8),14,FortInterface.PAPER)
		heading.text="%d  %s"%[(i+1)%10,GameData.BUILD_ORDER[i].capitalize()]
		heading.size=Vector2(139,22);heading.clip_text=true
		heading.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		icon(card.get_node("Content"),GameData.BUILD_ORDER[i],Vector2(6,5),25)
		var cost:=label(card,Vector2(9,31),13,FortInterface.PAPER);cost.size=Vector2(165,27);cost.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;card_costs.append(cost)
		var state:=label(card,Vector2(9,55),12,FortInterface.GOLD)
		state.size=Vector2(165,21);state.clip_text=true
		card_status.append(state)
		card.tooltip_text=GameData.BUILD_DESCS[i]
		build_cards.append(card)
		card.hide()
	stock_panel=panel(Vector2(390,422),Vector2(500,224))
	label(stock_panel,Vector2(20,15),13,FortInterface.GOLD).text="HEARTHHOLD / SHARED STOCKPILE"
	stock_action=label(stock_panel,Vector2(20,40),21,FortInterface.PAPER)
	stock_contents=label(stock_panel,Vector2(20,78),14,FortInterface.MUTED)
	stock_progress=label(stock_panel,Vector2(20,170),13,FortInterface.GOLD)
	stock_meter=bar(stock_panel,Vector2(20,198),Vector2(460,7),Color("#74b5a6"))
	stock_panel.hide()

func panel(pos:Vector2,size:Vector2)->PanelContainer:
	var root:=PanelContainer.new();root.position=pos;root.size=size
	var style:=FortInterface.frame()
	root.add_theme_stylebox_override("panel",style);root.mouse_filter=Control.MOUSE_FILTER_IGNORE;add_child(root)
	return root

func label(parent:Node,pos:Vector2,size:int,color:Color)->Label:
	var item:=Label.new();item.position=pos;item.add_theme_font_size_override("font_size",size);item.add_theme_color_override("font_color",color);item.add_theme_color_override("font_shadow_color",Color(0,0,0,0.8));item.add_theme_constant_override("shadow_offset_y",2);item.mouse_filter=Control.MOUSE_FILTER_IGNORE
	# PanelContainer would lay these out over one another; use a plain overlay.
	if parent:
		var overlay:Control=parent.get_node_or_null("Content")
		if not overlay:overlay=Control.new();overlay.name="Content";overlay.mouse_filter=Control.MOUSE_FILTER_IGNORE;parent.add_child(overlay)
		overlay.add_child(item)
	else:add_child(item)
	return item

func bar(parent:Node,pos:Vector2,size:Vector2,color:Color)->ProgressBar:
	var item:=ProgressBar.new();item.position=pos;item.size=size;item.show_percentage=false;item.mouse_filter=Control.MOUSE_FILTER_IGNORE
	item.add_theme_font_size_override("font_size",1)
	var bg:=FortInterface.plate(Color("#243942"),FortInterface.LINE);bg.profile=FortInterface.Metal.Profile.METER;item.add_theme_stylebox_override("background",bg)
	var fill:=FortInterface.plate(color,color);fill.profile=FortInterface.Metal.Profile.METER;item.add_theme_stylebox_override("fill",fill)
	var overlay:Control=parent.get_node("Content");overlay.add_child(item)
	item.size=size
	return item

func _input(event:InputEvent)->void:
	if event is InputEventKey and event.keycode==KEY_F3 and event.pressed and not event.echo:
		fps_toggle.button_pressed=not fps_toggle.button_pressed
		get_viewport().set_input_as_handled()

func _process(delta:float)->void:
	if fps_counter.visible:
		fps_refresh-=delta
		if fps_refresh<=0:
			fps_refresh=.25
			var prefix:=""
			var rtt:=-1
			if multiplayer.multiplayer_peer is ENetMultiplayerPeer:
				rtt=world.get_parent().crew_ping()
				prefix="Crew max  " if multiplayer.is_server() else "Ping  "
				prefix+=("%d ms"%rtt if rtt>=0 else "—")+"   ·   "
			fps_counter.text=prefix+"%d FPS"%Engine.get_frames_per_second()
			fps_counter.add_theme_color_override("font_color",FortInterface.WARNING if rtt>160 else FortInterface.PAPER)
	damage.color.a=move_toward(damage.color.a,0,delta*0.8)
	if not is_instance_valid(world) or (world.vaults and world.vaults.local()) or (world.kingdom and world.kingdom.local()):return
	menu_scrim.visible=world.menu_open
	menu_scrim.color.a=.06 if world.castle and world.castle.menu.panel.visible else .72
	if house.open:menu_scrim.color.a=.54 if house.page=="book" else .15
	var p:FortPlayer=world.local_player()
	phase.text="%s %d  ·  %02d:%02d"%["NIGHT" if world.is_night else "DAY",world.wave if world.is_night else world.wave+1,maxi(0,int(world.phase_time))/60,maxi(0,int(world.phase_time))%60]
	hearth.value=world.fort_health/world.fort_max_health*100
	economy.text="HEARTH %d   %d / %d"%[world.hearth_level,world.fort_health,world.fort_max_health]
	for kind in stock_labels:
		stock_labels[kind].text="%d%s"%[int(world.shared.get(kind,0)),FortGlyphs.g(kind)]
		stock_labels[kind].visible=kind in ["wood","stone","crystal"] or int(world.shared.get(kind,0))>0
	# The stockpile gains rows as new regions and cooking recipes unlock.
	stock_icons.size.y=maxf(22,stock_icons.get_combined_minimum_size().y)
	top.size.y=stock_icons.size.y+53
	top.visible=not world.ended and not world.menu_open
	lower.visible=not world.menu_open and not world.ended
	boosts.visible=lower.visible and not world.local_build_mode
	var downed:PackedStringArray=[]
	if p:
		weapon_label.text="[C] %s"%GameData.weapon_title(p)
		vitals.value=p.health/p.max_health*100
		hp_text.text="%d%s"%[int(p.health),FortGlyphs.g("hp")]
		xp_bar.value=100.0*p.xp/FortStats.need(p.level)
		pack.text="PACK %d/%d   %s"%[p.total_carried(),p.carry_limit,FortGlyphs.cost(p.carrying) if p.total_carried()>0 else "empty"]
		pack.size=Vector2(224,18);pack.clip_text=true
		boosts.text=FortCooking.summary(p)
		ribbon_keys.refresh(p)
		outfitter.guide(p,delta)
		if not portrait_ready:
			portrait(p.class_id)
		ability.visible=not world.menu_open and not world.ended and map.mode!=3
		prompt.text=world.context_prompt(p) if house.tool.kind=="" and not house.open else ""
		var direction:Vector3=-p.position
		compass.text=world.expedition.region_name(p.position)
		if direction.length()>10:compass.text+="  ·  Hearth %dm %s"%[int(direction.length()),world.direction_to_home(p)]
		if direction.length()>22:compass.text+="   ~%ds walk"%ceili(direction.length()/GameData.class_data(p.class_id).speed)
		var trail:String=world.encounters.guidance(p.position) if not world.is_night else ""
		if not trail.is_empty():compass.text+="\n"+trail
		compass.position=Vector2(1000,map.footprint_bottom()+7);compass.visible=map.mode<3 and not world.ended and not world.menu_open and not world.local_build_mode
		if p.health<=0:prompt.text="YOU ARE DOWN  ·  An ally can hold E to revive you  ·  Rescue in %ds"%ceili(p.down_time)
		for dwarf in world.players.values():
			if dwarf!=p and dwarf.health<=0 and not world.vaults.inside(dwarf.peer_id):downed.append("Player \"%s\" down %dm"%[dwarf.display_name,int(p.position.distance_to(dwarf.position))])
		_update_work_panels(p)
	down_banner.text="     ".join(downed)
	down_banner.visible=not downed.is_empty() and not world.menu_open and not world.ended
	objective.text=world.objective_text()
	if objective.text.begins_with("VARGAN"):objective.queue_redraw()
	objective.visible=not world.menu_open and not world.ended and (map.mode!=3 or world.local_build_mode)
	objective.size=Vector2(500 if world.local_build_mode else 518,37)
	notice.position.x=373 if world.local_build_mode else 340
	notice.size.x=510 if world.local_build_mode else 600
	notice.position.y=objective.position.y+objective.size.y+7
	down_banner.position.y=notice.position.y
	notice.visible=not world.menu_open and not down_banner.visible and not world.ended and (map.mode!=3 or world.local_build_mode)
	notice.text=world.toast_text if world.toast_time>0 and not world.ended else ""
	build.position=Vector2(157,583);build.size=Vector2(966,57)
	build.visible=world.local_build_mode and not world.menu_open and not world.ended
	build_detail.visible=build.visible and world.build_tab<2
	if build_detail.visible:build_detail.text=GameData.BUILD_DESCS[world.selected_build]
	build.text=""
	guide_marker.hide()
	if p and world.local_build_mode and world.construction.suggested.is_finite() and not world.menu_open and p.health>0:
		var marker_world:Vector3=world.construction.suggested+Vector3.UP*3.85
		if not p.camera.is_position_behind(marker_world):
			var screen:Vector2=p.camera.unproject_position(marker_world)
			guide_marker.position=screen.clamp(Vector2(95,119),Vector2(842,595))-Vector2(85,46)
			guide_marker.text=("PLACE TOWER" if world.preview_valid else "TOWER SITE")+"\n▼"
			guide_marker.show()
	if world.local_build_mode:
		if world.build_tab>=2:build.text=world.pieces.status()
		else:
			var reason:String=world.build_block_reason(GameData.BUILD_ORDER[world.selected_build],world.build_position,world.build_rotation)
			if world.construction.suggested.is_finite() and p.position.distance_to(world.build_position)>6:reason="Walk closer to the marked flank"
			if reason.is_empty() and not world.can_afford(p,GameData.BUILD_ORDER[world.selected_build]):reason="Missing supplies"
			var status:String="Click to place "+GameData.BUILD_ORDER[world.selected_build].capitalize() if reason.is_empty() else reason
			build.text=status+"\nZ   Building plans    /    Tab   Category    /    1–0   Select    /    Q   Rotate    /    X   Salvage    /    B   Close"

func _update_work_panels(p: FortPlayer) -> void:
	var working:bool=world.local_build_mode and not world.menu_open and p.health>0
	hints.hide()
	for i in build_cards.size():
		var card:=build_cards[i]
		card.visible=working and i/10==world.build_tab
		if not card.visible:continue
		var selected:bool=i==world.selected_build
		if card.get_meta("selected",false)!=selected:
			var surface:=FortInterface.frame(selected)
			if selected:
				surface.bg_color=Color("#1f4746");surface.border_color=FortInterface.GOLD
			card.add_theme_stylebox_override("panel",surface)
			card.set_meta("selected",selected)
		var recipe:Dictionary=GameData.RECIPES[GameData.BUILD_ORDER[i]]
		var costs:PackedStringArray=[]
		var missing:PackedStringArray=[]
		for resource in GameData.RESOURCES:
			var cost:=ceili(int(recipe.get(resource,0))*(0.75 if p.role_id==2 else 1.0))
			if cost>0:costs.append("%d%s"%[cost,FortGlyphs.g(resource)])
			if int(world.shared.get(resource,0))<cost:missing.append("%d%s"%[cost-int(world.shared.get(resource,0)),FortGlyphs.g(resource)])
		card_costs[i].text="  ".join(costs)
		card_status[i].text=("ENGINEER PRICE" if p.role_id==2 else "READY TO BUILD") if missing.is_empty() else "Short by "+" ".join(missing)
		if world.hearth_level<int(recipe.get("tier",1)):card_status[i].text="NEEDS HEARTH TIER %d"%recipe.tier
		card_status[i].add_theme_color_override("font_color",FortInterface.MUTED if world.hearth_level<int(recipe.get("tier",1)) else (FortInterface.JADE if missing.is_empty() else FortInterface.WARNING))
	var nearby:bool=p.position.distance_to(FortHearthGrowth.STOCKPILE)<3.2 and world.construction.nearest(p)<0 and not world.ended
	stock_panel.visible=nearby and not world.is_night and not working and not world.menu_open and p.health>0
	prompt.visible=not working and not stock_panel.visible and not world.menu_open and not world.ended and not prompt.text.is_empty() and map.mode!=3
	prompt.position.y=612
	if stock_panel.visible:
		stock_action.text="[ E ]  HOLD TO DEPOSIT ALL" if p.total_carried()>0 else "YOUR PACK IS EMPTY"
		var tower_cost:Dictionary=GameData.RECIPES.Watchtower
		var factor:=.75 if p.role_id==2 else 1.0
		var affordable:=mini(int(world.shared.wood/ceili(tower_cost.wood*factor)),int(world.shared.stone/ceili(tower_cost.stone*factor)))
		var cargo:=GameData.supplies_text(p.carrying,true)
		if cargo.length()>52:cargo="%d items   ·   Hold E to bank everything"%p.total_carried()
		stock_contents.text="YOUR PACK     "+cargo+"\nSHARED           "+FortGlyphs.cost(world.shared,false,GameData.BASIC)+"\n%d towers affordable   ·   1 wood per repair"%affordable
		stock_contents.size=Vector2(460,85);stock_contents.max_lines_visible=4;stock_contents.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS;stock_contents.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		var target:=8 if world.lifetime_crystal<8 else 20
		stock_progress.text="%s   /   %d of %d crystals banked"%["HORSES" if target==8 else "JETPACKS",mini(world.lifetime_crystal,target),target]
		if world.lifetime_crystal>=20:stock_progress.text="CREW TRAVEL UNLOCKED   /   Press T to change gear"
		stock_meter.value=minf(100,float(world.lifetime_crystal)/target*100)

## One offscreen render of the selected in-game variant. The portrait never advances during play.
func portrait(index:int)->void:
	portrait_ready=true
	var tile:=Control.new()
	tile.name="Portrait"
	tile.position=Vector2(-5,-3)
	tile.size=Vector2(70,70)
	tile.mouse_filter=Control.MOUSE_FILTER_IGNORE
	lower.get_node("Content").add_child(tile)
	if DisplayServer.get_name()=="headless":return
	var view:=SubViewport.new()
	view.size=Vector2i(128,128)
	view.own_world_3d=true
	tile.add_child(view)
	tile.draw.connect(_draw_portrait.bind(tile,view))
	var cam:=Camera3D.new()
	view.add_child(cam)
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.size=.906
	cam.position=Vector3(.66,1.29,3.)
	cam.look_at(Vector3(0,1.06,0))
	cam.current=true
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("#24405a")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("#cedaed")
	env.ambient_light_energy=.54
	cam.environment=env
	var sun:=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-29,30,0)
	sun.light_color=Color("#ffe6bc")
	sun.light_energy=.99
	view.add_child(sun)
	view.add_child(FortArt.dwarf(index))
	view.render_target_update_mode=SubViewport.UPDATE_ONCE

func _draw_phase()->void:
	var c:=Vector2(-18,11)
	if world.is_night:
		phase.draw_circle(c,9,Color("#b8e6fa"),true,-1,true)
		phase.draw_circle(c+Vector2(4,-3),8,Color("#132334"),true,-1,true)
		FortInterface.diamond(phase,c+Vector2(6,-5),3.,FortInterface.JADE)
	else:
		phase.draw_circle(c,6,FortInterface.GOLD,true,-1,true)
		for i in 8:
			var ray:=Vector2.from_angle(i*PI*.25)
			phase.draw_line(c+ray*8,c+ray*(12 if i%2==0 else 10),FortInterface.GOLD,1.6,true)

func _draw_portrait(tile:Control,view:SubViewport)->void:
	var center:=tile.size*.5
	tile.draw_circle(center,35,Color("#071521"),true,-1,true)
	tile.draw_arc(center,33,0,TAU,72,Color("#ad8147"),2.,true)
	tile.draw_arc(center,33,-PI,-.35,36,FortInterface.GOLD,2.,true)
	var outline:=PackedVector2Array()
	var coords:=PackedVector2Array()
	for n in 64:
		var d:=Vector2.from_angle(TAU*n/64.)
		outline.append(center+d*29.5)
		coords.append(Vector2.ONE*.5+d*.5)
	tile.draw_colored_polygon(outline,Color.WHITE,coords,view.get_texture())
	tile.draw_arc(center,29.5,0,TAU,72,Color("#bf8e56"),1.,true)
	for side in [-1.,1.]:
		FortInterface.diamond(tile,center+Vector2(0,32*side),5.,FortInterface.JADE)
