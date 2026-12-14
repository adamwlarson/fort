extends PanelContainer
## I opens the kit anywhere. Visiting a shop also selects its first recipe.
## All costs and requirements below come from the same catalogue as the host.
const U:=preload("res://scripts/fort_interface.gd")
const C:=FortSmith.C
const Wear:=FortSmith.Wear
const Sites:=preload("res://scripts/fort_home_sites.gd")
const TABS:=["Equipment","Refine","Enchant","Dye","Stations"]
const RARITY:=["f4e5cb","92e5af","7fcbff","dcb2ff","ffbb52"]
var w:FortWorld
var pane:Control
var tabs:Array[Button]=[]
var rows:Array[Button]=[]
var values:Array[Label]=[]
var options:Array[Button]=[]
var active:=U.frame(true)
var idle:=U.frame()
var stage:ColorRect
var viewport:SubViewport
var model:Node3D
var yaw:=.4
var dragging:=false
var tick:=0.
var elapsed:=0.
var last:=[]
var tab:=0
var slot:=0
var family:=0
var shop:=0
var recipe:=0
var fid:=-1
var rune:=1
var dye:=1
var task:Dictionary={}
var pinned:Dictionary={}
var locator:Label
var guide_time:=0.
var pending:=-1
var gleam:Tween
var title:Label
var subtitle:Label
var heading:Label
var location:Label
var prompt:Label
var detail:Label
var set_head:Label
var set_text:Label
var cost:Label
var hint:Label
var primary:Button
var swap:Button
var pin:Button
var edit:Button
var status:Label
var stage_caption:Label
var station_button:Button
var unpin:Button

func label(parent:Node,rect:Rect2,words:String,sz:int,color:Color)->Label:
	var l:=Label.new();parent.add_child(l)
	l.position=rect.position;l.size=rect.size;l.text=words
	l.clip_text=true;l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size",sz);l.add_theme_color_override("font_color",color)
	l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	return l

func line(x:int,y:int,width:int,h:int,sz:int,color:Color,words:="")->Label:
	var l:=label(pane,Rect2(x,y,width,h),words,sz,color)
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	return l

func button(x:int,y:int,width:int,h:int,words:String,cb:Callable,strong:=false)->Button:
	var b:=Button.new();pane.add_child(b);b.text=words
	U.action(b,strong);b.add_theme_font_size_override("font_size",15)
	b.position=Vector2(x,y);b.size=Vector2(width,h)
	b.focus_mode=Control.FOCUS_NONE;b.pressed.connect(cb)
	return b

func _ready()->void:
	name="Outfitter";theme=U.theme();U.panel(self,0)
	position=Vector2(43,28);size=Vector2(1194,664)
	pane=Control.new();add_child(pane)
	U.heading(line(33,16,256,51,31,U.GOLD,"The Great Forge"),30)
	for i in TABS.size():
		tabs.append(button(309+i*139,22,134,43,TABS[i],change.bind(i)))
	button(1024,22,139,43,"Close   /   I",close_panel)
	heading=line(36,76,233,31,14,U.GOLD)
	for i in 9:
		var b:=button(29,109+i*51,253,48,"",choose.bind(i))
		rows.append(b)
		values.append(label(b,Rect2(19,1,218,44),"",16,U.PAPER))
	station_button=button(29,582,253,52,"Build a station   /   O",build)
	stage=ColorRect.new();stage.position=Vector2(305,90);stage.size=Vector2(398,354)
	var sky:=ShaderMaterial.new();sky.shader=preload("res://assets/shaders/stable.gdshader")
	stage.material=sky;pane.add_child(stage)
	stage.gui_input.connect(rotate_view);stage.mouse_default_cursor_shape=Control.CURSOR_DRAG
	stage_caption=label(stage,Rect2(20,7,360,25),"",13,U.PAPER)
	set_head=line(314,452,387,34,21,U.GOLD);U.heading(set_head,21)
	set_text=line(314,484,382,85,16,U.PAPER)
	status=line(314,578,378,56,14,U.JADE)
	location=line(732,81,424,34,15,U.JADE)
	title=line(730,113,434,46,29,U.GOLD);U.heading(title,29)
	subtitle=line(732,160,435,30,16,U.MUTED)
	for i in 6:
		options.append(button(728+(i%2)*220,201+(i/2)*48,215,44,"",pick.bind(i)))
	detail=line(734,351,424,58,17,U.PAPER)
	prompt=line(734,416,426,25,14,U.GOLD)
	cost=line(734,443,427,52,16,U.PAPER)
	hint=line(734,496,429,64,15,U.JADE)
	pin=button(1009,413,149,36,"Pin recipe",track)
	unpin=button(567,582,132,44,"Clear pin",clear_pin)
	swap=button(728,569,135,57,"Equip",wear)
	primary=button(869,569,289,57,"Craft and wear",submit,true)
	edit=button(728,569,135,57,"Move / edit",manage)
	locator=label(w.hud,Rect2(18,174,322,82),"",14,U.GOLD)
	locator.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	locator.add_theme_stylebox_override("normal",U.banner())
	locator.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;locator.hide()
	hide();set_process(false)

