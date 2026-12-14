extends Node
## Reliable, host-owned kingdom ledger. Only this ledger survives a save.
## Timed train rides, view state and conversations are local to the session.
const B:=preload("res://scripts/fort_kingdom_book.gd")
const C:=preload("res://scripts/fort_patterns.gd")
const Display:=preload("res://scripts/fort_kingdom_scene.gd")
const Charter:=preload("res://scripts/fort_kingdom_ui.gd")
const ORE:=["copper","iron","crystal","copper","mithril","aether"]
const RIDE:=8.
var w:FortWorld
var art:=Display.new()
var ui:=Charter.new()
var s:=B.blank()
var visits:Dictionary={}
var layout:=0
var offset:=0.
var next_work:=0.
var initialized:=false

func setup(world:FortWorld)->void:
	w=world;art.king=self;ui.king=self
	add_child(art);add_child(ui);initialized=true

func time()->float:return w.clock+offset
func state()->Dictionary:return {"ledger":s.duplicate(true),"visits":visits.duplicate(true),"time":w.clock}
func restore(data:Dictionary)->void:
	s=B.blank() if data.is_empty() else data.duplicate(true)
	layout+=1;visits.clear()
	art.refresh();ui.changed()
func receive(data:Dictionary)->void:
	if w.multiplayer.is_server() or data.is_empty() or data.ledger.rev<s.rev:return
	if s.plots.size()!=data.ledger.plots.size():layout+=1
	else:
		for i in s.plots.size():
			if s.plots[i].cell!=data.ledger.plots[i].cell:layout+=1;break
	offset=data.time-w.clock;s=data.ledger.duplicate(true);visits=data.visits.duplicate(true)
	art.refresh();ui.changed()
func sync()->void:
	s.rev+=1
	art.refresh();ui.changed()
	if w.players.size()>1:w.broadcast("recv_kingdom",[state()])
func inside(id:int)->bool:return visits.has(id)
func local()->bool:return initialized and inside(multiplayer.get_unique_id())
func underway(id:int)->bool:return inside(id) and not visits[id].landed
func send(cmd:String,arg:=0,cell:=Vector2i.ZERO,face:=0,style:=0)->void:
	w.request_action("kingdom",{"cmd":cmd,"arg":arg,"cell":cell,"face":face,"style":style,"rev":s.rev})

func index(k:int,complete:=false)->int:
	for i in s.plots.size():
		if s.plots[i].k==k and (not complete or s.plots[i].step==3):return i
	return -1
func has(k:int)->bool:return index(k,true)>=0
func owns(i:int)->bool:
	if i<3:return w.vaults.ledger.wins[i]>0
	if i==4:return w.vaults.deep.bank.clears>0
	for bits:int in w.vaults.deep.bank.gear.values():
		if bits&2:return true
	return false
func dye(i:int)->bool:
	if i==0:return true
	if i==1:return w.roads.level(6)>=1 or w.hearth_level>=2
	return bool(s.honors&(1<<(i-2)))
func lava()->bool:return has(2) and bool(s.honors&16)
func beds()->int:
	var n:=0
	for site in s.plots:
		if site.step==3:n+=2 if site.k==0 else (4 if site.k==1 else 0)
	return n
func vacancy()->int:
	for i in s.plots.size():
		var a:Dictionary=s.plots[i]
		if a.k in [0,1] and a.step==3 and s.people.values().count(i)<(2 if a.k==0 else 4):return i
	return -1

func lock(k:int)->String:
	if k!=0 and not has(0):return "Finish the Great Hall first"
	if B.LEVEL[k]>w.hearth_level:return "Requires Hearth %d"%B.LEVEL[k]
	if k==10 and not has(9):return "Restore the railway first"
	if k==11 and not has(10):return "Reopen Deepstone Mine first"
	if k>=10 and not s.people.has(0):return "Recruit Bryn first"
	if k not in [1,4,6,7] and index(k)>=0:return "Already chartered"
	if s.plots.size()>=B.MAX_LOTS-2+int(index(10)>=0)+int(index(11)>=0) and k<10:return "All charters in use"
	return ""
