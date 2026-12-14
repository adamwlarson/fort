extends Control

const U:=preload("res://scripts/fort_interface.gd")
const Sites:=preload("res://scripts/fort_home_sites.gd")
const Display:=preload("res://scripts/fort_home_display.gd")
const Place:=preload("res://scripts/fort_home_place.gd")
const GROUPS:=[
	["Cottage","Bed","Chest","Rug","Painting","Banner","Trophy","Fireplace"],
	["Tavern","Bar","Games","Lute","Chair","Table","Keg","Fireplace"],
	["Planter","Stable","Keg","Fireplace","Table","Rug"],FortSmith.C.STATIONS]
const TAB:=["Furnish","Nearby","Fishing","Social"]
var w:FortWorld
var tool:Place
var open:=false
var fid:=0
var page:="book"
var selected:="Cottage"
var style:=0
var group:=0
var offset:=0
var timer:=0.
var confirm:=false
var mark:=0.
var dock:PanelContainer
var left:PanelContainer
var display:Display
var felt:=preload("res://scripts/fort_revelry_felt.gd").new()
var tabs:Array[Button]=[]
var groups:Array[Button]=[]
var keys:Array[Button]=[]
var choices:Array=[]
var active:=U.frame(true)
var idle:=U.frame()
var head:Label
var body:Label
var foot:Label
var phase:Label
var product:Label
var story:Label
var cost:Label
var edit:Button
var meals:Button
var dye:Button
var place:Button
var price:Dictionary={}

func label(parent:Control,rect:Rect2,sz:int,ink:Color,words:="")->Label:
	var n:=Label.new()
	n.text=words;n.position=rect.position;n.size=rect.size;n.clip_text=true
	n.add_theme_color_override("font_color",ink);n.add_theme_font_size_override("font_size",sz)
	n.mouse_filter=Control.MOUSE_FILTER_IGNORE;n.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	parent.add_child(n);return n

func button(parent:Control,rect:Rect2,words:String,call:Callable,gold:=false)->Button:
	var b:=Button.new();b.position=rect.position;b.size=rect.size;b.text=words
	b.focus_mode=Control.FOCUS_NONE;b.pressed.connect(call)
	U.action(b,gold);parent.add_child(b);return b

func panel(rect:Rect2)->PanelContainer:
	var box:=PanelContainer.new();box.position=rect.position;box.size=rect.size
	add_child(box);U.panel(box,0)
	var inner:=Control.new();box.add_child(inner);inner.mouse_filter=Control.MOUSE_FILTER_IGNORE
	inner.draw.connect(func():
		inner.draw_line(Vector2(27,73),Vector2(rect.size.x-27,73),U.LINE,1.)
		for x in [27,rect.size.x-27]:U.diamond(inner,Vector2(x,73),4.,U.GOLD))
	box.hide()
	return box

func _ready()->void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);theme=U.theme()
	var marker:=label(self,Rect2(166,488,948,65),15,U.GOLD)
	marker.add_theme_stylebox_override("normal",U.banner())
	marker.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;marker.hide()
	tool=Place.new(w,marker)
	dock=panel(Rect2(625,40,625,640))
	var c:Control=dock.get_child(0)
	U.heading(label(c,Rect2(30,16,330,51),28,U.GOLD,"Hearth & Home"),29)
	phase=label(c,Rect2(340,22,128,36),14,U.JADE)
	button(c,Rect2(471,22,126,39),"Close   /   O",close_panel)
	for i in TAB.size():tabs.append(button(c,Rect2(29+i*143,88,139,43),TAB[i],tab.bind(i)))
	head=label(c,Rect2(30,139,558,41),23,U.GOLD);U.heading(head,24)
	body=label(c,Rect2(32,180,562,103),15,U.PAPER)
	body.add_theme_constant_override("line_spacing",0)
	body.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	body.vertical_alignment=VERTICAL_ALIGNMENT_TOP
	for i in 4:groups.append(button(c,Rect2(29+i*143,192,138,42),["Bedroom","Taproom","Homestead","Workshops"][i],collection.bind(i)))
	for i in 10:
		var b:=button(c,Rect2(29+(i%2)*286,268+(i/2)*59,280,55),"",press.bind(i))
		b.add_theme_stylebox_override("hover",active);b.add_theme_stylebox_override("disabled",idle)
		var name_tag:=label(b,Rect2(17,3,246,27),16,U.PAPER)
		name_tag.add_theme_font_override("font",U.face())
		label(b,Rect2(17,28,246,20),13,U.JADE)
		keys.append(b)
	edit=button(c,Rect2(29,560,161,38),"Edit furnishing",manage)
	meals=button(c,Rect2(200,560,151,38),"Share a meal",func():show_page("life",fid))
	foot=label(c,Rect2(31,599,566,25),13,U.MUTED)
	left=panel(Rect2(31,40,575,640));var a:Control=left.get_child(0)
	product=label(a,Rect2(31,17,511,44),28,U.GOLD);U.heading(product,27)
	display=Display.new();display.position=Vector2(26,90);display.size=Vector2(523,318)
	display.w=w;a.add_child(display)
	story=label(a,Rect2(33,420,509,74),16,U.PAPER)
	story.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	cost=label(a,Rect2(33,497,508,32),16,U.JADE)
	dye=button(a,Rect2(32,552,226,55),"",recolour)
	place=button(a,Rect2(269,552,274,55),"Choose a site",start_build,true)
	add_child(felt)

