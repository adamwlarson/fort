extends CanvasLayer
## The charter doubles as a town plan and a field guide. It never pauses
## another player's expedition. The host rechecks every bill and site.
const B:=preload("res://scripts/fort_kingdom_book.gd")
const C:=preload("res://scripts/fort_patterns.gd")
const U:=preload("res://scripts/fort_interface.gd")
const Wear:=preload("res://scripts/fort_wear.gd")
const Turntable:=preload("res://scripts/fort_turntable.gd")
const Roads:=preload("res://scripts/fort_roads.gd")
const TABS:=["Districts","Residents","Great works","Trophies","Lava forge","Caravan"]
const COUNT:=[8,14,4,5,4,1]
const COMPASS:=["South","East","North","West"]
var king
var panel:=PanelContainer.new()
var book:=Control.new()
var shade:=ColorRect.new()
var stage:=Control.new()
var map:=Control.new()
var counter:Label
var marker:=Label.new()
var view:SubViewport
var model:Node3D
var tabs:Array[Button]=[]
var rows:Array[Button]=[]
var more:Button
var prev:Button
var another:Button
var paint:Button
var primary:Button
var caption:Label
var title:Label
var lore:Label
var cost:Label
var perk:Label
var note:Label
var status:Label
var page:=0
var pick:=0
var plot:=-1
var track:=-1
var move_btn:Button
var moving:=false
var choosing:=false
var pending:={}
var face:=0
var style:=0
var slots:Array=[]
var cell:=Vector2i.ZERO
var clock:=0.
var tick:=0.
var yaw:=0.
var drag:=false
var billing:={}
var last_bill:={}
var next_bill:=0.
var cmd:=""
var income:Label
var first_row:=0

func words(x:int,y:int,width:int,height:int,points:=16,tint:=U.PAPER,serif:=false,center:=false)->Label:
	var item:=Label.new();item.position=Vector2(x,y);item.size=Vector2(width,height)
	item.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	if center:item.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	item.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	if serif:U.heading(item,points)
	else:item.add_theme_font_size_override("font_size",points)
	item.add_theme_color_override("font_color",tint)
	item.mouse_filter=Control.MOUSE_FILTER_IGNORE
	book.add_child(item);return item

func button(label:String,x:int,y:int,width:int,height:int,cb:Callable,primary_:=false)->Button:
	var btn:=Button.new();btn.text=label;btn.position=Vector2(x,y);btn.size=Vector2(width,height)
	btn.focus_mode=Control.FOCUS_NONE;btn.add_theme_font_size_override("font_size",16)
	U.action(btn,primary_);btn.pressed.connect(cb);book.add_child(btn);return btn

func _ready()->void:
	layer=10;shade.color=Color("030d1ba1");add_child(shade);shade.hide()
	panel.theme=U.theme();U.panel(panel,0)
	book.custom_minimum_size=Vector2(1136,608);panel.add_child(book);add_child(panel);panel.hide()
	words(32,10,550,58,34,U.GOLD,true).text="The Living Kingdom"
	counter=words(454,10,486,30,16,U.JADE,false,true)
	income=words(447,41,505,23,13,U.MUTED,false,true)
	button("Close   Esc",971,19,134,43,close)
	for i in TABS.size():tabs.append(button(TABS[i],32+180*i,79,172,43,select.bind(i,0)))
	for y in [68,532]:
		var rule:=ColorRect.new();rule.color=Color("ce97537c");rule.position=Vector2(32,y);rule.size=Vector2(1072,1);book.add_child(rule)
	for i in 8:rows.append(button("",32,140+i*48,229,43,choose_row.bind(i)))
	more=button("Next   ›",152,476,109,43,flip.bind(7))
	prev=button("‹   Back",32,476,109,43,flip.bind(-7))
	stage.position=Vector2(276,173);stage.size=Vector2(455,344);book.add_child(stage)
	stage.draw.connect(backdrop);stage.gui_input.connect(turn)
	map.position=Vector2(276,139);map.size=Vector2(455,379);book.add_child(map);map.hide()
	map.draw.connect(draw_map);map.gui_input.connect(click_map)
	caption=words(279,138,449,33,14,U.JADE,false,true)
	title=words(750,137,359,52,27,U.GOLD,true)
	lore=words(750,191,356,87,17)
	perk=words(750,287,356,67,16,U.JADE)
	cost=words(750,358,356,87,16,U.PAPER)
	primary=button("",748,463,356,52,activate,true)
	another=button("",486,546,213,44,secondary)
	move_btn=button("Move",155,546,99,44,choose_plot.bind(true))
	paint=button("",262,546,214,44,change_style)
	status=words(33,545,216,47,15,U.GOLD)
	note=words(743,542,369,50,14,U.MUTED)
	marker.add_theme_color_override("font_color",Color("ffdb93"))
	marker.add_theme_color_override("font_outline_color",Color("091c30"))
	marker.add_theme_constant_override("outline_size",7)
	marker.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;marker.mouse_filter=Control.MOUSE_FILTER_IGNORE
	marker.add_theme_font_size_override("font_size",16);add_child(marker);marker.hide()
	get_viewport().size_changed.connect(resize);resize()

