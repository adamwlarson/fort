extends CanvasLayer
## L opens a field guide, a live invitation or the active party. No separate
## queue or blind teleport. A player must opt in before the leader sets off.
const B:=preload("res://scripts/fort_vault_book.gd")
const U:=preload("res://scripts/fort_interface.gd")
const Turntable:=preload("res://scripts/fort_turntable.gd")
const Roads:=preload("res://scripts/fort_roads.gd")
var v:FortVaults
var deep:=preload("res://scripts/fort_deep_ui.gd").new()
var heading:Label
var category:Label
var goal:Label
var reward:Label
var swap:Button
var panel:=PanelContainer.new()
var book:=Control.new()
var overlay:=Control.new()
var shade:=ColorRect.new()
var stage:=ColorRect.new()
var view:SubViewport
var model:Node3D
var title:Label
var subtitle:Label
var counter:Label
var details:Label
var prize:Label
var bonus:Label
var note:Label
var record:Label
var line:Label
var rank:Label
var names:Label
var action:Button
var leave:Button
var wear:Button
var plus:Button
var minus:Button
var rows:Array[Button]=[]
var selected:=-1
var tracking:=-1
var depth:=1
var now:=0.
var playing:=false
var timer:=0.
var hp:=-1.
var hurt:=0.
var plain:Font=ThemeDB.fallback_font
var inks:Dictionary={}

func words(text:String,x:int,y:int,width:int,height:int,points:=16,tint:=U.PAPER,serif:=false,center:=false)->Label:
	var item:=Label.new();item.position=Vector2(x,y);item.size=Vector2(width,height)
	item.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	if center:item.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	item.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;item.text=text
	if serif:U.heading(item,points)
	else:item.add_theme_font_size_override("font_size",points)
	item.add_theme_color_override("font_color",tint)
	item.mouse_filter=Control.MOUSE_FILTER_IGNORE
	book.add_child(item)
	return item

func button(text:String,x:int,y:int,width:int,height:int,cb:Callable,primary:=false)->Button:
	var item:=Button.new();item.text=text
	item.position=Vector2(x,y);item.custom_minimum_size=Vector2(width,height)
	item.size=item.custom_minimum_size;item.focus_mode=Control.FOCUS_NONE
	item.add_theme_font_size_override("font_size",16)
	U.action(item,primary);item.pressed.connect(cb);book.add_child(item)
	return item

func _ready()->void:
	layer=9
	add_child(overlay);overlay.mouse_filter=Control.MOUSE_FILTER_IGNORE;overlay.draw.connect(draw_hud)
	shade.color=Color("030d1ba1");add_child(shade);shade.hide()
	panel.theme=U.theme();U.panel(panel,0)
	book.custom_minimum_size=Vector2(1136,608)
	panel.add_child(book);add_child(panel);panel.hide()
	heading=words("The Three Oaths",33,14,423,55,32,U.GOLD,true)
	line=words("",330,24,408,34,14,U.JADE,false,true)
	swap=button("The Underkingdom",749,22,206,42,switch_guide,true)
	button("Close    Esc",972,22,132,42,close)
	for pos in [Vector2(32,76),Vector2(32,498)]:
		var rule:=ColorRect.new();rule.position=pos;rule.size=Vector2(1072,1);rule.color=Color("ad884c83");book.add_child(rule)
	category=words("D U N G E O N   G A T E S",34,89,255,27,14,U.GOLD)
	for i in 3:
		var row:=button("",32,128+91*i,268,80,pick.bind(i))
		rows.append(row)
	record=words("",36,405,266,68,15,U.MUTED)
	stage.position=Vector2(317,97);stage.size=Vector2(466,382);stage.clip_contents=true
	stage.material=ShaderMaterial.new();stage.material.shader=preload("res://assets/shaders/stable.gdshader")
	book.add_child(stage)
	title=words("",319,103,462,45,26,U.PAPER,true,true)
	subtitle=words("",319,438,462,34,16,U.GOLD,false,true)
	goal=words("T H E   O A T H",807,91,285,30,14,U.GOLD)
	details=words("",807,126,293,106,16)
	reward=words("L E G E N D A R Y   R E L I C",807,249,294,28,14,U.GOLD)
	prize=words("",807,277,300,38,22,U.PAPER,true)
	bonus=words("",807,316,299,24,16,U.JADE)
	wear=button("",807,350,293,40,toggle_relic)
	names=words("",807,398,294,82,15,U.MUTED)
	minus=button("−",32,532,50,45,adjust.bind(-1))
	rank=words("",86,529,144,48,18,U.GOLD,true,true)
	plus=button("+",235,532,52,45,adjust.bind(1))
	note=words("",311,511,472,39,15,U.MUTED,false,true)
	counter=words("",311,551,472,28,16,U.PAPER,false,true)
	action=button("",806,525,296,54,activate,true)
	leave=button("Withdraw",806,526,112,52,withdraw)
	resize();get_viewport().size_changed.connect(resize)