func rotate_view(event:InputEvent)->void:
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:dragging=event.pressed
	if dragging and event is InputEventMouseMotion:yaw+=event.relative.x*.012

func open_panel(key:=-1)->void:
	var p:=w.local_player()
	if not p or w.menu_open or w.local_build_mode or w.ended or p.health<=0 or p.mounted_ballista>=0:return
	fid=key
	var index:=w.smith.station(fid)
	if index>=0:
		shop=index
		slot=[3,0,0,4,slot,slot,6,8][index]
		recipe=4 if shop==5 else (2 if shop==3 else 0)
	w.menu_open=true;Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	if not viewport and DisplayServer.get_name()!="headless":
		viewport=preload("res://scripts/fort_turntable.gd").create(stage)
	if viewport:viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	show();locator.hide();set_process(true);last=[]
	change(1 if index==2 else (2 if index==4 else (3 if index==5 else 0)))
	pivot_offset=size*.5
	create_tween().tween_property(self,"scale",Vector2.ONE,.19).from(Vector2.ONE*.965).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func close_panel()->void:
	if not visible:return
	hide();set_process(false);dragging=false;w.menu_open=false;pending=-1
	if gleam:gleam.kill()
	stage.material.set_shader_parameter("forge_light",0.)
	if viewport:viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	if model:model.queue_free();model=null
	if not w.ended:Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

func build()->void:
	var selected:int=task.get("shop",shop)
	close_panel()
	var menu=w.hud.house
	menu.group=3;menu.selected=C.STATIONS[selected];menu.show_page("book",0)

func manage()->void:
	var key:int=task.fid
	close_panel();w.hud.house.show_page("edit",key)

func change(index:int)->void:
	tab=index
	var b:=w.smith.book(w.local_player())
	if tab in [2,3] and not b.wear.has(slot) and not b.wear.is_empty():slot=b.wear.keys()[0]
	if b.wear.has(slot):family=C.family(b.wear[slot])
	if tab==4 and w.smith.station(fid)<0 and task.has("shop"):shop=task.shop
	refresh()

func choose(i:int)->void:
	match tab:
		1:recipe=i
		4:shop=i
		_:
			slot=i
			var b:=w.smith.book(w.local_player())
			if b.wear.has(i):family=C.family(b.wear[i])
			elif tab!=0:
				for id in b.owned:
					if C.slot(id)==slot:family=C.family(id);break
	refresh()

func pick(i:int)->void:
	if tab==0:family=i
	elif tab==2:rune=i
	elif tab==3:dye=i
	refresh()

func send(cmd:String,id:int,arg:int,key:int,rev:int)->void:
	pending=rev
	w.request_action("smith",{"cmd":cmd,"id":id,"arg":arg,"fid":key,"rev":rev})
	refresh()

func wear()->void:
	send("remove" if task.worn else "equip",task.id,0,-1,task.rev)

func submit()->void:
	if task.get("build",false):build();return
	if task.get("navigate",false):
		pinned=task.duplicate(true);guide_time=0.;close_panel();return
	if task.get("visit",false):
		shop=task.shop;change(4);return
	send(task.cmd,task.id,task.arg,task.fid,task.rev)