func tab(index:int)->void:
	show_page(["book","near","life","social"][index],0)

func show_page(next_page:String,key:int)->void:
	if not open:
		if w.menu_open or w.ended or not w.local_player() or w.local_player().health<=0:return
		if w.local_player().mounted_ballista>=0:w.show_toast("Dismount from the tower first");return
		if w.local_build_mode:w.toggle_build_mode()
		tool.cancel()
		open=true;w.menu_open=true;Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
		mark=w.clock
		dock.show()
	page=next_page;fid=key;offset=0;confirm=false
	left.visible=page=="book";display.set_process(left.visible)
	if page=="book":
		for kind in Sites.BOOK:
			price[kind]=w.home.sites.price(kind,w.local_player().boons.has("builder"))
		display.preview(selected,style)
	refresh()

func close_panel()->void:
	if not open:return
	open=false;w.menu_open=false;dock.hide();left.hide();felt.hide();display.set_process(false)
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

func collection(i:int)->void:
	group=i;selected=GROUPS[i][0]
	display.preview(selected,style);refresh()

func recolour()->void:
	style=(style+1)%3
	display.preview(selected,style);refresh()

func start_build()->void:
	close_panel();tool.begin(selected,style)

func visit(p:FortPlayer)->bool:
	if w.home.items.is_empty():return false
	for other in w.players.values():
		if other.health<=0 and other.position.distance_to(p.position)<2.7:return false
	var key:=w.home.nearby(p)
	if key==0 or not w.home.in_reach(p,key):return false
	station(key);return true

func station(key:int)->void:
	if not w.home.items.has(key):return
	var kind:String=w.home.items[key].kind
	if kind in FortSmith.C.STATIONS:
		close_panel();w.hud.outfitter.open_panel(key);return
	if kind in w.home.PARTY_KINDS:show_page("social",key)
	elif kind in w.home.LIFE_KINDS:show_page("life",key)
	else:show_page("item",key)

func manage()->void:
	if page=="edit":station(fid)
	else:show_page("edit",fid)

func send(cmd:String,arg:=0)->void:
	w.request_action("home",{"page":page,"cmd":cmd,"arg":arg,"fid":fid})
	timer=0.

func press(i:int)->void:
	if i>=choices.size() or not open:return
	var row:Dictionary=choices[i]
	if row.get("disabled",false):return
	var arg:int=row.get("arg",0)
	match row.cmd:
		"preview":
			selected=row.kind;display.preview(selected,style)
		"station":station(arg);return
		"more":offset=arg
		"move":
			if w.home.items.has(fid):
				var item:Dictionary=w.home.items[fid]
				close_panel();tool.begin(item.kind,item.style,fid)
			return
		"pack":confirm=true
		"cancel":confirm=false
		_:
			send(row.cmd,arg)
			if row.get("close",false):close_panel();return
	if open:refresh()

