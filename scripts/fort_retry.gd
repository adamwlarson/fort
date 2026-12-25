class_name FortRetry
extends RefCounted
## "Try the night again". The host keeps one snapshot of the expedition in memory, in the format of a
## save: taken at dawn, and replaced at dusk just before the raid. After a defeat it goes back to the
## last one, so everything built that day is still there, and gives the crew some daylight to use it.
## Each try in a row makes the raid a little smaller. A night won that way does not count for the
## "Nights survived" board. Both numbers travel with saves, so loading cannot wash them away.
const STEP:=.08
const MOST:=.30
const DAYLIGHT:=90.
## Fighters keep hammering keys as the hearth falls. Do not let one of those press choose for them.
const SETTLE:=.9
var w:FortWorld
var tries:=0
var helped:=0
var kept:=PackedByteArray()
var screen:CanvasLayer
var buttons:Array[Button]=[]

func _init(world:FortWorld)->void:w=world
static func easing(n:int)->float:return minf(MOST,STEP*maxi(0,n))
func mercy()->float:return 1.-easing(tries)
func counted()->int:return maxi(0,w.wave-helped)
func ready()->bool:return not kept.is_empty()

func state()->Dictionary:return {"tries":tries,"helped":helped}
func receive(data:Dictionary)->void:
	tries=int(data.get("tries",0));helped=int(data.get("helped",0))
static func valid(data:Variant)->bool:
	if not data is Dictionary:return false
	for key in ["tries","helped"]:
		if not data.get(key,0) is int or data.get(key,0)<0:return false
	return true

# ------------------------------------------------------------------ the snapshot (host)
func keep()->void:
	if not w.multiplayer.is_server():return
	var data:=FortSave.capture(w)
	if w.is_night:before_night(data)
	var error:=FortSave.validate(data)
	# Bytes, not the dictionary: parts of a capture are still the live tables of the world.
	if error=="":kept=var_to_bytes(data)
	else:print("FORT_RETRY snapshot refused: ",error)

## A save made in the middle of a night has no dusk to go back to. Take its raid out instead.
static func before_night(data:Dictionary)->void:
	var s:Dictionary=data.world
	var night:=int(s.wave)
	for id in data.enemies.keys():
		var camp:=int(data.enemies[id].camp)
		var boss:=int(id)==900000+night or int(id)==910000+night
		if boss and data.enemies[id].kind=="Colossus":s.expedition.boss_night=0
		if boss or (camp<0 and not FortEncounters.is_wild(camp) and data.enemies[id].kind not in ["Colossus","Kilnmaw"]):data.enemies.erase(id)
	s.night=false;s.wave=night-1;s.time=0.;s.raid_spawned=0
	if int(s.solo_rescue_wave)==night:s.solo_rescue_wave=-1
	data.director.active=false

func rewind()->Dictionary:
	if not ready():return {}
	var data:Dictionary=bytes_to_var(kept)
	data.world.retry={"tries":tries+1,"helped":helped}
	data.world.time=maxf(float(data.world.time),maxf(DAYLIGHT,w.day_length()*.5))
	for id in data.characters:
		var p:Dictionary=data.characters[id]
		if float(p.health)>0.:continue
		p.health=65.;p.down_time=0.;p.position=GameData.spawn_position(int(id))
	return data

## Dawn. The night counts for the board only if the crew met the whole raid.
func survived()->void:
	if tries>0:helped+=1
	tries=0

func greet()->void:
	if tries>0 and not w.is_night and not w.ended:
		w.show_toast("Back before night %d. This time the raid will be %d%% smaller."%[w.wave+1,roundi(easing(tries)*100)],9)

# ------------------------------------------------------------------ the defeat screen
func close_menus()->void:
	# A pause, build or save menu left open would lie over the choice.
	for i in 16:
		if not w.menu_open and not w.forge_open:return
		w.toggle_pause()