func clear_pin()->void:
	pinned.clear();guide_time=0.;refresh()

func track()->void:
	pinned={} if same_pin() else task.duplicate(true)
	guide_time=0.;refresh()

func same_pin()->bool:
	return pinned.get("cmd","")==task.cmd and pinned.id==task.id and pinned.arg==task.arg

func update_rows(b:Dictionary)->void:
	for i in tabs.size():
		tabs[i].add_theme_stylebox_override("normal",active if i==tab else idle)
	heading.text="RECIPES" if tab==1 else ("CRAFTING STATIONS" if tab==4 else "EQUIPPED    ·    %d / 9"%b.wear.size())
	for i in rows.size():
		rows[i].visible=not (i==8 and tab in [1,4])
		if not rows[i].visible:continue
		var selected:=slot
		var text:String
		var color:=U.PAPER
		if tab==1:
			selected=recipe;text=C.PROCESS[i][0]
		elif tab==4:
			selected=shop;text=C.NAMES[i]
		elif b.wear.has(i):
			var id:int=b.wear[i]
			text="%s    ·    %s"%[C.item_name(id),["","I","II","III"][b.owned[id][0]]]
			color=Color(C.COLORS[C.family(id)])
		else:
			text=C.SLOT[i]+"    /    Empty";color=U.MUTED
		values[i].text=text;values[i].add_theme_color_override("font_color",color)
		rows[i].add_theme_stylebox_override("normal",active if selected==i else idle)
	for i in options.size():
		var button:=options[i]
		button.visible=tab in [0,3] or (tab==2 and i<C.GLYPHS.size())
		if not button.visible:continue
		var label_text:String
		var highlighted:=family
		var color:=U.PAPER
		if tab==0:
			var id:=i*9+slot
			label_text=C.SETS[i]
			if b.owned.has(id):label_text+="   "+["","I","II","III"][b.owned[id][0]]
			color=Color(C.COLORS[i]) if C.unlocked(w,i) else U.MUTED
		elif tab==2:
			label_text=C.GLYPHS[i];highlighted=rune
			color=Color(Wear.RUNES[i])
		else:
			label_text=C.DYES[i];highlighted=dye
			color=Color(C.TONES[i]).lightened(.29)
		button.text=label_text
		button.add_theme_color_override("font_color",color)
		button.add_theme_stylebox_override("normal",active if i==highlighted else idle)

static func bearing(offset:Vector3)->String:
	return FortWorld.Roads.bearing(Vector3.ZERO,offset)

func destination(p:FortPlayer,plan:Dictionary)->String:
	var nearest:=w.smith.nearest(p,plan.shop,false)
	var offset:=Vector3.INF
	var shop_name:String=C.NAMES[plan.shop]
	if nearest>0:offset=w.home.items[nearest].pos-p.position
	if plan.get("starter",false):
		var workshop:=FortHearthGrowth.workshop(w)-p.position
		if workshop.length_squared()<offset.length_squared():shop_name="Hearth workshop";offset=workshop
	if not offset.is_finite():return ""
	return shop_name+"   ·   "+("E to use" if offset.length()<=3.1 else bearing(offset))

