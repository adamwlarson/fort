extends Control
## An illustrated ledger. Tracking is a per-player preference. Accepting a job
## and collecting a reward both require the host to see a dwarf at the board.
const U:=preload("res://scripts/fort_interface.gd")
const IDS:=[0,6,7,8]
const PLACES:=["Roadside","Bramblewick","Coppercross","Starfall"]
const BOUNDS:=Rect2(131,53,1018,614)
var world:FortWorld
var open:=false
var selected:=0
var rows:Array[Button]=[]
var primary:Button
var close_button:Button
var panel:PanelContainer
var canvas:Control
var atlas:Dictionary={}
var timer:=0.
var tracked:=-1
var goal:=Vector3.INF
var tag:=Rect2()
var pin:Label
var regular:=U.frame()
var chosen:=U.frame(true)
var note_box:=U.plate(Color("#09232cf5"),Color("#457572"),4)
var left_skin:=U.plate(Color("#0b1e2ef2"),Color("#b58448"))
var card_titles:Array[Label]=[]
var card_hints:Array[Label]=[]
var head:Label
var story:Label
var task:Label
var payment:Label
var subtitle:Label
var reward:Label
var where:Label
var tracker_title:Label
var tracker_step:Label
var tracker_pos:Label
var picture:TextureRect
var page_id:=-1

func text(parent:Control,box:Rect2,sz:int,ink:Color,words:="",align:=HORIZONTAL_ALIGNMENT_LEFT)->Label:
	var l:=Label.new()
	l.position=box.position;l.size=box.size;l.text=words
	l.clip_text=true;l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	l.horizontal_alignment=align;l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	l.add_theme_color_override("font_color",ink);l.add_theme_font_size_override("font_size",sz)
	parent.add_child(l)
	return l

func pressable(at:Rect2,word:String,call:Callable,strong:=false)->Button:
	var b:=Button.new();b.text=word;b.position=at.position;b.size=at.size
	U.action(b,strong);b.pressed.connect(call);canvas.add_child(b)
	b.focus_mode=Control.FOCUS_NONE
	return b

func _ready()->void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme=U.theme()
	panel=PanelContainer.new();panel.position=BOUNDS.position;panel.size=BOUNDS.size
	add_child(panel);U.panel(panel,0)
	canvas=Control.new();panel.add_child(canvas)
	canvas.mouse_filter=Control.MOUSE_FILTER_IGNORE
	canvas.draw.connect(draw_ledger)
	var title:=text(canvas,Rect2(36,21,450,43),30,U.GOLD,"Field journal")
	U.heading(title,31)
	subtitle=text(canvas,Rect2(320,26,474,30),14,U.MUTED)
	close_button=pressable(Rect2(846,23,141,40),"Close   /   N",close_panel)
	for i in 4:
		var b:=pressable(Rect2(31,94+i*104,308,92),"",choose.bind(IDS[i]))
		b.add_theme_stylebox_override("hover",chosen)
		rows.append(b)
		var name_tag:=text(b,Rect2(64,10,228,35),19,U.PAPER)
		name_tag.add_theme_font_override("font",U.face())
		card_titles.append(name_tag)
		card_hints.append(text(b,Rect2(64,45,236,30),13,U.JADE))
		b.draw.connect(draw_badge.bind(i))
	text(canvas,Rect2(41,524,290,48),13,U.MUTED,"E   Accept and turn in jobs at a board.\nM  Cycle maps to see your route.")
	picture=TextureRect.new()
	picture.position=Vector2(374,96);picture.size=Vector2(608,201)
	picture.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;picture.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	picture.mouse_filter=Control.MOUSE_FILTER_IGNORE;canvas.add_child(picture)
	where=text(canvas,Rect2(374,307,608,24),13,U.JADE)
	head=text(canvas,Rect2(372,334,612,40),26,U.GOLD)
	U.heading(head,25)
	story=text(canvas,Rect2(374,376,606,68),15,U.PAPER)
	story.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	story.vertical_alignment=VERTICAL_ALIGNMENT_TOP
	task=text(canvas,Rect2(391,445,574,43),15,U.PAPER)
	payment=text(canvas,Rect2(375,508,400,30),15,U.GOLD)
	reward=text(canvas,Rect2(375,537,395,39),14,U.JADE)
	reward.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	primary=pressable(Rect2(777,520,205,49),"Track",pin_selected,true)
	panel.hide()
	tracker_title=text(self,Rect2(35,0,220,22),15,U.GOLD)
	tracker_title.add_theme_font_override("font",U.face())
	tracker_pos=text(self,Rect2(229,0,112,22),13,U.JADE,"",HORIZONTAL_ALIGNMENT_RIGHT)
	tracker_step=text(self,Rect2(35,0,310,24),13,U.PAPER)
	pin=text(self,Rect2(0,0,156,29),13,U.GOLD,"",HORIZONTAL_ALIGNMENT_CENTER)
	pin.add_theme_stylebox_override("normal",U.banner(Color("#10212bea")))
	pin.hide()
	set_tracker(false)
	hide()