func resize()->void:
	var window:=get_viewport().get_visible_rect().size
	overlay.position=(window-Vector2(1280,720))*.5
	overlay.size=Vector2(1280,720)
	shade.size=window;panel.position=(window-book.custom_minimum_size)*.5

func open(index:=-1)->void:
	if v.w.ended or not v.w.local_player():return
	if v.s.phase!="idle":index=current()
	elif index<0:index=maxi(0,tracking if tracking>=0 else v.near(v.w.local_player()))
	v.w.menu_open=true;Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	shade.visible=v.local();panel.show()
	pick(index,true)

func close()->void:
	if not panel.visible:return
	shade.hide();panel.hide()
	if view:view.render_target_update_mode=SubViewport.UPDATE_DISABLED
	v.w.menu_open=false
	if not v.w.ended:Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

func current()->int:return 3 if v.deep.active() else v.s.gate

func switch_guide()->void:
	if v.s.phase!="idle":return
	pick(0 if selected==3 else 3,true)

func pick(i:int,change_page:=false)->void:
	if selected==3 and i!=3 and not change_page:
		if model:model.queue_free()
		deep.pick(self,i);return
	if v.s.phase!="idle" and i!=current():return
	heading.text="The Underkingdom" if i==3 else "The Three Oaths"
	swap.text="The Three Oaths" if i==3 else "The Underkingdom"
	category.text="D E E P   C H A R M S" if i==3 else "D U N G E O N   G A T E S"
	goal.text="T H E   D E S C E N T" if i==3 else "T H E   O A T H"
	reward.text="C H A R M   P O W E R" if i==3 else "L E G E N D A R Y   R E L I C"
	selected=i
	depth=mini(20,(v.deep.bank.level if i==3 else v.ledger.depth[i])+1) if v.s.phase=="idle" else v.s.depth
	if not view:view=Turntable.create(stage)
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	if model:model.queue_free()
	if i==3:deep.pick(self,deep.charm);return
	model=v.theatre.boss(i);view.add_child(model)
	var cam:=view.get_camera_3d();cam.size=[10.5,11.9,13.7][i]
	cam.position=Vector3(0,5.84,21);cam.look_at(Vector3.UP*[3.48,3.61,4.05][i])
	stage.material.set_shader_parameter("glow",Color(B.LIGHT[i]))
	title.text=B.NAMES[i];subtitle.text=B.ROOMS[i].to_upper()
	subtitle.add_theme_color_override("font_color",Color(B.LIGHT[i]))
	details.text=B.LORE[i];prize.text=B.RELICS[i];bonus.text=B.POWER[i]
	refresh()

func adjust(step:int)->void:
	depth=clampi(depth+step,1,mini(20,(v.deep.bank.level if selected==3 else v.ledger.depth[selected])+1))
	refresh()

func toggle_relic()->void:
	if selected==3:v.send("charm",deep.charm)
	else:v.send("wear",selected)
func withdraw()->void:v.send("leave")

func activate()->void:
	if action.disabled or not action.visible:return
	var id:=multiplayer.get_unique_id()
	if v.s.phase=="idle":
		if v.near(v.w.local_player())==selected:v.send("delve" if selected==3 else "call",selected,depth)
		else:
			tracking=-1 if tracking==selected else selected
			close()
	elif v.s.phase=="rally":
		if id==v.s.lead:v.send("start")
		elif id not in v.s.crew:v.send("join")
		else:close()
	else:close()