func refresh()->void:
	var p:=w.local_player()
	if not p or w.ended or p.health<=0 or p.mounted_ballista>=0:close_panel();return
	var b:=w.smith.book(p)
	if pending>=0 and b.rev>pending:
		pending=-1
		if gleam:gleam.kill()
		gleam=create_tween()
		gleam.tween_method(func(v:float):stage.material.set_shader_parameter("forge_light",v),1.,0.,.65)
	update_rows(b)
	var id:=family*9+slot
	var item:Array=b.owned.get(id,[0,0,0])
	var level:int=item[0]
	var cmd:String=["craft","process","enchant","dye","improve"][tab]
	var arg:int=[level,0,rune,dye,0][tab]
	var site:int=[C.SHOP[slot],C.PROCESS[recipe][1],4,5,shop][tab]
	var starter:=tab==0 and family==0 and level==0
	var key:=w.smith.resolve(p,site,fid,starter)
	var rank:=w.smith.tier(key)
	var display_name:String=C.NAMES[site] if key!=0 else "Hearth workshop"
	var caption:=C.item_name(id)
	var action:=""
	var worn:bool=b.wear.get(slot,-1)==id
	var tint:=Color(C.COLORS[family])
	var text_color:=U.PAPER
	var equipment:=tab in [0,2,3]
	if equipment:
		var count:=0
		for worn_id in b.wear.values():
			if C.family(worn_id)==family:count+=1
		var quality:=C.rarity(id,maxi(1,level))
		title.text=caption
		subtitle.text=C.RARITY[quality]+"   ·   "+("Rank %d"%level if level else "Pattern")+"   ·   "+("Equipped" if worn else ("Owned" if level else C.SLOT[slot]))
		text_color=Color(RARITY[quality])
		set_head.text="%s   ·   %d worn"%[C.SETS[family],count]
		set_text.text=("%s   %s\n%s   %s"%["Active" if count>=2 else "2 pieces",C.TWO[family],"Active" if count>=4 else "4 pieces",C.FOUR[family]])
		detail.text=C.perk(id,maxi(1,level))
		if level and level<3:detail.text+="   →   "+C.perk(id,level+1).get_slice(" ",0)
		if tab==2:detail.text+="\n"+C.GLYPHS[rune]+"   /   "+C.MAGIC[rune]
		elif tab==3:detail.text+="\nPreviewing "+C.DYES[dye]
		elif level:detail.text+="\n"+C.DYES[item[2]]+"   ·   "+(C.GLYPHS[item[1]]+"   "+C.MAGIC[item[1]] if item[1] else "No enchantment")
		else:detail.text+="\n"+("Blueprint learned" if C.unlocked(w,family) else C.GATES[family])
		action=("Craft and equip" if not level else "Upgrade and equip") if tab==0 else ("Bind rune" if tab==2 else "Apply colour")
		if arg==0 and tab in [2,3]:action="Remove rune" if tab==2 else "Restore original"
		if tab in [2,3]:
			caption+=("  /  "+C.GLYPHS[rune]) if tab==2 else ("  /  "+C.DYES[dye])
	else:
		tint=U.GOLD if site<4 else U.JADE
		var stock:=PackedStringArray()
		for mat in C.REFINED:stock.append("%d %s"%[w.shared.get(mat,0),GameData.resource_name(mat)])
		set_head.text="Crew materials"
		set_text.text="   ·   ".join(stock)
		if tab==1:
			var row:Array=C.PROCESS[recipe]
			id=recipe;caption=row[0];title.text=caption
			subtitle.text="Drink immediately" if id==6 else "Produces %d %s"%( [row[4]+rank-1,GameData.resource_name(row[3])] )
			detail.text=row[5];action="Brew and drink" if id==6 else "Refine for the crew"
		else:
			id=0;arg=rank;caption=display_name;title.text=caption
			subtitle.text=["Apprentice","Journeyman","Master"][rank-1] if key>0 else "Build from the Workshops collection"
			detail.text=Sites.BOOK[C.STATIONS[site]][3]
			if key>0 and rank<3:
				var bonus:="Unlock rank %d equipment."%(rank+1)
				if site in [2,5]:bonus="Gain one extra material per batch."
				if site==3:bonus="Gain one more leather per batch and unlock rank %d packs."%(rank+1)
				if site==4:bonus="Unlock Harvest and Wings." if rank==1 else "Halve rune costs, rounded up."
				detail.text+="\n\nNext rank   ·   "+bonus
			action="Improve to rank %d"%(rank+1)
	detail.position.y=351 if equipment else 202
	detail.size.y=58 if equipment else 107
	detail.vertical_alignment=VERTICAL_ALIGNMENT_CENTER if equipment else VERTICAL_ALIGNMENT_TOP
	subtitle.add_theme_color_override("font_color",text_color)
	set_head.add_theme_color_override("font_color",tint)
	stage.material.set_shader_parameter("glow",tint)
	location.text=display_name.to_upper()+("   /   RANK %d"%rank if key>0 else ("   /   NEARBY" if key==0 else "   /   OUT OF REACH"))
	location.add_theme_color_override("font_color",U.JADE if key>=0 else U.MUTED)
	task={"cmd":cmd,"id":id,"arg":arg,"shop":site,"fid":key,"rev":b.rev,"worn":worn,"caption":caption,"starter":starter}
	var gate:=w.smith.requirement(cmd,id,arg,b,key)
	if cmd=="process" and id==6 and p.health>=p.max_health and FortCooking.has(p,"fleet"):gate="Already at full health with Fleet active"
	var fee:=FortSmith.cost(cmd,id,arg,rank)
	var maxed:=arg==3 and cmd in ["craft","improve"]
	if maxed:fee={}
	var need:=C.missing(w,fee)
	var building:=tab==4 and key<0
	if building:
		fee=Sites.payment(C.STATIONS[site],p.boons.has("builder"));task.build=true
	prompt.text="BASE MATERIALS   /   FLOOR EXTRA" if building else ("MASTERWORK" if maxed else "CREW STOCK   /   NEEDED")
	var amounts:=PackedStringArray()
	for mat in fee:
		amounts.append("%d / %d %s"%[w.shared.get(mat,0),fee[mat],GameData.resource_name(mat)])
	cost.text="   ·   ".join(amounts) if not amounts.is_empty() else "Free"
	if maxed:cost.text="Highest rank reached"
	elif building:cost.text=C.supplies(fee)
	var why:=gate
	if starter and key<0:why="Use the Hearth workshop or visit a "+display_name+"."
	var route:=destination(p,task) if key<0 else ""
	if building and not route.is_empty():
		task.build=false;task.navigate=true
		why="Your crew has one. "+route
		subtitle.text="Already built   /   Track it or place another with O"
	elif building:why="Place a station with O, then stand beside it and press E."
	elif key<0 and not route.is_empty() and (gate.begins_with("Visit") or starter):
		why=route;task.navigate=true
	elif why.is_empty() and not need.is_empty():why="Need "+C.supplies(need)+". "+C.material_hint(w,need.keys()[0])
	elif why.is_empty():why="Ready   ·   "+("This gear stays with your dwarf." if equipment else "Everyone can use this station.")
	hint.text=why;hint.tooltip_text=why
	hint.add_theme_color_override("font_color",U.JADE if gate.is_empty() and need.is_empty() else U.GOLD)
	var visit:bool=(key<0 and not building and not maxed and (gate.begins_with("Visit") or starter)) or (tab!=4 and gate.begins_with("Needs station rank"))
	if visit:task.visit=true
	primary.text="Build this station" if building else ("View station" if visit else ("Masterwork" if maxed else action))
	if task.get("navigate",false):primary.text="Track station"
	elif visit and key>0:primary.text="View station upgrade"
	primary.disabled=not building and not visit and (not gate.is_empty() or not need.is_empty())
	swap.visible=equipment and level>0
	swap.text="Unequip" if worn else "Equip"
	edit.visible=tab==4 and key>0 and w.home.items[key].slot==p.class_id
	pin.visible=not building and not maxed and gate!="Already applied" and gate!="Craft this piece first"
	pin.text="Unpin" if same_pin() else "Pin recipe"
	primary.position.x=869 if swap.visible or edit.visible else 728
	primary.size.x=289 if swap.visible or edit.visible else 430
	station_button.text="Build a station   /   O"
	if not pinned.is_empty():
		if pinned.cmd=="craft" and b.owned.get(pinned.id,[0])[0]>pinned.arg:pinned.clear()
		elif pinned.cmd=="improve" and w.smith.tier(pinned.fid)>pinned.arg:pinned.clear()
		elif pinned.cmd in ["enchant","dye"] and b.owned.has(pinned.id) and b.owned[pinned.id][1 if pinned.cmd=="enchant" else 2]==pinned.arg:pinned.clear()
	status.text=("%s   ·   %d:%02d     /     %d patterns learned"%["Night" if w.is_night else "Day",int(w.phase_time)/60,int(w.phase_time)%60,learned()])
	unpin.visible=not pinned.is_empty()
	status.size.x=246 if unpin.visible else 378
	if not pinned.is_empty():status.text+="\nPinned   ·   "+pinned.caption
	elif w.toast_time>0 and w.toast_text.contains("   ·   "):status.text+="\n"+w.toast_text
	else:status.text+="\nShared materials   ·   Personal equipment"
	stage_caption.text=("Try on" if equipment and not worn else "Preview")+"    /    Drag to turn"
	preview(p,b,site,rank)