func resize()->void:
	var sz:=get_viewport().get_visible_rect().size
	panel.position=(sz-book.custom_minimum_size)*.5;shade.size=sz
	marker.position=Vector2(sz.x*.5-255,144);marker.size=Vector2(510,32)

func backdrop()->void:
	var c:=stage.size*.5
	for i in 20:
		stage.draw_circle(c,162.-i*7.9,Color(.15,.53,.63,.031))
	for radius in [158.,163.]:stage.draw_arc(c,radius,0.,TAU,96,Color("d0b97f51"),1.3,true)
	for i in 24:
		var d:=Vector2.from_angle(TAU*i/24.+clock*.021)
		U.diamond(stage,c+d*160.,3.6 if i%6==0 else 1.7,U.GOLD)
	for i in 22:
		var a:=Vector2(33.+fmod(i*61.,378.),330.-fmod(i*45.+clock*(4.+i%5),301.))
		stage.draw_circle(a,1.32,Color(.99,.83,.52,.38+.26*sin(i+clock*1.4)))

func turn(event:InputEvent)->void:
	if event is InputEventMouseButton:drag=event.pressed
	if event is InputEventMouseMotion and drag:yaw+=event.relative.x*.014

func open(tab:=0,index:=0)->void:
	if king.w.ended or not king.w.local_player() or king.underway(multiplayer.get_unique_id()):return
	king.w.menu_open=true;Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	panel.show();shade.show();marker.hide()
	select(tab,index)

func visit(k:int)->void:
	match k:
		0:open(3,4 if king.owns(4) else 0)
		1:open(1,1)
		2:open(4)
		3:open(5)
		_:
			if k>=8:open(2,k-8)
			else:open(0,k)

func close()->void:
	if not panel.visible:return
	panel.hide();shade.hide();choosing=false;drag=false;pending={}
	if view:view.render_target_update_mode=SubViewport.UPDATE_DISABLED
	king.w.menu_open=false
	if not king.w.ended:Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

func back()->void:
	if choosing:select(page,pick)
	else:close()
func changed()->void:
	if not panel.visible:return
	if king.underway(multiplayer.get_unique_id()) or king.w.is_night:close();return
	if not pending.is_empty():
		for i in king.s.plots.size():
			var lot:Dictionary=king.s.plots[i]
			if lot.cell==pending.cell and lot.k==pending.k:
				track=i;close();return
	if choosing:
		if king.legal(cell,kind())!="":slots=king.available(kind())
		map.queue_redraw()
	elif page in [0,2] and plot<0 and king.index(kind())>=0:
		select(page,pick);return
	fill()