func changed()->void:
	if playing!=v.local():
		playing=v.local()
		close()
		if playing:
			if v.w.menu_open:v.w.toggle_pause()
			if v.w.local_build_mode:v.w.toggle_build_mode()
			if v.w.hud.house.tool.kind!="":v.w.hud.house.tool.cancel()
			tracking=-1
			hp=-1.
		v.w.hud.visible=not playing;v.w.readability.visible=not playing
	if panel.visible:
		if v.s.phase!="idle" and selected!=current():pick(current(),true)
		else:refresh()

func clock(sec:float)->String:
	var n:=maxi(0,ceili(sec))
	return "%d:%02d"%[n/60,n%60]

func refresh()->void:
	var p:=v.w.local_player()
	if not p or selected<0:return
	swap.visible=v.s.phase=="idle"
	if selected==3:deep.refresh(self,p);return
	var s:=v.s
	var i:=selected
	var id:=p.peer_id
	var free:bool=s.phase=="idle"
	var rally:bool=s.phase=="rally"
	var close_by:=v.near(p)==i
	var owned:bool=(int(v.ledger.relics.get(p.class_id,0))&(1<<i))!=0
	for j in 3:
		var where:="Hearth tier %d"%(j+1)
		if j<v.portals.size():
			where=Roads.bearing(p.position,v.portals[j]) if not playing else "Open"
			where=("Found   /   " if v.found(j) else "Rumor   /   ")+where
		rows[j].text="%s\n%s"%[B.ROOMS[j],where]
		rows[j].disabled=not free and j!=i
		if rows[j].get_meta("chosen",j!=i)!=(j==i):
			U.action(rows[j],j==i);rows[j].set_meta("chosen",j==i)
	record.text="Clears   %d     /     Deepest   %d\nBest time   %s"%[v.ledger.wins[i],v.ledger.depth[i],clock(v.ledger.best[i]) if v.ledger.wins[i] else "—"]
	line.text="TWO TRIALS     /     A BLESSING     /     ONE BOSS" if free else ("RALLY   ·   "+clock(s.until-v.elapsed) if rally else "DUNGEON IN PROGRESS")
	wear.text=("Unequip relic" if v.relic(p)==i else "Equip relic") if owned else "Defeat the boss to unlock"
	wear.disabled=not owned or v.running()
	rank.text="Depth  %d"%depth;minus.disabled=not free or depth<=1
	plus.disabled=not free or depth>=mini(20,v.ledger.depth[i]+1)
	names.text="Daylight only   ·   1–8 dwarves\nSeven minutes inside. The road home and your pack stay safe."
	note.text=FortSmith.C.supplies(B.reward(i,depth))
	counter.text="+%d XP each   ·   Shared supplies"%B.fortune(i,depth)
	action.disabled=false;leave.visible=false
	if free:
		if i>=v.portals.size():action.text="Requires Hearth %d"%(i+1);action.disabled=true
		elif not close_by:action.text="Stop tracking" if tracking==i else "Track this gate"
		elif v.w.is_night:action.text="Return at dawn";action.disabled=true
		elif not v.eligible(p):action.text="Stand ready on foot";action.disabled=true
		else:action.text="Rally the crew"
	else:
		var roster:=PackedStringArray()
		for member in s.crew:
			if v.w.players.has(member):roster.append(str(v.w.players[member].display_name).left(12))
		names.text="%d ready   /   "%s.crew.size()+",  ".join(roster).left(90)
		leave.visible=id in s.crew and s.phase not in ["win","lost"]
		leave.text="Cancel" if rally and id==s.lead else "Leave"
		if rally:
			if id==s.lead:
				action.text="Enter arena" if close_by else "Go to gate"
				action.disabled=not close_by
				counter.text="Enter now or wait for other dwarves to join."
			elif id in s.crew:action.text="Ready";counter.text="The leader opens the gate."
			else:action.text="Join from here";action.disabled=not v.eligible(p)
		else:
			action.text="Resume"
			counter.text="Leaving forfeits your reward." if playing else "The party will return after the run."
	resize_action()