func learned()->int:
	var count:=0
	for f in 6:
		if C.unlocked(w,f):count+=9
	return count

func preview(p:FortPlayer,b:Dictionary,site:int,rank:int)->void:
	if not viewport:return
	var signature:=[b.rev,tab,slot,family,rune,dye,site,rank,p.travel_mode]
	if last==signature:return
	last=signature
	if model:viewport.remove_child(model);model.queue_free()
	var camera:=viewport.get_camera_3d()
	var h:=.9
	var extent:=2.27
	yaw=.44
	if tab in [1,4]:
		model=Wear.station(C.STATIONS[site],0,rank)
		h=1.12;extent=3.18
	else:
		var outfit:=b.duplicate(true)
		var id:=family*9+slot
		outfit.wear[slot]=id
		if not outfit.owned.has(id):outfit.owned[id]=[1,0,0]
		if tab==2:outfit.owned[id][1]=rune
		elif tab==3:outfit.owned[id][2]=dye
		if slot==8:
			var mode:=p.travel_mode if FortMounts.riding(p.travel_mode) else FortMounts.HORSE
			model=FortArt.make_mount(mode);Wear.mount(model,outfit)
			yaw=1.17;h=1.22;extent=4.6 if mode==FortMounts.DRAKE else 3.5
		else:
			model=FortArt.dwarf(p.class_id)
			if slot==4:yaw=2.65
			if slot in [5,6]:yaw=-.64
			var rigs:=model.find_children("*","Skeleton3D",true,false)
			if not rigs.is_empty():Wear.attach(rigs[0],outfit)
			var anim:=FortPlayer.find_animation(model)
			if anim and anim.has_animation("Idle"):anim.play("Idle")
	viewport.add_child(model);model.rotation.y=yaw
	camera.size=extent;camera.position=Vector3(0,h+1.29,6.3)
	camera.look_at(Vector3.UP*h)