func shop()->Dictionary:
	var rows:Array=[]
	for kind in GROUPS[group]:
		rows.append({"label":Sites.BOOK[kind][0],"cmd":"preview","kind":kind,"hint":GameData.supplies_text(price[kind],true),"chosen":selected==kind})
	product.text=Sites.BOOK[selected][0];story.text=Sites.BOOK[selected][3]
	var base:Dictionary=price[selected]
	cost.text="Cost   "+GameData.supplies_text(base,true)+"       In stock   "+GameData.supplies_text({"wood":w.shared.wood,"stone":w.shared.stone},true)
	cost.add_theme_color_override("font_color",U.JADE if w.shared.wood>=base.get("wood",0) and w.shared.stone>=base.get("stone",0) else U.WARNING)
	dye.text="Finish   /   "+Sites.STYLES[style]+"    >"
	place.text="Choose a site" if selected in Sites.KITS else "Place furnishing"
	return {"title":"The carpenter’s catalogue","body":"","buttons":rows}

func near(p:FortPlayer)->Dictionary:
	var found:Array=[]
	for key in w.home.items:
		if w.home.in_reach(p,key):found.append([key,p.position.distance_to(w.home.items[key].pos)])
	found.sort_custom(func(a,b):return a[1]<b[1])
	var rows:Array=[]
	if offset>=found.size():offset=0
	for i in range(offset,mini(found.size(),offset+8)):
		var key:int=found[i][0]
		var item:Dictionary=w.home.items[key]
		rows.append({"label":Sites.BOOK[item.kind][0],"cmd":"station","arg":key,"hint":"%.1f m   ·   %s   ·   %s"%[found[i][1],Sites.STYLES[item.style],"Yours" if item.slot==p.class_id else item.name]})
	if found.size()>8:rows.append({"label":"More nearby","cmd":"more","arg":offset+8 if offset+8<found.size() else 0})
	var words:="Walk up to a furnishing and press E, or choose one nearby.\nSelect Edit furnishing to move, recolour or pack away your own work."
	if w.home.beds.has(p.class_id):
		var at:Vector3=w.home.items[w.home.beds[p.class_id]].pos
		words+="\nYour bed   ·   "+FortWorld.Roads.bearing(p.position,at)
	return {"title":"Nearby furnishings   /   %d"%found.size(),"body":words,"buttons":rows}

func furnishing(p:FortPlayer)->Dictionary:
	var item:Dictionary=w.home.items[fid]
	var mine:bool=item.slot==p.class_id
	var words:String=Sites.BOOK[item.kind][3]
	var rows:Array=[]
	if page=="edit":
		if confirm:
			words="Pack this up and return the materials to crew stock?\nThe floor and walls will stay in place."
			if item.get("rank",1)>1:words="Packing returns the base materials. Station upgrades will be lost. Move it to keep its rank."
			rows=[{"label":"Pack away","cmd":"salvage","close":true},{"label":"Keep here","cmd":"cancel"}]
		else:
			rows=[{"label":"Move","cmd":"move","hint":"Keep its contents"},{"label":"Change finish","cmd":"dye","hint":"Current   ·   "+Sites.STYLES[item.style]},{"label":"Pack away","cmd":"pack","hint":"Return materials to stock"}]
	elif mine and item.kind=="Bed":
		var here:bool=w.home.beds.get(p.class_id,0)==fid
		words="Rescue point   ·   "+("This bed" if here else "Elsewhere")+"\nRest here by day to heal 30 health once every 45 seconds."
		rows=[{"label":"Rest","cmd":"rest","close":true,"hint":"Move to stand up"},{"label":"Use the hearth" if here else "Set home here","cmd":"home"}]
	elif mine and item.kind=="Chest":
		words="Personal coffer   ·   99 of each material\nYour pack   ·   %d / %d"%[p.total_carried(),p.carry_limit]
		rows.append({"label":"Store supplies","cmd":"store","hint":"From your pack"})
		for i in 3:
			var k:String=w.home.STASH[i]
			var count:int=item.stash.get(k,0)
			rows.append({"label":"Take "+k,"cmd":"store","arg":i+1,"hint":"%d stored"%count,"disabled":count==0 or p.total_carried()>=p.carry_limit})
	elif not mine:words=item.name+"’s "+Sites.BOOK[item.kind][0].to_lower()+"   ·   "+Sites.STYLES[item.style]
	return {"title":Sites.BOOK[item.kind][0],"body":words,"buttons":rows}