func show_end(victory:bool,report:Dictionary,host:=w.multiplayer.is_server())->void:
	var main:=w.get_parent()
	screen=CanvasLayer.new();screen.name="EndScreen";screen.layer=35;w.add_child(screen)
	var page:=Control.new();page.theme=FortInterface.theme()
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);screen.add_child(page)
	var shade:=ColorRect.new();shade.color=Color(.01,.025,.04,.68)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);page.add_child(shade)
	var center:=CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);page.add_child(center)
	var panel:=PanelContainer.new();panel.custom_minimum_size=Vector2(700,0);center.add_child(panel)
	FortInterface.panel(panel,30)
	var stack:=VBoxContainer.new();stack.add_theme_constant_override("separation",12);panel.add_child(stack)
	var badge:=Control.new();badge.custom_minimum_size.y=39
	badge.draw.connect(FortInterface.seal.bind(badge,victory));stack.add_child(badge)
	var title:=Label.new()
	title.text="THE HEARTH ENDURES" if victory else ("NIGHT %d   /   THE HEARTH FELL"%w.wave if w.is_night else "DAY %d   /   THE HEARTH FELL"%(w.wave+1))
	title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	FortInterface.heading(title,27);title.modulate=Color.WHITE;stack.add_child(title)
	_line(stack,"The crew brought everyone home." if victory else _story(report),16,FortInterface.PAPER)
	var gap:=Control.new();gap.custom_minimum_size.y=2;stack.add_child(gap)
	var what:="night %d"%w.wave if w.is_night else "day %d"%(w.wave+1)
	var smaller:="The raid will be %d%% smaller."%roundi(easing(tries+1)*100)
	if not victory and host and main.has_method("retry_expedition"):
		if ready() and main.has_method("try_night_again"):
			_choice(stack,"Try %s again"%what,"Back to the day before, with everything you had built and carried. "+smaller if w.is_night else "Back to dawn, with everything you had built and carried. "+smaller,true,main.try_night_again)
		var fresh:=_choice(stack,"Restart day one","Start over on the same map. Your buildings and items will be gone.",not ready(),Callable())
		fresh.pressed.connect(func():
			if ready() and not fresh.has_meta("sure"):
				fresh.set_meta("sure",true);fresh.text="Press again to start over"
				fresh.add_theme_color_override("font_color",FortInterface.WARNING);fresh.add_theme_color_override("font_focus_color",FortInterface.WARNING)
				return
			main.retry_expedition.call_deferred())
		fresh.focus_exited.connect(func():
			if not fresh.has_meta("sure"):return
			fresh.remove_meta("sure");fresh.text="Restart day one"
			fresh.remove_theme_color_override("font_color");fresh.remove_theme_color_override("font_focus_color"))
	elif not victory:
		_line(stack,"The host is choosing. The crew can try %s again with everything it had built,\nor restart day one. You will come along either way."%what,16,FortInterface.JADE)
		_line(stack,"Another try makes the raid %d%% smaller."%roundi(easing(tries+1)*100),14,FortInterface.MUTED)
	var alone:bool=w.players.size()<2
	var saved:bool=host and w.autosave_enabled and w.wave>(1 if w.is_night else 0) and FileAccess.file_exists(FortSave.path("autosave"))
	var after:="The host can carry on without you." if not host else ("" if alone else "This closes the fort for your crew. ")+("Your last dawn is saved. Load it from the title." if saved else "")
	_choice(stack,"Return to title",after,false,func():w.return_to_menu.emit("Ready for another expedition."))
	for button in buttons:button.disabled=true
	w.get_tree().create_timer(SETTLE).timeout.connect(func():
		if not is_instance_valid(screen):return
		for button in buttons:button.disabled=false
		buttons[0].grab_focus())

func _story(report:Dictionary)->String:
	var side:=int(report.get("side",-1))
	var line:String="First breach   ·   "+FortBalance.FRONT_NAMES[side] if side in range(4) else "No ground breach recorded"
	var tip:="Guard the lit approach with two completed towers."
	if report.get("runners",0)>0:tip="Intercept the ember trails before they reach the fire."
	elif report.get("walls",0)>0:tip="Leave a defended gap to draw attackers away from the walls."
	elif report.get("wood",0)==0:tip="Keep wood in reserve. Hold R beside the fire to repair."
	return "%s    /    %d rushers reached the fire\n%d defeated    ·    %d structure damage    ·    %d wood spent on repairs\n%s"%[line,report.get("runners",0),report.get("kills",0),report.get("walls",0),report.get("wood",0),tip]

func _line(stack:Control,text:String,points:int,ink:Color)->Label:
	var label:=Label.new();label.text=text
	label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size",points)
	label.add_theme_constant_override("line_spacing",6)
	label.add_theme_color_override("font_color",ink)
	stack.add_child(label)
	return label

func _choice(stack:Control,text:String,hint:String,primary:bool,done:Callable)->Button:
	var group:=VBoxContainer.new();group.add_theme_constant_override("separation",4);stack.add_child(group)
	var button:=Button.new();button.text=text
	button.custom_minimum_size.y=50 if primary else 42
	if primary:
		FortInterface.action(button,true);button.add_theme_font_size_override("font_size",18)
	if done.is_valid():button.pressed.connect(done,CONNECT_DEFERRED)
	group.add_child(button);buttons.append(button)
	if hint!="":_line(group,hint.strip_edges(),14,FortInterface.MUTED)
	return button
