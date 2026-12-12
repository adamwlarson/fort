extends SceneTree
## Exercise the same host path used by the live sheet. No server or save slots needed.
var w:FortWorld
var p:FortPlayer
var sheet:FortSheet
var out:=""
var failures:=0

func _initialize()->void:run.call_deferred()

func check(ok:bool,why:String)->void:
	print(("PASS " if ok else "FAIL ")+why)
	if not ok:failures+=1

func shoot(label:String)->void:
	sheet.refresh()
	if DisplayServer.get_name()=="headless":return
	for frame in 24:await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out+label+".png")
	check(root.get_visible_rect().encloses(sheet.panel.get_global_rect()),"character sheet fits at "+label)
	var fits:=true
	for button in sheet.cache_buttons:
		var amount:Label=button.get_child(1)
		fits=fits and button.get_global_rect().encloses(amount.get_global_rect())
		fits=fits and amount.get_theme_font("font").get_string_size(amount.text,HORIZONTAL_ALIGNMENT_LEFT,-1,amount.get_theme_font_size("font_size")).x<=amount.size.x
	check(fits,"gift values fit their buttons at "+label)

func command(data:String)->void:
	w.request_action("stat_point",{"stat":data})

func click(button:Button)->void:
	# Exercise real hit-testing, including the decorative layers and the game's scrim.
	var position:=button.get_global_rect().get_center()
	var hover:=InputEventMouseMotion.new()
	hover.position=position
	root.push_input(hover,true)
	for down in [true,false]:
		var event:=InputEventMouseButton.new()
		event.button_index=MOUSE_BUTTON_LEFT
		event.position=position
		event.pressed=down
		root.push_input(event,true)

func reach(level:int,more:=0)->void:
	var xp:=more-p.xp
	for n in range(p.level,level):xp+=FortStats.need(n)
	FortStats.award(w,1,xp)