func refresh()->void:
	var p:=w.local_player()
	if not p or p.health<=0 or w.ended:close_panel();return
	if fid!=0 and not w.home.in_reach(p,fid):close_panel();return
	var id:=p.peer_id
	var data:Dictionary
	match page:
		"book":data=shop()
		"near":data=near(p)
		"life":data=w.home.life.menu(id,fid)
		"social":data=w.home.social.menu(id,fid)
		_:data=furnishing(p)
	if data.is_empty():close_panel();return
	if page=="social" and fid and w.home.items[fid].kind=="Games":
		felt.present(id,w.home.social.games.tables.get(fid,{}))
	else:felt.hide()
	phase.text="%s %d   ·   %d:%02d"%["Night" if w.is_night else "Day",w.wave if w.is_night else w.wave+1,int(w.phase_time)/60,int(w.phase_time)%60]
	phase.add_theme_color_override("font_color",U.WARNING if w.is_night or w.phase_time<30. else U.JADE)
	head.text=data.title;body.text=data.body
	choices=data.buttons
	edit.visible=fid!=0 and w.home.items[fid].slot==p.class_id
	edit.text="Back to item" if page=="edit" else "Edit furnishing"
	meals.visible=page=="social" and fid!=0 and w.home.items[fid].kind=="Table"
	var selected_tab:=1 if fid!=0 else ["book","near","life","social"].find(page)
	for i in tabs.size():tabs[i].add_theme_stylebox_override("normal",active if i==selected_tab else idle)
	for i in groups.size():
		groups[i].visible=page=="book"
		groups[i].add_theme_stylebox_override("normal",active if i==group else idle)
	for i in keys.size():
		var b:=keys[i]
		b.visible=i<choices.size()
		if not b.visible:continue
		var choice:Dictionary=choices[i]
		b.disabled=choice.get("disabled",false)
		b.modulate=Color(.64,.72,.77) if b.disabled else Color.WHITE
		b.add_theme_stylebox_override("normal",active if choice.get("chosen",false) else idle)
		b.position.y=(258 if page=="book" else 283)+(i/2)*(72 if page=="book" else 59)
		b.size.y=65 if page=="book" else 55
		var word:Label=b.get_child(0);var hint:Label=b.get_child(1)
		word.text=choice.label;hint.text=choice.get("hint","")
		word.position.y=8 if page=="book" else (12 if hint.text=="" else 3)
		hint.position.y=34 if page=="book" else 28
		word.add_theme_color_override("font_color",U.GOLD if choice.get("chosen",false) else U.PAPER)
		b.tooltip_text=word.text+"   "+hint.text
	foot.text="The world keeps moving while you visit."
	if page=="book":foot.text="Open ground adds stone foundations. Press V to find a site."
	elif music_keys():foot.text="1 – 8   Play notes together   ·   Hold the rhythm with friends."
	elif page=="life" and fid==0:foot.text="Space   Cast or reel   ·   Fish from the shore on foot."
	if w.toast_time>0. and w.clock-mark>.2 and w.toast_time<=3.:foot.text=w.toast_text

func music_keys()->bool:
	return page=="social" and (not fid or w.home.items.get(fid,{}).get("kind")=="Lute") and w.home.social.instrument(w.multiplayer.get_unique_id())>=0

func handle(event:InputEvent)->bool:
	if event is InputEventKey and event.pressed and not event.echo:
		var code:int=event.physical_keycode if event.physical_keycode else event.keycode
		if code==KEY_O:
			if open:close_panel()
			else:tab(0)
			return true
		if not open and not w.menu_open and not w.local_build_mode and tool.kind=="" and code>=KEY_1 and code<=KEY_8 and w.home.social.instrument(w.multiplayer.get_unique_id())>=0:
			w.request_action("home",{"page":"social","fid":0,"cmd":"note","arg":code-KEY_1})
			return true
		if open:
			if code==KEY_ESCAPE:close_panel()
			elif page=="life" and fid==0 and code==KEY_SPACE:send("reel" if w.home.life.fishing(w.multiplayer.get_unique_id()) else "cast")
			elif code>=KEY_1 and code<=KEY_8 and music_keys():send("note",code-KEY_1)
			return true
	if tool.kind!="":return tool.handle(event)
	return open

func _process(delta:float)->void:
	if tool.kind!="":tool.update()
	if not open:return
	timer-=delta
	if timer<=0.:
		refresh();timer=.08 if page=="life" and fid==0 else .2