func covers(pos:Vector3,margin:float)->bool:
	if absf(pos.y)>28.:return false
	for site in s.plots:
		if site.k>=10:continue
		var delta:=pos-B.at(site)
		if absf(delta.x)<8.5+margin and absf(delta.z)<8.5+margin:return true
	return false

func target(cell:Vector2i)->Dictionary:return {"x":cell.x,"z":cell.y,"floor":0}
func legal(cell:Vector2i,k:int)->String:
	if k>=10:return "" if cell==B.INSIDE[k-10] else "Use the underground charter"
	if cell==Vector2i.ZERO or Vector2(cell).length()>38.:return "Outside the plots"
	var q:=B.q(cell)
	if q.length()+7.>w.build_radius():return "Upgrade the Hearth with U"
	if covers(q,0.) or w.castle.rooms.has(FortCastle.key(cell.x,cell.y,0)):return "Occupied land"
	if w.vaults.obstructs(q,10.7):return "Keep the dungeon gate clear"
	if w.hearth_level>=2 and w.expedition.terrain_enabled and FortTerrain.reserved(q,w.expedition.seed_value,11.):return "Keep the mountain clear"
	for site in FortProgression.SITES:
		if FortGround.flat(q,site.pos)<20.:return "Keep the village or camp clear"
	for key in w.pieces.pieces:
		var d:=FortPieces.place(key)-q
		if absf(d.x)<11. and absf(d.z)<11.:return "A building is here"
	for item in w.home.items.values():
		if FortGround.flat(q,item.pos)<14.:return "Move the furnishings first"
	for defense in w.defenses.values():
		if FortGround.flat(q,defense.node.position)<14.:return "A defense is here"
	for obstacle in w.scenery_keepouts:
		if not obstacle.get("clearable",false) and FortCastleClearance.scenery_overlap(target(cell),obstacle):return "Keep landmarks clear"
	return ""

func available(k:int)->Array:
	var list:=[]
	if k>=10:return [B.INSIDE[k-10]]
	var radius:=mini(38,floori(w.build_radius()/20.))
	for ring in range(1,radius+1):
		for x in range(-ring,ring+1):
			for z in range(-ring,ring+1):
				if maxi(absi(x),absi(z))==ring and legal(Vector2i(x,z),k)=="":list.append(Vector2i(x,z))
		if list.size()>=36:break
	return list

func credit(items:Dictionary)->void:
	for key in items:w.shared[key]=int(w.shared.get(key,0))+items[key]
	if items.has("crystal"):w.credit_crystals(items.crystal)
func spend(id:int,items:Dictionary)->bool:
	var lack:=C.missing(w,items)
	if not lack.is_empty():w.personal(id,"Missing   ·   "+C.supplies(lack));return false
	for key in items:w.shared[key]-=items[key]
	return true
func claim(id:int,k:int,cell:Vector2i,face:int,style:int)->void:
	var why:=lock(k)
	if why=="":why=legal(cell,k)
	if why!="":w.personal(id,why);return
	if not clear_lot(id,k,cell):return
	var site:={"k":k,"cell":cell,"step":0,"paid":{},"labor":0,"face":face,"style":style}
	s.plots.append(site);layout+=1
	deposit(site)
	w.broadcast("recv_notice",["Chartered   ·   "+B.NAME[k]+"   /   Hold E at the gold sign to help"])
	sync()

func clear_lot(id:int,k:int,cell:Vector2i)->bool:
	if k<10:
		var info:=FortCastleClearance.inspect(w.castle,target(cell))
		if not info.defenses.is_empty():w.personal(id,"Another defense occupies this plot");return false
		# Chartering never removes a defense or any player-made piece.
		FortCastleClearance.apply(w.castle,info)
		w.castle.revision+=1;w.broadcast("recv_castle",[w.castle.state()])
	return true

func clear_workers(site:Dictionary)->void:
	# A crew member can stand inside the scaffolding when the last strike lands.
	for p:FortPlayer in w.players.values():
		var d:=p.position-B.at(site)
		if absf(d.x)<7.4 and absf(d.z)<7.4 and absf(d.y)<13.:
			w.broadcast("recv_teleport",[p.peer_id,B.pole(site)+Vector3.UP*.18])