func resize_action()->void:
	action.position.x=928 if leave.visible else 806
	action.custom_minimum_size.x=174 if leave.visible else 296
	action.size.x=action.custom_minimum_size.x

func _process(dt:float)->void:
	now+=dt;timer-=dt;hurt=maxf(0.,hurt-dt)
	if v.w.ended and panel.visible:close()
	if panel.visible:
		model.rotation.y=sin(now*.72)*.47
		v.theatre.pose(model,deep.view_index(deep.charm) if selected==3 else selected,now,0.,0.)
		if timer<=0.:refresh();timer=.17
	if playing and v.w.local_player():
		var value:=v.w.local_player().health
		if value<hp:hurt=.32
		hp=value
	overlay.queue_redraw()

func ribbon(x:float,y:float,width:float,height:float,accent:=U.GOLD)->void:
	if not inks.has(accent):inks[accent]=U.banner(Color("0b192bf4"),accent)
	overlay.draw_style_box(inks[accent],Rect2(x-width*.5,y,width,height))

func say(text:String,x:float,y:float,points:=16,color:=U.PAPER,serif:=false)->void:
	var face:=U.face() as Font if serif else plain
	var pos:=Vector2(roundf(x-face.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,points).x*.5),y)
	overlay.draw_string_outline(face,pos,text,HORIZONTAL_ALIGNMENT_LEFT,-1,points,4,Color("061124dc"))
	overlay.draw_string(face,pos,text,HORIZONTAL_ALIGNMENT_LEFT,-1,points,color)

func bar(x:float,y:float,width:float,height:float,portion:float,c:Color)->void:
	overlay.draw_rect(Rect2(x-2,y-2,width+4,height+4),Color("080e1a"))
	var length:=width*clampf(portion,0.,1.)
	overlay.draw_rect(Rect2(x,y,width,height),Color("53404a"))
	overlay.draw_rect(Rect2(x,y,length,height),c)
	overlay.draw_rect(Rect2(x,y,length,2),c.lightened(.45))

func radar(p:FortPlayer)->void:
	var center:=Vector2(1174,107)
	overlay.draw_circle(center,78.,Color("09172ae0"))
	overlay.draw_arc(center,77.,0,TAU,64,U.GOLD,1.7,true)
	overlay.draw_arc(center,69.,0,TAU,64,Color("526576"),1.,true)
	for id in v.s.crew:
		if not v.w.players.has(id):continue
		var who:FortPlayer=v.w.players[id]
		var pos:=center+B.flat(who.position).rotated(p.look_yaw)*4.
		if who==p:overlay.draw_colored_polygon(PackedVector2Array([pos+Vector2(0,-8),pos+Vector2(6,5),pos+Vector2(0,2),pos+Vector2(-6,5)]),Color.WHITE)
		else:overlay.draw_circle(pos,4.,U.JADE if who.health>0 else Color.TOMATO)
	if v.deep.active():
		for j:int in v.s.broken:
			overlay.draw_circle(center+FortVaults.D.split(j).rotated(p.look_yaw)*4.,10.8,Color("cc4f337e"))
	if v.s.phase=="boss":overlay.draw_circle(center+v.s.center.rotated(p.look_yaw)*4.,8.,Color("ff6463"))
	if v.s.get("finale",false):
		var refuge:Vector2=center+v.s.haven.rotated(p.look_yaw)*4.
		overlay.draw_circle(refuge,B.CIRCLE*4.,Color("29ffc953"))
		overlay.draw_arc(refuge,B.CIRCLE*4.,0,TAU,36,U.JADE,2.,true)
	var index:=0
	for f in v.s.foes:
		var q:Vector2=center+f.pos.rotated(p.look_yaw)*4.
		if f.kind!="rune" or index==0:U.diamond(overlay,q,5.+sin(now*6.),U.GOLD if f.kind=="rune" else U.JADE)
		else:overlay.draw_circle(q,2.,Color("839299"))
		index+=1
	say("DEPTH %d    /    "%v.s.depth+clock(v.s.until-v.elapsed),1174,207,15,U.GOLD)