func kind()->int:return pick+8 if page==2 else pick
func choose_row(i:int)->void:
	if page in [0,2] and i==pick and plot>=0 and not choosing:
		for next in king.s.plots.size():
			var j:int=(plot+1+next)%king.s.plots.size()
			if king.s.plots[j].k==kind():
				plot=j;style=king.s.plots[j].style;face=king.s.plots[j].face
				fill();preview();return
	select(page,first_row+i)
func flip(n:int)->void:select(page,clampi(first_row+n,0,COUNT[page]-1))
func select(tab:int,index:int)->void:
	page=tab;pick=index;first_row=7 if pick>=7 and page==1 else 0
	choosing=false;moving=false;pending={};drag=false;plot=-1;face=0;style=0
	if page in [0,2]:
		for i in king.s.plots.size():
			if king.s.plots[i].k==kind():plot=i
		if plot>=0:style=king.s.plots[plot].style;face=king.s.plots[plot].face
	fill();preview()

func preview()->void:
	if not view:view=Turntable.create(stage)
	if model:view.remove_child(model);model.queue_free()
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	var cam:=view.get_camera_3d()
	var height:=.94
	var extent:=2.65
	var angle:=.13
	yaw=.51
	if page in [0,2]:
		var k:=kind()
		model=king.art.building(k,style,3,true)
		height=[4.9,3.45,3.83,1.83,10.2,2.82,3.42,.18,10.2,4.1,3.83,10.2][k]
		extent=[15.35,14.3,12.,12.3,24.4,12.,20.7,20.9,24.,13.5,12.,24.4][k]
		angle=.39 if k not in [4,8,11] else .24
		yaw=-.55
	elif page==3:
		model=king.art.trophy(pick)
		extent=[9.6,11.6,13.,12.,4.9][pick];height=[3.5,3.91,4.7,4.3,0.][pick]
	elif page==5:
		model=king.art.model("market",1);height=1.82;extent=12.4;angle=.38
	else:
		var p:FortPlayer=king.w.local_player()
		model=FortArt.dwarf((pick+3)%8 if page==1 else p.class_id)
		if page==4:
			var outfit:Dictionary=king.w.smith.book(p).duplicate(true)
			outfit.wear[pick]=36+pick
			if not outfit.owned.has(36+pick):outfit.owned[36+pick]=[1,0,0]
			var rigs:=model.find_children("*","Skeleton3D",true,false)
			if not rigs.is_empty():Wear.attach(rigs[0],outfit)
		var anim:=FortPlayer.find_animation(model)
		if anim and anim.has_animation("Idle"):anim.play("Idle")
	view.add_child(model);model.rotation.y=yaw;cam.size=extent*1.08
	cam.position=Vector3(0,height+angle*41.,41.);cam.look_at(Vector3.UP*height)

func row(i:int)->String:
	match page:
		0,2:
			var k:=i+8 if page==2 else i
			return ("◆   " if king.has(k) else ("◇   " if king.index(k)>=0 else ""))+B.NAME[k]
		1:return ("◆   " if king.s.people.has(i) else "")+B.NAMES[i]
		3:return ("◆   " if king.s.honors&(1<<i) else "")+B.BOSS[i]
		4:return C.item_name(36+i)
	return "Silk caravan"

func action(command:String,label:String,why:="",fee:={})->void:
	cmd=command;billing=fee
	if king.w.is_night:why="Return at dawn"
	if why=="" and not fee.is_empty() and not C.missing(king.w,fee).is_empty():why="Gather supplies"
	primary.text=why if why!="" else label;primary.disabled=not why.is_empty()