func deposit(site:Dictionary)->bool:
	var changed:=false
	var due:=B.missing(site)
	for key in due:
		var n:=mini(due[key],w.shared.get(key,0))
		if n>0:
			w.shared[key]-=n;site.paid[key]=int(site.paid.get(key,0))+n;changed=true
	return changed
func work(site:Dictionary,id:int,points:int)->bool:
	if site.step>=3:return false
	var paid:bool=id>0 and deposit(site)
	var due:=B.missing(site)
	if not due.is_empty():
		if id>0:w.personal(id,"Deposit   ·   "+C.supplies(due))
		return paid
	site.labor+=points
	if site.labor>=B.need(site.k):
		site.step+=1;site.paid={};site.labor=0
		w.broadcast("recv_fx",[B.pole(site)+Vector3.UP*2.,FortInterface.GOLD,B.PHASE[site.step],"reign_crown" if site.step==3 else "build_done"])
		if site.step==3:
			clear_workers(site)
			w.broadcast("recv_notice",[B.NAME[site.k]+" completed   ·   "+B.PERKS[site.k]])
			for peer in w.players:FortStats.award(w,peer,20 if site.k<8 else 85)
			if site.k==0:s.people[0]=s.plots.find(site)
	return true

func deal()->Array:return B.DEAL[(int(w.expedition.seed_value)+s.day)%B.DEAL.size()]
func hire_reason(i:int)->String:
	if s.people.has(i):return "Already at home"
	if not has(B.SHOP[i]):return "Needs "+B.NAME[B.SHOP[i]]
	if vacancy()<0:return "Build homes for more beds"
	return ""
func daily()->Dictionary:
	var result:={}
	for id in s.people:
		for k in B.PAY[id]:result[k]=int(result.get(k,0))+B.PAY[id][k]
	if has(5):result.gold=int(result.get("gold",0))+s.people.size()
	if has(6):result.resin=int(result.get("resin",0))+3
	if has(11):result.aether=int(result.get("aether",0))+2
	for j in 5:
		if s.honors&(1<<j):
			for k in B.SUPPLY[j]:result[k]=int(result.get(k,0))+B.SUPPLY[j][k]
	return result
func dawn()->void:
	if s.plots.is_empty():return
	s.day+=1;s.trade=0;s.seams=0
	credit(daily());sync()