func draw_ledger()->void:
	canvas.draw_line(Vector2(33,76),Vector2(985,76),Color("#926d45"),1.)
	canvas.draw_line(Vector2(354,97),Vector2(354,580),Color("#765538"),1.)
	for pos in [Vector2(354,93),Vector2(354,581),Vector2(840,76)]:U.diamond(canvas,pos,5.,U.GOLD)
	canvas.draw_rect(Rect2(372,94,612,205),Color("#ae8850"))
	canvas.draw_style_box(note_box,Rect2(373,443,610,48))
	canvas.draw_line(Vector2(34,508),Vector2(335,508),Color("#7c653e"),1.)

func draw_badge(i:int)->void:
	var b:Button=rows[i]
	var center:=Vector2(32,44)
	var tint:Color=U.GOLD if selected==IDS[i] else U.JADE
	b.draw_circle(center,19.,Color("#0b1d2c"))
	b.draw_arc(center,18.,0.,TAU,26,tint,1.4,true)
	if i==0:
		U.diamond(b,center,8.,tint)
		for n in 4:
			var v:=Vector2.UP.rotated(n*PI*.5)
			b.draw_line(center+v*6.,center+v*13.,tint,1.6,true)
	else:
		var rank:=world.roads.level(IDS[i])
		var mark:String=str(rank) if rank>0 else ["I","II","III"][i-1]
		b.draw_string(ThemeDB.fallback_font,center+Vector2(-18,5),mark,HORIZONTAL_ALIGNMENT_CENTER,36,12 if mark.length()>2 else 15,tint)

func toggle()->void:
	if open:close_panel();return
	if world.menu_open or world.ended or world.local_build_mode or not world.local_player():return
	world.menu_open=true;open=true;show()
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	choose(world.roads.focus(world.local_player().position))
	panel.show();set_tracker(false)
	panel.scale=Vector2.ONE*.968;panel.pivot_offset=BOUNDS.size*.5
	panel.create_tween().tween_property(panel,"scale",Vector2.ONE,.21).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	queue_redraw()

func close_panel()->void:
	if not open:return
	panel.hide();open=false;world.menu_open=false
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	timer=0.;queue_redraw()

func choose(id:int)->void:
	selected=id
	refresh()
	for i in rows.size():rows[i].queue_redraw()

func pin_selected()->void:
	world.roads.selected=-1 if world.roads.selected==selected else selected
	close_panel()

func cover(i:int)->void:
	if page_id==i:return
	page_id=i
	if not atlas.has(i):
		var path:="res://assets/journal/view%d.jpg"%i
		if ResourceLoader.exists(path):atlas[i]=load(path)
	picture.texture=atlas.get(i)
	picture.create_tween().tween_property(picture,"modulate:a",1.,.26).from(.25)