func draw_hud()->void:
	if v.w.ended or v.w.menu_open or (v.w.kingdom and v.w.kingdom.local()):return
	var p:=v.w.local_player()
	if not p:return
	var s:=v.s
	if not playing:
		if v.w.local_build_mode or v.w.hud.house.tool.kind!="":return
		var message:=""
		if s.phase=="rally":
			message="%s   ·   %s   /   L   %s"%["The Underkingdom" if v.deep.active() else B.ROOMS[s.gate],clock(s.until-v.elapsed),"Ready" if p.peer_id in s.crew else "Join"]
		elif v.running():message="Party inside   ·   Daylight held   /   L"
		elif tracking==3 and not v.deep.at_lift(p):
			message="Old lift    ·    "+Roads.bearing(p.position,v.deep.shaft)+"    /    L"
		elif tracking>=0 and tracking<v.portals.size() and v.near(p)!=tracking:
			message="%s    ·    %s    /    L"%[B.ROOMS[tracking],Roads.bearing(p.position,v.portals[tracking])]
		if message!="":
			ribbon(640,103,474,38,U.JADE);say(message,640,128,16)
		return
	if v.deep.active() and v.theatre.deep.transition>0.:
		overlay.draw_rect(Rect2(0,0,1280,720),Color(.014,.03,.065,.84*smoothstep(0.,.36,v.theatre.deep.transition)))
	if hurt>0. and not v.w.reduced_flash:overlay.draw_rect(Rect2(0,0,1280,720),Color(1,.13,.04,hurt*.45))
	var tint:=Color(FortVaults.D.TINT[s.zone] if v.deep.active() else B.LIGHT[s.gate])
	var me:=p.peer_id
	var idown:=false
	for j in s.crew.size():
		var id:int=s.crew[j]
		if not v.w.players.has(id):continue
		var member:FortPlayer=v.w.players[id]
		var y:int=18+j*51
		ribbon(139,y,249,46,tint if id==me else U.MUTED)
		var name_:String=member.display_name.left(14)
		say("%s   ·   %s"%[name_,"DOWN" if member.health<=0 else "%d / %d"%[ceili(member.health),member.max_health]],139,y+20,14)
		bar(46,y+28,186,7,member.health/member.max_health,U.JADE if id==me else U.GOLD)
		if member.health<=0:idown=true
	if v.deep.active():
		if deep.hud(self,p,tint):return
	else:radar(p)
	if s.phase=="trial" and not v.deep.active():
		ribbon(640,16,628,72,tint)
		say("Trial %s   ·   "%["I","II"][s.index]+B.TRIALS[s.path[s.index]],640,47,24,tint,true)
		say(B.ORDERS[s.path[s.index]]+"   /   %d left"%s.foes.size(),640,73)
	elif s.phase=="boss":
		ribbon(640,12,651,84,tint)
		say(FortVaults.D.RAID[s.zone] if v.deep.active() else B.NAMES[s.gate],640,44,26,tint,true)
		bar(373,55,534,13,s.life/s.max,Color("d64d50") if not s.get("shield",false) else U.JADE)
		for x in [549,731]:overlay.draw_line(Vector2(x,52),Vector2(x,70),U.PAPER,2.)
		var state:="Phase %d   ·   %d / %d"%[s.breaks+1,ceili(s.life),s.max]
		if s.finale:
			var count:=0
			for id in s.crew:
				var ally:FortPlayer=v.w.players.get(id)
				if ally and ally.health>0 and B.flat(ally.position).distance_to(s.haven)<B.CIRCLE:count+=1
			state="Gather in the green circle    ·    %d / %d    ·    Bonus %s"%[count,s.crew.size(),GameData.resource_name(B.RARE[s.gate])]
		elif s.united and s.mercy>v.elapsed:state="UNITED   ·   Rare loot secured   ·   +60%% damage   ·   %.1fs"%(s.mercy-v.elapsed)
		elif s.get("shield",false):state="SHIELDED   ·   Shatter %d wards"%s.foes.size()
		elif s.mercy>v.elapsed and s.breaks>0:state="STAGGERED   ·   +60%% damage   ·   %.1fs"%(s.mercy-v.elapsed)
		if v.deep.active():
			if s.finale:state=state.split("Bonus")[0]+"+35 gold"
			elif s.united and s.mercy>v.elapsed:state="UNITED   ·   +35 gold at victory   ·   +60% damage"
			elif s.breaks==0 and v.elapsed<s.mercy:state="Arriving   ·   Prepare for battle"
		say(state,640,87,14)
	if s.finale and B.flat(p.position).distance_to(s.haven)>B.CIRCLE:
		var dir:Vector2=(s.haven-B.flat(p.position)).normalized().rotated(p.look_yaw)
		var tip:=Vector2(640,376)+dir*100.
		overlay.draw_colored_polygon(PackedVector2Array([tip,tip-dir*21.+dir.orthogonal()*12.,tip-dir*15.,tip-dir*21.-dir.orthogonal()*12.]),U.JADE)
	if s.cast!="":
		ribbon(640,566,386,40,Color("ff8659"))
		say("%s    ·    %.1f s"%[s.cast,maxf(0.,s.hit-v.elapsed)],640,591,18,Color("ffb68a"),true)
		bar(499,596,282,3,(v.elapsed-s.began)/(s.hit-s.began),Color("ff9350"))
	if s.phase in ["trial","boss"]:
		overlay.draw_arc(Vector2(640,360),4.,0,TAU,16,Color("fff6d9"),1.5,true)
		var dash:float=maxf(0.,s.evade.get(me,0.)-v.elapsed)
		ribbon(640,648,770,55,tint)
		say("[C]  "+p.weapon,389,681,17)
		say("[Q]  "+("Dodge" if dash<=0. else "%.1fs"%dash),549,681,18,U.JADE if dash<=0. else U.MUTED,true)
		say("[F]  "+(GameData.class_data(p.class_id).ability if p.ability_cooldown<=0. else "%.1fs"%p.ability_cooldown),729,681)
		say("[L]  Party",894,681,16,U.MUTED)
		if hp<=0:say("Downed   ·   A friend can revive you",640,623,18,U.GOLD)
		elif idown:say("Stand by a fallen dwarf and hold E to revive",640,623,17,U.GOLD)
		elif s.gifts.has(me):say(B.BOONS[s.gifts[me]]+"   /   "+B.GIFTS[s.gifts[me]],640,629,15,tint)
	elif s.phase=="feast":
		ribbon(640,198,690,86,tint)
		say("Choose a blessing",640,237,30,tint,true)
		say("Press  1,  2  or  3    ·    Boss arrives in "+clock(s.next-v.elapsed),640,265)
		for i in 3:
			var x:=377+263*i
			var chosen:bool=s.gifts.get(me,0)==i
			ribbon(x,314,255,131,U.GOLD if chosen else U.MUTED)
			say("[%d]   "%(i+1)+B.BOONS[i],x,359,19,U.GOLD if chosen else U.PAPER,true)
			say(B.GIFTS[i],x,388,16)
			if chosen:say("◆  SELECTED",x,420,14,U.GOLD)
	else:
		var win:bool=s.phase=="win"
		var passed:bool=s.phase=="passage"
		ribbon(640,238,675,214,tint)
		say("Trial complete" if passed else ("Oath fulfilled" if win else "The gate falls silent"),640,289,34,tint,true)
		if win:
			say("%s   ·   %s   ·   +%d XP"%[B.RELICS[s.gate],clock(s.clear_time),B.fortune(s.gate,s.depth)],640,332,21,U.GOLD,true)
			say(FortSmith.C.supplies(B.reward(s.gate,s.depth,s.united)),640,370,15)
			if s.united:say("◆   UNITED   ·   Bonus loot   ◆",640,395,14,U.JADE)
		else:say("Recovering strength for the next trial" if passed else "Keep your gear. Return when you are ready.",640,348,19)
		say(("Next trial   /   " if passed else "Heading home   /   ")+clock(s.next-v.elapsed),640,420,16,U.JADE)