func action(id:int,data:Dictionary)->void:
	if not w.multiplayer.is_server() or w.ended or not w.players.has(id) or w.vaults.inside(id):return
	if not data.get("cmd") is String or not data.get("arg") is int or not data.get("rev") is int:return
	var cmd:String=data.cmd
	var n:int=data.arg
	var p:FortPlayer=w.players[id]
	if cmd=="return" and inside(id):depart(id);return
	if not w._allow(id,"kingdom",.14):return
	if data.rev!=s.rev:
		w.personal(id,"The kingdom has changed. Check the new totals and try again.");return
	if p.health<=0 or w.is_night or p.mounted_ballista>=0:return
	if underway(id) or n<0:return
	match cmd:
		"plan":
			if n>=B.KINDS.size() or not data.get("face") is int or data.face not in [0,1,2,3]:return
			if not data.get("cell") is Vector2i or not data.get("style") is int or data.style<0 or data.style>=B.PAINT.size() or not dye(data.style):return
			claim(id,n,data.cell,data.face,data.style);return
		"move":
			if n>=s.plots.size() or not data.get("cell") is Vector2i or not data.get("face") is int or data.face not in [0,1,2,3]:return
			var site:Dictionary=s.plots[n]
			if site.k>=10 or (site.k==9 and not visits.is_empty()):return
			var why:=legal(data.cell,site.k)
			if why!="":w.personal(id,why);return
			if not clear_lot(id,site.k,data.cell):return
			site.cell=data.cell;site.face=data.face;layout+=1
			if site.step==3:clear_workers(site)
		"fund":
			if n>=s.plots.size() or s.plots[n].step==3:return
			if not deposit(s.plots[n]):w.personal(id,"No more supplies available for this stage");return
		"hire":
			if n>=B.NAMES.size() or hire_reason(n)!="" or not spend(id,B.bill(n)):return
			s.people[n]=vacancy()
			w.broadcast("recv_fx",[B.pole(s.plots[s.people[n]])+Vector3.UP,FortInterface.GOLD,B.NAMES[n],"reign_welcome"])
			w.broadcast("recv_notice",[B.NAMES[n]+" joins the kingdom   ·   "+B.JOB[n]])
		"honor":
			if n>=5 or not has(0) or not owns(n) or s.honors&(1<<n):return
			s.honors|=1<<n
			w.broadcast("recv_fx",[B.at(s.plots[index(0)])+Vector3.UP*3.,FortInterface.GOLD,B.PAINT[n+2],"reign_crown"])
			w.broadcast("recv_notice",[B.BOSS[n]+"   ·   Trophy mounted   /   "+B.PAINT[n+2]+" unlocked"])
		"finish":
			if n>=s.plots.size() or not data.get("style") is int or data.style<0 or data.style>=B.PAINT.size() or not dye(data.style):return
			s.plots[n].style=data.style
		"trade":
			if not has(3) or s.trade>=3 or not spend(id,deal()[0]):return
			s.trade+=1;credit(deal()[1]);w.personal(id,"Caravan   ·   "+C.supplies(deal()[1]))
		"armor":
			if not lava() or n>=4 or inside(id) or p.position.distance_to(B.pole(s.plots[index(2,true)]))>5.:return
			var profile:=w.smith.book(p).duplicate(true)
			var piece:=36+n
			if profile.owned.has(piece) and profile.owned[piece][0]>=3:return
			if not spend(id,armor_cost(n)):return
			if not profile.owned.has(piece):profile.owned[piece]=[1,0,0]
			else:profile.owned[piece][0]+=1
			profile.wear[n]=piece;profile.rev+=1
			w.smith.profiles[p.class_id]=profile
			w.smith.apply(p)
			w.broadcast("recv_fx",[p.position+Vector3.UP*1.8,FortInterface.GOLD,C.item_name(piece),"reign_enamel"])
			if w.players.size()>1:w.broadcast("recv_smith",[{p.class_id:profile}])
			w.personal(id,C.item_name(piece)+"   ·   Forged & equipped")
		"ride":
			if not has(9) or inside(id) or id in w.vaults.s.crew or p.position.y>150. or p.dash_time>0.:return
			if p.position.distance_to(B.pole(s.plots[index(9)]))>5.:return
			board(p);return
		_:return
	sync()

static func armor_cost(n:int)->Dictionary:return {"iron":5+2*n,"cinder":1,"gold":8+n*3}
func near(p:FortPlayer)->int:
	if p.mounted_ballista>=0:return -1
	for i in s.plots.size():
		if p.position.distance_to(B.pole(s.plots[i]))<3.65:return i
	return -1
func prompt(p:FortPlayer)->String:
	if s.plots.is_empty() or underway(p.peer_id):return ""
	var i:=near(p)
	if i>=0:
		var site:Dictionary=s.plots[i]
		if w.is_night and site.step==3:return B.NAME[site.k]+"    /    Opens at dawn"
		if site.step==3:return "E   "+B.NAME[site.k]+"    /    Y   Kingdom"
		if w.is_night:return "Construction resumes at dawn"
		return "Hold E   "+B.NAME[site.k]+"    /    "+B.PHASE[site.step]+"    %d / %d"%[site.labor,B.need(site.k)]
	if w.is_night:return ""
	if inside(p.peer_id) and vein(p)>=0:return "E   Mine "+GameData.resource_name(ORE[vein(p)])
	var citizen:int=art.nearby(p)
	if citizen==14:return "E   Visit the silk caravan"
	if citizen>=0:return "E   Speak with "+B.NAMES[citizen]
	return ""

func focus(p:FortPlayer)->bool:
	if w.is_night or not initialized or s.plots.is_empty() or underway(p.peer_id):return false
	for ally in w.players.values():
		if ally.health<=0 and ally.position.distance_to(p.position)<2.7:return false
	var i:=near(p)
	if i>=0:
		var site:Dictionary=s.plots[i]
		if site.step<3:return false
		ui.visit(site.k);return true
	if vein(p)>=0:return false
	var citizen:int=art.nearby(p)
	if citizen>=0:
		if citizen==14:ui.open(5,0)
		else:ui.open(1,citizen)
		return true
	return false