func fill()->void:
	if not panel.visible:return
	counter.text="%d / %d beds     ·     %d charters     ·     %d / 5 trophies"%[king.s.people.size(),king.beds(),king.s.plots.size(),bit_count()]
	var goods:Dictionary=king.daily()
	var units:=0
	for amount in goods.values():units+=amount
	income.text="Your kingdom starts with a Great Hall" if goods.is_empty() else "Dawn delivery   ·   %d items   /   Hover for details"%units
	income.mouse_filter=Control.MOUSE_FILTER_PASS
	income.tooltip_text=C.supplies(goods).replace("   ·   ","\n") if units else ""
	for i in tabs.size():U.action(tabs[i],page==i)
	for i in 8:
		rows[i].visible=i+first_row<COUNT[page]
		if rows[i].visible:rows[i].text=row(i+first_row);U.action(rows[i],i+first_row==pick)
	prev.visible=page==1;more.visible=page==1;prev.disabled=first_row==0;more.disabled=first_row>0
	stage.visible=not choosing;map.visible=choosing
	paint.visible=page in [0,2];paint.text="T    "+B.PAINT[style]
	move_btn.visible=page in [0,2] and plot>=0 and not choosing and kind()<10
	move_btn.disabled=kind()==9 and not king.visits.is_empty()
	status.size.x=116 if move_btn.visible else 216
	another.hide();note.text="Drag the model to turn it.   /   Y   Close"
	status.text="Shared kingdom";caption.text=TABS[page].to_upper()
	var p:FortPlayer=king.w.local_player()
	if page in [0,2]:
		var k:=kind()
		title.text=B.NAME[k];lore.text=B.LORE[k];perk.text=B.PERKS[k]
		cost.text="Total    "+C.supplies(B.PRICE[k])
		status.text="Hearth %d    /    Tier %d"%[king.w.hearth_level,B.LEVEL[k]]
		caption.text="F I N I S H     /     "+B.PAINT[style].to_upper()
		another.visible=true
		if choosing:
			caption.text="N O R T H     /     H E A R T H   M A P" if k<10 else "A U R A L I S"
			another.text="R    Faces "+COMPASS[face];status.text="Esc   Back"
			lore.text="Reserve the plot and clear wild growth. Crew buildings stay protected." if k<10 else "Reserve a site in Auralis. Ride the railway to work at the gold sign."
			cost.text="First stage    "+C.supplies(B.fee(k,0))
			var still:=C.missing(king.w,B.fee(k,0))
			note.text="The crew can pay in parts. Hold E at the gold sign to work." if still.is_empty() else "Still to gather    "+C.supplies(still)
			perk.text="Choose a gold plot" if slots.is_empty() else ("Lower platform" if k>=10 else "From the Hearth    "+Roads.bearing(Vector3.ZERO,B.q(cell)))
			if moving:
				cost.text="All progress, homes and finishes move with this building."
				note.text="The new plot will be cleared of wild growth."
			action("move" if moving else "plan","Move district" if moving else "Reserve & deposit","Expand the Hearth" if slots.is_empty() else king.legal(cell,k))
		elif plot<0:
			another.hide()
			action("map","Choose a plot",king.lock(k))
			note.text="Three stages   ·   Pay from shared supplies as you build."
		else:
			var site:Dictionary=king.s.plots[plot]
			var spot:=B.pole(site)
			caption.text=B.PHASE[site.step].to_upper()+"     /     "+COMPASS[site.face].to_upper()
			if k in [1,4,6,7] and king.s.plots.filter(func(l):return l.k==k).size()>1:
				caption.text="Plot %d   /   Select again to cycle sites"%(plot+1)
			status.text="Lower platform" if k>=10 else Roads.bearing(p.position,spot)
			another.text="Build another" if k in [1,4,6,7] and site.step==3 else "Track site"
			if site.style!=style:action("finish","Apply "+B.PAINT[style])
			elif site.step<3:
				var due:=B.missing(site)
				perk.text=B.PHASE[site.step]+"    ·    %d / %d work"%[site.labor,B.need(k)]
				cost.text="Still needed    "+C.supplies(due) if not due.is_empty() else ("Funded. Hold E at the sign to build." if k==0 else "Funded. Builders work every four seconds.")
				action("fund" if not due.is_empty() else "track","Deposit supplies" if not due.is_empty() else "Track site")
				note.text="Hold E at the gold sign to help the crew."
			elif k==9:
				cost.text="Daylight service    /    8 seconds to Auralis"
				action("ride","Ride to Auralis","Go to the station sign" if p.position.distance_to(spot)>5. else "")
			elif k in [0,1,2,3]:
				cost.text="Open for visitors"
				action("visit",["View trophies","Recruit residents","Visit lava forge","Trade with caravan"][k])
			else:
				cost.text="Finished   ·   "+B.PAINT[style];action("track","Track site");another.visible=k in [1,4,6,7]
	elif page==1:
		title.text=B.NAMES[pick];lore.text="“"+B.LINE[pick]+"”";caption.text=B.JOB[pick].to_upper()
		perk.text="Every dawn    "+C.supplies(B.PAY[pick])
		if pick in [0,5,12]:perk.text+="\nHelps on funded building sites"
		cost.text="At home in "+B.NAME[king.s.plots[king.s.people[pick]].k] if king.s.people.has(pick) else "Welcome gift    "+C.supplies(B.bill(pick))
		action("hire","Invite to the kingdom",king.hire_reason(pick),B.bill(pick))
		status.text="%d beds available"%(king.beds()-king.s.people.size())
	elif page==3:
		title.text=B.BOSS[pick];caption.text="T H E   G A L L E R Y"
		lore.text="Defeat "+B.BOSS[pick]+" and display the trophy in the Great Hall."
		perk.text=B.PAINT[pick+2]+" finish    ·    "+C.supplies(B.SUPPLY[pick])+" at dawn"
		cost.text="Ignites the Crown Smithy’s lava forge." if pick==4 else "The whole crew shares this victory."
		var why:String="On display" if king.s.honors&(1<<pick) else ("Finish the Great Hall" if not king.has(0) else ("Victory needed" if not king.owns(pick) else ""))
		action("honor","Mount trophy",why)
	elif page==4:
		var tier:int=king.w.smith.book(p).owned.get(36+pick,[0])[0]
		title.text=C.item_name(36+pick);caption.text="D R A G O N L O R D    /    "+str(tier)+"   OF   3"
		lore.text="Mount Orrox’s skull, then bring Cinderite to the Crown Smithy sign."
		perk.text=C.perk(36+pick,mini(tier+1,3))
		cost.text="Highest rank" if tier==3 else C.supplies(king.armor_cost(pick))
		var why:="Lava forge cold"
		if king.lava():why="Fully forged" if tier==3 else ("Go to the smithy sign" if p.position.distance_to(B.pole(king.s.plots[king.index(2)]))>5. else "")
		action("armor","Forge & equip" if not tier else "Temper & equip",why,king.armor_cost(pick))
	else:
		title.text="Silk caravan";caption.text="W O R D   O N   T H E   R O A D"
		lore.text="“"+B.RUMOR[king.s.day%B.RUMOR.size()]+"”"
		perk.text="Receive    "+C.supplies(king.deal()[1]);cost.text="Give    "+C.supplies(king.deal()[0])
		status.text="%d lots left today"%(3-king.s.trade)
		action("trade","Buy a lot","Build the Silk Market" if not king.has(3) else ("Sold out" if king.s.trade>=3 else ""),king.deal()[0])
	last_bill=C.missing(king.w,billing)
	if not billing.is_empty() and primary.text=="Gather supplies":note.text="Missing    "+C.supplies(C.missing(king.w,billing))