func refresh()->void:
	var roads:=world.roads
	var ev:=roads.trails
	var pos:=world.local_player().position
	subtitle.text="%d / 3 allies      ·      %d trails completed      ·      %s"%[roads.ranks.size(),ev.finished,"Night watch" if world.is_night else "Day %d"%(world.wave+1)]
	for i in rows.size():
		var id:int=IDS[i]
		var here:bool=id==selected
		rows[i].add_theme_stylebox_override("normal",chosen if here else regular)
		card_titles[i].text=PLACES[i]
		card_titles[i].add_theme_color_override("font_color",U.GOLD if here else U.PAPER)
		var hint:String
		if id==0:hint=ev.TITLES[ev.current.kind] if ev.live() else ("Returns at dawn" if world.is_night else "Watch for a beacon")
		elif not world.progression.sites.has(id):hint="Opens at Hearth %d"%(id-5)
		elif roads.level(id)==0:hint="Rescue the settlement"
		elif roads.complete(id):hint="Ready to turn in"
		elif roads.jobs.has(id):hint="On the job   ·   %d / %d"%[roads.jobs[id].value,roads.jobs[id].goal]
		else:hint="New request   ·   Rank %d"%roads.level(id)
		card_hints[i].text=("Pinned   /   " if roads.selected==id else "")+hint
		rows[i].queue_redraw()
	primary.disabled=false
	primary.text="Unpin" if roads.selected==selected else "Track on map"
	if selected==0:
		var active:=ev.live()
		cover(ev.current.kind if active else ev.next_kind())
		if not active:
			primary.disabled=true;primary.text="No active trail"
			where.text="THE OLD ROADS    /    DAYLIGHT ONLY"
			head.text="A lull on the road"
			story.text="Keep exploring. A beacon will appear when a traveller needs you. Your village jobs stay open overnight."
			task.text="Return at dawn" if world.is_night or world.phase_time<36. else "Watch the map for the next beacon"
			payment.text="Crew rewards   ·   XP, gold and crystal";reward.text="From Hearth 4, earn rare materials too."
			return
		var dist:=roads.bearing(pos,ev.target(pos))
		where.text="ROADSIDE EVENT    /    %s     ·     %ds until dusk"%[dist,ceili(world.phase_time)]
		head.text=ev.TITLES[ev.current.kind];story.text=ev.HELP[ev.current.kind]
		task.text=ev.tune() if ev.current.kind==ev.CHIMES else ev.line()
		payment.text="+%d XP     +%d gold     +2 crystal"%[25+world.hearth_level*5,10+world.hearth_level*2]
		reward.text="Shared crew reward"+("   ·   +2 regional materials" if world.hearth_level>=4 else "")
		return
	var id:=selected
	var rank:=roads.level(id)
	var ready:=world.progression.sites.has(id)
	var guide:String=roads.SPEAKERS[id-6]
	cover(id-2)
	if not ready:
		primary.disabled=true;primary.text="Hearth %d"%(id-5)
	if rank==0:
		where.text="SETTLEMENT    /    "+(roads.bearing(pos,roads.village_pos(id)) if ready else "UNEXPLORED")
		head.text="Rescue "+roads.NAMES[id-6]
		story.text=["The windmill has fallen silent. Drive out the guards and free the village to start rebuilding with Mira.","Coppercross used to keep time for every caravan on the eastern trail. Find Borin in the old clock square.","Far beyond the hills, a gilded observatory still watches the sky. Help Lyra bring her people home."][id-6]
		task.text="Defeat the guards and open the coffer with 2 shared crystal." if ready else "Upgrade the hearth to tier %d to open this road."%(id-5)
		payment.text="New ally   ·   "+guide;reward.text="Opens a noticeboard and local building plans."
		return
	var j:=roads.job(id)
	var status:="RETURN TO THE BOARD" if roads.complete(id) else ("IN PROGRESS" if roads.jobs.has(id) else "NEW REQUEST")
	where.text="%s    /    %s    ·    Rank %d"%[status,guide,rank]
	head.text=roads.TITLES[j.task];story.text=roads.FLAVOR[j.task]
	task.text=roads.DEEDS[j.task]+"    %d / %d"%[j.value,j.goal]
	if not roads.jobs.has(id):task.text+="   ·   E at the board to accept"
	if roads.complete(id):task.text="Return to "+guide+"     ·     E at the board to turn in"
	payment.text="+%d XP     +%d gold     ·     Shared supplies"%[roads.xp(id),roads.fee(id)]
	reward.text=roads.prize(id)+"   /   Rank %d"%(rank+1)

func set_tracker(on:bool)->void:
	tracker_title.visible=on;tracker_pos.visible=on;tracker_step.visible=on
	if not on:pin.hide()

func _draw()->void:
	if open or not tracker_title.visible:return
	draw_style_box(left_skin,tag)
	U.diamond(self,tag.position+Vector2(13,18),4.,U.GOLD)

func _process(dt:float)->void:
	var p:=world.local_player()
	if not p or world.ended:
		hide();return
	if open:
		timer-=dt
		if timer<=0.:timer=.33;refresh()
		return
	var display:=not world.menu_open and not world.local_build_mode and p.health>0 and not world.is_night and world.hud.map.mode!=3
	visible=display
	if not display:return
	timer-=dt
	if timer<=0.:
		timer=.2
		var roads:=world.roads
		tracked=roads.focus(p.position)
		goal=roads.target(tracked,p.position)
		var title:=""
		var hint:=""
		if tracked==0:
			title=roads.trails.TITLES[roads.trails.current.kind]
			hint=roads.trails.line()
		else:
			title=roads.NAMES[tracked-6]
			if roads.level(tracked)==0:
				hint="Free the village   ·   2 shared crystal"
				if world.progression.guarded(tracked):hint="Defeat the village guards"
			elif roads.complete(tracked):hint="Return to the noticeboard"
			elif roads.jobs.has(tracked):
				var j:Dictionary=roads.jobs[tracked]
				hint="%s   %d / %d"%[roads.DEEDS[j.task],j.value,j.goal]
			else:hint="Visit the board for a new request"
		tracker_title.text=title
		tracker_pos.text=roads.bearing(p.position,goal)
		tracker_step.text=hint+"    ·    N  Journal"
		var top:float=world.hud.top.size.y+18.
		tag=Rect2(12,top,352,59)
		tracker_title.position.y=top+6;tracker_pos.position.y=top+6;tracker_step.position.y=top+27
		set_tracker(true);queue_redraw()
	pin.hide()
	if not goal.is_finite():return
	var distance:=goal.distance_to(p.position)
	if distance<5. or (distance>55. and world.roads.selected==-1):return
	var cam:=world.get_viewport().get_camera_3d()
	if not cam or cam.is_position_behind(goal):return
	var pixel:=cam.unproject_position(goal+Vector3.UP*3.76)
	if pixel.x<90 or pixel.x>1190 or pixel.y<112 or pixel.y>560 or tag.grow(75.).has_point(pixel):return
	if world.hud.map.reserves(Rect2(pixel-Vector2(78,15),pin.size)):return
	pin.position=pixel-Vector2(78,15)
	pin.text="◆   %d m"%roundi(distance)
	pin.show()
