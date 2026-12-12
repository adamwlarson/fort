extends SceneTree

var failures:=0
const FRAME:=Rect2(-1,-1,1282,722)

func _initialize()->void:run.call_deferred()

func check(ok:bool,description:String)->void:
	if not ok:failures+=1
	print("PASS " if ok else "FAIL ",description)

func layout()->void:
	# Allow containers to recompute minimums after children wrap.
	for i in 8:await process_frame

func fits(control:Control)->bool:
	return control.is_visible_in_tree() and FRAME.encloses(control.get_global_rect())

func run()->void:
	var main:Node=load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main.network_options.button_pressed=true
	main.name_edit.text="Gundel Stonemantle"
	main.class_picker.select(7)
	main._on_class_selected(7)
	await layout()
	check(fits(main.status_label) and fits(main.internet_toggle) and fits(main.class_description),"expanded network settings and class fit")
	main.save_menu.open_panel(false);await layout()
	check(fits(main.save_menu.panel) and main.save_menu.slots.get_child_count()==5,"load view shows all checkpoints")
	main.save_menu.close_panel()
	main._solo()
	var w:FortWorld=main.world
	w.autosave_enabled=false
	var p:=w.local_player()
	var hud:=w.hud
	p.set_physics_process(false)
	p.position=Vector3(2,.6,2)
	for resource in GameData.RESOURCES:w.shared[resource]=10000
	await layout()
	check(hud.top.get_global_rect().encloses(hud.stock_icons.get_global_rect()),"expanded shared inventory stays in its frame")
	check(hud.siege_indicators.panel_rect().position.y>=hud.top.get_global_rect().end.y,"siege alerts clear every stock row")
	hud.map.set_mode(3)
	await layout()
	var map_rect:=Rect2(hud.map.position+hud.map.PANEL.position,hud.map.PANEL.size)
	check(not map_rect.intersects(hud.top.get_global_rect()) and not map_rect.intersects(hud.siege_indicators.panel_rect()),"world map clears full inventory and siege alerts")
	hud.map.set_mode(0)
	w.toggle_build_mode()
	w.construction.toggle_guide(p)
	await layout()
	check(fits(hud.build_detail) and not hud.prompt.visible and not hud.map.visible,"guided placement suppresses unrelated prompts")
	for tab in w.build_tabs().size():
		w.select_tab(tab)
		await layout()
		for card in hud.build_cards:
			if card.visible and not fits(card):check(false,"defense card outside the build page")
	w.toggle_build_mode()
	w.toggle_pause();await layout()
	check(fits(hud.menu),"settings and camp controls share one page")
	hud.controls.open_panel();await layout()
	check(fits(hud.controls),"keyboard guide fits")
	hud.controls.close_panel();w.toggle_pause()
	p.position=w.castle.rooms["0:0:0"].sign
	var castle:=w.castle.menu
	castle.open_nearest();await layout()
	check(fits(castle.panel) and fits(castle.planner),"castle panel and plan fit")
	for item in castle.planner.find_children("*","Button",true,false):
		if item.text=="Expand map":
			item.pressed.emit();await layout()
			check(castle.planner.expanded and fits(castle.planner),"expanded floor map fits")
			item.pressed.emit();await layout()
			check(not castle.planner.expanded and fits(castle.planner),"folded map fits")
	castle.close_panel()
	w._spawn_defense("CookingPot",Vector3(4.5,.6,6),0,false)
	p.position=Vector3(4.45,.6,4.8)
	for food in GameData.FOOD+GameData.MEALS:w.shared[food]=0
	hud.cook.open_panel();await layout()
	check(fits(hud.cook),"undiscovered cooking menu fits on first open")
	for food in GameData.FOOD+GameData.MEALS:w.shared[food]=12
	await layout()
	check(fits(hud.cook),"all recipes fit")
	hud.cook.close_panel()
	p.position=Vector3(1.7,.6,2)
	w.hearth_level=8
	hud.hearth_menu.open_panel();await layout()
	check(fits(hud.hearth_menu),"all five hearth boons fit")
	hud.hearth_menu.close_panel()
	main.queue_free();await layout()
	print("INTERFACE35_RESULT ","PASS" if failures==0 else "FAIL")
	quit(failures)