func bit_count()->int:
	var total:=0
	for i in 5:
		if king.s.honors&(1<<i):total+=1
	return total

func choose_plot(relocate:=false)->void:
	moving=relocate
	slots=king.available(kind());choosing=true
	if not slots.is_empty():cell=slots.front()
	if view:view.render_target_update_mode=SubViewport.UPDATE_DISABLED
	fill();map.queue_redraw()

func secondary()->void:
	if choosing:rotate_site()
	elif another.text=="Build another":choose_plot()
	else:track=plot;close()
func rotate_site()->void:
	if choosing:face=(face+1)%4;fill();map.queue_redraw()
	else:yaw+=PI*.5
func change_style()->void:
	if not page in [0,2]:return
	for i in B.PAINT.size():
		style=(style+1)%B.PAINT.size()
		if king.dye(style):break
	fill()
	if style==0 and not king.dye(1):note.text="Reach Hearth 2 or befriend Bramblewick for verdigris."
	if not choosing:preview()
func activate()->void:
	if primary.disabled or not panel.visible:return
	match cmd:
		"map":choose_plot()
		"plan","move":
			pending={"cell":cell,"k":kind()}
			king.send(cmd,plot if moving else kind(),cell,face,style)
		"finish":king.send("finish",plot,Vector2i.ZERO,0,style)
		"fund":king.send("fund",plot)
		"track":track=plot;close()
		"visit":visit(kind())
		"ride":king.send("ride")
		_:king.send(cmd,pick)