func run()->void:
	out=ProjectSettings.globalize_path("res://build/legacy39/")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):out=arg.trim_prefix("--out=").trim_suffix("/")+"/"
	if DisplayServer.get_name()!="headless":DirAccess.make_dir_recursive_absolute(out)
	var main:Node=load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main._solo()
	w=main.world
	p=w.local_player()
	w.autosave_enabled=false
	w.set_process(false)
	p.set_physics_process(false)
	sheet=w.hud.sheet
	p.display_name="Torvi"
	sheet.open_panel()
	await shoot("first")
	var before:=w.shared.duplicate()
	command("rune/stride")
	command("cache/1/0")
	check(p.rune=="" and w.shared==before and sheet.cache_buttons[0].disabled,"a new dwarf cannot pick locked gifts or runes")
	reach(3)
	command("rune/stride")
	command("rune/stride")
	check(p.rune=="stride" and is_equal_approx(FortStats.speed_multiplier(p),1.1),"stride is unlocked at three and repeat selection is idempotent")
	reach(8,49)
	command("rune/stride,roots")
	command("rune/ember")
	check(p.rune=="stride","locked runes and extra slots are rejected")
	sheet.refresh()
	await process_frame
	click(sheet.rune_buttons.roots.button)
	check(p.rune=="roots" and is_equal_approx(FortStats.gather_multiplier(p),.85),"equipping a second rune below 60 replaces the first")
	click(sheet.cache_buttons[0])
	command("cache/1/0")
	command("cache/2/0")
	check(w.shared.wood==before.wood+18 and w.shared.stone==before.stone+12 and p.legacy_claims==1,"only one payment per earned cache")
	for stat in FortStats.STATS:command(stat)
	reach(16,278)
	await shoot("middle")
	command("cache/2/17")
	command("cache/3/0")
	check(p.legacy_claims==1,"unknown choices and out-of-order claims are rejected")
	reach(59,FortStats.need(59)-1)
	command("rune/ember,echo")
	check(p.rune=="roots" and FortStats.saga(p.level)==0,"one slot right up to the milestone")
	FortStats.award(w,1,1)
	check(p.level==60 and p.stat_points==52 and FortStats.saga(p.level)==1,"level 60 starts the first saga")
	command("rune/ember,echo")
	command("rune/ember,ember")
	command("rune/stride,echo,spring")
	command("rune/unknown")
	check(p.rune=="ember,echo" and is_equal_approx(FortStats.damage_multiplier(p),1.166) and is_equal_approx(FortStats.cooldown_multiplier(p),.8832),"two distinct, validated runes affect the real combat multipliers")
	command("rune/spring,lore")
	p.health=50.
	var enemy:={"kind":"Chieftain","camp":1,"node":p}
	FortStats.award_kill(w,enemy)
	FortStats.award_kill(w,enemy)
	check(p.health==54. and p.xp==92,"lore rewards each nearby defeat and spring heals only once in a burst")
	w.clock+=2.2
	FortStats.award_kill(w,enemy)
	check(p.health==58.,"spring renews after two seconds")
	for i in range(2,12):command("cache/%d/2"%i)
	var bank:=int(w.shared.get("gold",0))
	# Stage late-game equipment and a four-tier settlement for the gallery.
	w.set_hearth_level(4)
	w.progression.unlocked=PackedStringArray(["Embermaul","Ironheart","Stormstring"])
	w.progression.grant_loot(p)
	p.apply_progression(2,p.relics,true,p.progression_revision+1)
	p.apply_weapon_levels({"Crossbow":4},p.weapon_revision+1)
	reach(64,608)
	for stat in ["health","damage","speed","storage","mining_speed","mining_eff","cooldown"]:
		for i in 6:command(stat)
	command("rune/echo,spring")
	sheet.close_panel()
	sheet.open_panel()
	await shoot("saga")
	check(sheet.cache_buttons[1].tooltip_text.contains("8 Crystal"),"the first saga's delver gift doubles supplies")
	var crystal:=int(w.shared.crystal)
	var lifetime:=w.lifetime_crystal
	command("cache/12/1")
	check(w.shared.crystal==crystal+8 and w.lifetime_crystal==lifetime+8,"cache crystals count towards workshop unlocks")
	check(w.shared[w.expedition.rare(1)]==4,"the double delver cache follows the seeded first unlocked biome")
	sheet.refresh()
	check(sheet.footer.text.contains("delivered"),"confirmed claim leaves a receipt inside the sheet")
	reach(71)
	check(p.stat_points==21 and int(w.shared.gold)==bank,"exactly 70 spendable points are granted")
	for stat in FortStats.STATS:
		for i in 3:command(stat)
	check(p.stat_points==0 and FortStats.rank(p,"storage")==10,"the final point can be spent")
	reach(78,431)
	await shoot("master")
	var stale:=FortStats.state(p)
	FortStats.award(w,1,FortStats.MAX_XP_COST*10000)
	check(p.level==10078 and p.xp==431 and p.stat_points==0 and w.shared.gold==bank+10007*8,"a large XP grant preserves overflow and converts surplus points to gold")
	command("rune/stride,roots")
	FortStats.apply(p,stale)
	check(p.level==10078 and p.rune=="stride,roots","an old snapshot cannot erase progress")
	var fresh:=FortStats.state(p)
	p.stats_revision=0
	p.level=1
	p.rune=""
	p.legacy_claims=0
	FortStats.apply(p,fresh)
	check(p.level==10078 and p.rune=="stride,roots" and p.legacy_claims==12,"a fresh snapshot carries levels, slots and rewards")
	var save:=FortSave.capture(w)
	check(FortSave.validate(save)=="","master-level state validates in a save")
	w.saved_characters=save.characters
	p.stats_revision=0
	p.level=1
	p.rune=""
	p.legacy_claims=0
	FortSave.restore_player(w,p)
	check(p.level==10078 and p.rune=="stride,roots" and p.legacy_claims==12,"the character keeps choices when restored")
	var old:Dictionary=w.saved_characters[p.class_id]
	old.erase("rune")
	old.erase("legacy_claims")
	old.level=60
	old.stat_points=59
	old.stats={}
	p.stats_revision=0
	FortSave.restore_player(w,p)
	check(p.level==60 and p.rune=="" and p.legacy_claims==0 and p.stat_points==59,"older saves keep stat points and can claim earlier rewards")
	sheet.close_panel()
	main.queue_free()
	var until:=Time.get_ticks_msec()+460
	while Time.get_ticks_msec()<until:await process_frame
	print("LEGACY39_RESULT ","PASS" if failures==0 else "FAIL"," failures=",failures)
	quit(1 if failures else 0)
