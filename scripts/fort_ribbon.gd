extends Control
## A persistent action strip with legible keys, dynamic cooldown and upgrade reminder.
var readouts:Array[Label]=[]
var center_key:Label
var meter:ColorRect
var cooldown:=0.0
var was_ready:Variant=null
var had_points:Variant=null
var refilled:Tween

func _ready()->void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	var keys:=["F","C","TAB"]
	var left:=[18,250,459,600]
	for i in keys.size():
		var key:=Label.new()
		var span:=44 if i==2 else 28
		key.position=Vector2(left[i]+12,9)
		key.size=Vector2(span,24)
		key.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		key.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		key.text=keys[i]
		key.add_theme_stylebox_override("normal",FortInterface.plate(Color("#283749"),Color("#967a52"),3))
		key.add_theme_font_size_override("font_size",12)
		key.add_theme_color_override("font_color",FortInterface.GOLD)
		if i==1:center_key=key
		add_child(key)
		var info:=Label.new()
		info.position=Vector2(key.position.x+span+9,0)
		info.size=Vector2(left[i+1]-info.position.x-5,42)
		info.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		info.add_theme_font_size_override("font_size",14)
		info.add_theme_color_override("font_color",FortInterface.PAPER)
		info.clip_text=true
		add_child(info)
		readouts.append(info)
		if i>0:
			var line:=ColorRect.new()
			line.position=Vector2(left[i],10)
			line.size=Vector2(1,22)
			line.color=Color("#675842")
			add_child(line)
	meter=ColorRect.new()
	meter.position=Vector2(31,37)
	meter.size=Vector2(207,2)
	add_child(meter)

func refresh(p:FortPlayer)->void:
	var wait:=p.ability_cooldown
	var ready_now:=wait<=0.
	cooldown=0. if ready_now else maxf(cooldown,wait)
	meter.color=FortInterface.JADE if ready_now else FortInterface.GOLD
	meter.size.x=207. if ready_now else 207.*(1.-wait/cooldown)
	readouts[0].text="%s   %s"%[GameData.class_data(p.class_id).ability,"READY" if ready_now else "%.1fs"%wait]
	if was_ready!=ready_now:
		if was_ready!=null and ready_now:
			if refilled and refilled.is_valid():refilled.kill()
			refilled=create_tween()
			refilled.tween_property(readouts[0],"self_modulate",Color.WHITE,.66).from(Color(1.85,1.32,1.13)).set_ease(Tween.EASE_OUT)
		was_ready=ready_now
		readouts[0].add_theme_color_override("font_color",meter.color)
	readouts[1].text=GameData.weapon_title(p)
	if p.travel_mode==2:readouts[1].text="Fuel  %.1fs"%p.fuel
	if p.travel_mode>=FortMounts.HART:readouts[1].text=p.mount.readout(p.travel_mode)
	center_key.text="P" if p.travel_mode>=FortMounts.HART else "C"
	readouts[2].text="LV %d%s"%[p.level,"   +%d"%p.stat_points if p.stat_points>0 else ""]
	if had_points!=(p.stat_points>0):
		had_points=p.stat_points>0
		readouts[2].add_theme_color_override("font_color",FortInterface.GOLD if p.stat_points>0 else FortInterface.PAPER)