func spacing()->float:
	var radius:=1
	for q in slots:radius=maxi(radius,maxi(absi(q.x),absi(q.y)))
	return minf(84.,305./(radius*2.+1.))
func point(q:Vector2i)->Vector2:return Vector2(228,205)+Vector2(q)*spacing()
func draw_map()->void:
	var unit:=spacing()
	var size:=Vector2.ONE*(unit-3.)
	for q in slots:
		var pos:=point(q)
		map.draw_rect(Rect2(pos-size*.5,size),Color("ffd992") if q==cell else Color("805739"))
		map.draw_rect(Rect2(pos-size*.5,size),U.GOLD,false,1.)
		if q==cell:
			var f:=Vector2.DOWN.rotated(-face*PI*.5)
			map.draw_colored_polygon(PackedVector2Array([pos+f*unit*.32,pos+f.rotated(2.39)*unit*.29,pos+f.rotated(-2.39)*unit*.29]),U.INK)
	for lot in king.s.plots:
		if (lot.k>=10)!=(kind()>=10):continue
		var pos:=point(lot.cell)
		if Rect2(0,43,450,314).has_point(pos):U.diamond(map,pos,unit*.38,U.JADE)
	U.diamond(map,point(Vector2i.ZERO),unit*.41,Color("eb6246"))
	map.draw_string(ThemeDB.fallback_font,Vector2(90,373),"Red   Hearth      /      Teal   Claimed" if kind()<10 else "Red   Station      /      Teal   Claimed",HORIZONTAL_ALIGNMENT_CENTER,280,15,U.PAPER)
func click_map(event:InputEvent)->void:
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		var q:=Vector2i(((event.position-point(Vector2i.ZERO))/spacing()).round())
		if q in slots:cell=q;pending={};fill();map.queue_redraw()

func _process(dt:float)->void:
	if not king or not king.initialized:return
	clock+=dt;tick-=dt
	if panel.visible and stage.visible and model:
		model.rotation.y=yaw+.28*sin(clock*.52)
		if tick<=0.:stage.queue_redraw()
	if tick>0.:return
	tick=.083
	var p:FortPlayer=king.w.local_player()
	if panel.visible and clock>=next_bill:
		next_bill=clock+.35
		if not billing.is_empty() and last_bill!=C.missing(king.w,billing):fill()
	if panel.visible and (king.w.is_night or king.w.vaults.local() or not p or p.health<=0 or king.w.ended):close()
	marker.hide()
	if not p or king.w.menu_open or king.w.is_night or king.w.local_build_mode or king.w.ended or king.local() or king.w.vaults.local():return
	if track>=king.s.plots.size():track=-1
	if track>=0:
		var site:Dictionary=king.s.plots[track]
		var sign:=B.pole(site)
		if p.position.distance_to(sign)<3.52:track=-1;return
		if site.k>=10:sign=B.pole(king.s.plots[king.index(9)])
		marker.text=B.NAME[site.k]+"    /    "+("Via railway   ·   " if site.k>=10 else "")+Roads.bearing(p.position,sign)
		marker.show()
	elif king.s.plots.is_empty() and clock>8. and clock<28.:
		marker.text="Y     Charter a Great Hall for your crew";marker.show()