func interact(p:FortPlayer)->bool:
	if s.plots.is_empty() or underway(p.peer_id):return false
	var i:=near(p)
	if i>=0 and s.plots[i].step<3:
		if w.is_night:return true
		var site:Dictionary=s.plots[i]
		var points:=1+int(int(p.boons.get("work",0))>=12)
		if work(site,p.peer_id,points):
			w.broadcast("recv_action",[p.peer_id,"repair"])
			sync()
		return true
	var ore:=vein(p)
	if ore<0:return false
	s.seams|=1<<ore
	credit({ORE[ore]:3})
	w.broadcast("recv_fx",[p.position+Vector3.UP,FortInterface.JADE,"+3 "+GameData.resource_name(ORE[ore]),"crystal"])
	sync();return true

func tick(dt:float)->void:
	if not initialized or w.ended:return
	if w.multiplayer.is_server():
		for id in visits.keys():
			if w.is_night:depart(id)
			elif not visits[id].landed and time()>=visits[id].arrival:
				visits[id].landed=true
				w.broadcast("recv_teleport",[id,B.MINE+Vector3(0,.13,9.)]);sync()
		if not w.is_night and time()>=next_work:
			next_work=time()+4.
			var active:=0
			for helper in [0,5,12]:
				if s.people.has(helper):active+=2 if helper==12 else 1
			if active:
				for site in s.plots:
					if site.step<3 and B.missing(site).is_empty():
						work(site,0,active);sync();break
	art.animate(dt)

func board(p:FortPlayer)->void:
	var id:=p.peer_id
	visits[id]={"pos":p.position,"mode":p.travel_mode,"yaw":p.look_yaw,"pitch":p.look_pitch,"arrival":time()+RIDE,"landed":false}
	p.set_travel_mode(0)
	w.broadcast("recv_teleport",[id,B.MINE+Vector3(0,.99,18.)])
	sync()

func checkpoint(p:FortPlayer,data:Dictionary)->void:
	if not inside(p.peer_id):return
	var back:Dictionary=visits[p.peer_id]
	data.position=back.pos;data.travel_mode=back.mode;data.look_yaw=back.yaw;data.look_pitch=back.pitch

func depart(id:int,disconnected:=false)->void:
	if not inside(id):return
	var back:Dictionary=visits[id]
	if not disconnected and w.players.has(id):
		w.broadcast("recv_teleport",[id,back.pos])
		w.players[id].set_travel_mode(back.mode)
	visits.erase(id);sync()

func underground_valid(id:int,pos:Vector3)->bool:
	var q:=pos-B.MINE
	return inside(id) and visits[id].landed and absf(q.x)<=29.1 and absf(q.z)<=19.1 and q.y>=-.2 and q.y<5.

func constrain(p:FortPlayer)->void:
	var q:=p.position-B.MINE
	p.position=B.MINE+q.clamp(Vector3(-29,0,-19),Vector3(29,4.9,19))

func mineral(n:int)->Vector3:return B.MINE+Vector3(12.*(n%3-1)+(3. if n==4 else 0.),.41,-11. if n<3 else 13.)
func vein(p:FortPlayer)->int:
	if not has(10) or not inside(p.peer_id) or underway(p.peer_id):return -1
	for n in (6 if has(11) else 3):
		if not (s.seams&(1<<n)) and p.position.distance_to(mineral(n))<3.:return n
	return -1

func controls(event:InputEvent)->bool:
	var code:int=event.physical_keycode if event is InputEventKey and event.pressed and not event.echo else 0
	if ui.panel.visible:
		if code in [KEY_ESCAPE,KEY_Y]:ui.back()
		elif code==KEY_ENTER:ui.activate()
		elif code==KEY_R:ui.rotate_site()
		elif code==KEY_T:ui.change_style()
		return true
	if w.menu_open:return local()
	if w.vaults.local() or w.is_night:return false
	if code==KEY_Y and not w.local_build_mode and w.hud.house.tool.kind=="":
		if local():ui.open(2,2 if not has(10) else 3)
		else:ui.open()
		return true
	if not local():return false
	if code==KEY_ESCAPE:send("return");return true
	if underway(multiplayer.get_unique_id()):return true
	if event is InputEventMouseMotion or event.is_action_pressed("jump") or event.is_action_pressed("interact"):return false
	return event is InputEventKey or event is InputEventMouseButton