func _process(dt:float)->void:
	elapsed+=dt;tick-=dt
	if tick<=0:
		tick=.2;refresh()
	if model:model.rotation.y=yaw+sin(elapsed*.72)*.088

func guide(p:FortPlayer,dt:float)->void:
	var ore:=p.boons.has("lantern")
	if (pinned.is_empty() and not ore) or w.menu_open or w.ended or p.health<=0 or w.local_build_mode or w.hud.map.mode==3:
		locator.hide();return
	guide_time-=dt
	if guide_time>0:return
	guide_time=.44
	var words:=PackedStringArray()
	if not pinned.is_empty():
		var fee:=FortSmith.cost(pinned.cmd,pinned.id,pinned.arg,w.smith.tier(pinned.fid))
		var need:=C.missing(w,fee)
		words.append(pinned.caption+"   /   I")
		var route:=destination(p,pinned)
		if not need.is_empty() and not pinned.get("navigate",false):words.append("Need "+C.supplies(need))
		elif route.is_empty():words.append("Build "+C.NAMES[pinned.shop]+"   /   O")
		else:words.append(route)
	if ore:
		var nearest:=Vector3.ZERO
		var kind:=""
		var best:=80.*80.
		for r in w.resource_nodes.values():
			if r.amount<=0 or r.kind in ["stone","wood"]:continue
			var offset:Vector3=r.node.position-p.position
			if offset.length_squared()<best:
				nearest=offset;best=offset.length_squared();kind=r.kind
		if kind!="":
			words.append(GameData.resource_name(kind)+"   ·   "+bearing(nearest))
	locator.text="\n".join(words);locator.visible=not words.is_empty()
