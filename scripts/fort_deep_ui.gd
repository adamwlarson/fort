extends RefCounted
## Drawn in the same 1280 x 720 coordinate space as the field guide.
const D:=preload("res://scripts/fort_deep_book.gd")
const B:=preload("res://scripts/fort_vault_book.gd")
const U:=preload("res://scripts/fort_interface.gd")
const Roads:=preload("res://scripts/fort_roads.gd")
var charm:=1

static func view_index(chosen:int)->int:return [5,3,4][chosen]

func pick(ui,i:int)->void:
	var v:FortVaults=ui.v
	charm=i
	ui.model=v.theatre.boss(view_index(i));ui.view.add_child(ui.model)
	var cam:Camera3D=ui.view.get_camera_3d()
	cam.size=[5.45,14.78,17.65][i]
	cam.position=Vector3(0,6.16,21);cam.look_at(Vector3.UP*(1.25 if i==0 else 4.96))
	var tint:=Color(D.TINT[3 if i==2 else 0])
	ui.stage.material.set_shader_parameter("glow",tint)
	ui.title.text="Gilded Warden" if i==0 else D.RAID[3 if i==2 else 1]
	ui.subtitle.text=["HIDDEN VAULTS","THE CITY WITHOUT BELLS","THE RED FOUNDRY"][i]
	ui.subtitle.add_theme_color_override("font_color",tint)
	ui.details.text="Take the lift through four kingdoms. Hunt secret vaults, ride the rails and vote to bank your haul or press on."
	ui.prize.text=D.CHARMS[i];ui.bonus.text=D.TRAITS[i]
	ui.refresh()

func refresh(ui,p:FortPlayer)->void:
	var v:FortVaults=ui.v
	var s:=v.s
	var idle:bool=s.phase=="idle"
	var rally:bool=s.phase=="rally"
	var bank:=v.deep.bank
	var owned:int=bank.gear.get(p.class_id,0)
	var slot:=v.deep.worn(p)
	for j in 3:
		var source:String=["Gilded Warden","Defeat Ivara","Defeat Orrox"][j]
		ui.rows[j].text=D.CHARMS[j]+"\n"+(("Worn" if slot==j else "In your pack") if owned&(1<<j) else source)
		if ui.rows[j].get_meta("chosen",charm!=j)!=(charm==j):
			U.action(ui.rows[j],charm==j);ui.rows[j].set_meta("chosen",charm==j)
		ui.rows[j].disabled=false
	ui.wear.disabled=(owned&(1<<charm))==0 or v.running()
	ui.wear.text=("Remove charm" if slot==charm else "Wear charm") if owned&(1<<charm) else "Bank to unlock"
	ui.record.text="Banked   %d     /     Clears   %d\nBest full run   %s"%[bank.banks,bank.clears,ui.clock(bank.best) if bank.best else "—"]
	ui.line.text="FOUR REALMS    /    TWO SOVEREIGNS" if idle else ("RALLY   ·   "+ui.clock(s.until-v.elapsed) if rally else "EXPEDITION UNDERWAY")
	ui.rank.text="Depth  %d"%ui.depth
	ui.minus.disabled=not idle or ui.depth<=1
	ui.plus.disabled=not idle or ui.depth>=mini(20,bank.level+1)
	ui.names.text="Daylight   ·   1–8 dwarves\nOne charm per dwarf. Its power lasts throughout every descent."
	ui.note.text="20 chambers   /   Bank after any clear   /   40 min limit"
	ui.counter.text="Old lift   ·   "+Roads.bearing(p.position,v.deep.shaft)
	ui.action.disabled=false;ui.leave.visible=false
	var near:=v.deep.at_lift(p)
	if idle:
		if not near:ui.action.text="Stop tracking" if ui.tracking==3 else "Track the lift"
		elif v.w.is_night:ui.action.text="Return at dawn";ui.action.disabled=true
		elif not v.eligible(p):ui.action.text="Stand ready on foot";ui.action.disabled=true
		else:ui.action.text="Rally the crew"
	else:
		var names:=PackedStringArray()
		for id in s.crew:
			if v.w.players.has(id):names.append(str(v.w.players[id].display_name).left(11))
		ui.names.text="%d ready   ·   "%s.crew.size()+", ".join(names).left(86)
		ui.leave.visible=p.peer_id in s.crew and s.phase not in ["win","lost"]
		ui.leave.text="Cancel" if rally and p.peer_id==s.lead else "Leave"
		if rally:
			ui.counter.text="Join from anywhere. The leader starts the lift."
			if p.peer_id==s.lead:
				ui.action.text="Descend" if near else "Go to lift"
				ui.action.disabled=not near
			elif p.peer_id in s.crew:ui.action.text="Ready"
			else:ui.action.text="Join from here";ui.action.disabled=not v.eligible(p)
		else:
			ui.action.text="Resume"
			ui.note.text=D.REGIONS[s.zone]+"   ·   Chamber %d   ·   %d gold"%[s.index+1,s.cargo]
			ui.counter.text="Leaving forfeits your share." if ui.playing else "The crew will return after the run."
	ui.resize_action()

func map(ui,p:FortPlayer)->void:
	var v:FortVaults=ui.v
	var s:=v.s
	var canvas:Control=ui.overlay
	var mid:=Vector2(1156,125)
	var scale:=1.86 if s.open else 2.53
	canvas.draw_circle(mid,110.,Color("071425e9"))
	canvas.draw_arc(mid,108,0,TAU,72,Color(D.TINT[s.zone]),1.4,true)
	for tile:Rect2 in s.tiles:
		var pts:=PackedVector2Array()
		for corner in [tile.position,Vector2(tile.end.x,tile.position.y),tile.end,Vector2(tile.position.x,tile.end.y)]:
			pts.append(mid+corner.rotated(p.look_yaw)*scale)
		canvas.draw_colored_polygon(pts,Color("415774") if tile.size.x>14. else Color("b68754"))
	for door in s.doors.size():
		var pt:Vector2=mid+s.doors[door].rotated(p.look_yaw)*scale
		if s.room=="bells":
			ui.say(D.SHORT[door],pt.x,pt.y+6,16,Color(D.GEM[door]))
			if not D.riddle(s) and s.sequence[s.step]==door:canvas.draw_arc(pt,13.,0,TAU,21,U.GOLD,1.3,true)
		else:U.diamond(canvas,pt,5.,U.GOLD)
	if s.open:U.diamond(canvas,mid+s.map.end.rotated(p.look_yaw)*scale,6.,U.GOLD)
	if s.phase=="route" and not s.open and not (s.secrets&(1<<s.zone)):
		var near:=B.flat(p.position).distance_to(s.map.lever)<15.
		if near:U.diamond(canvas,mid+s.map.lever.rotated(p.look_yaw)*scale,4.+sin(ui.now*4.),U.GOLD)
	for foe in s.foes:
		U.diamond(canvas,mid+foe.pos.rotated(p.look_yaw)*scale,4.9,Color("ff866b"))
	for id in s.crew:
		var who:FortPlayer=v.w.players.get(id)
		if not who:continue
		var pt:=mid+B.flat(who.position).rotated(p.look_yaw)*scale
		if who==p:
			canvas.draw_colored_polygon(PackedVector2Array([pt+Vector2(0,-9),pt+Vector2(6,6),pt+Vector2(0,3),pt+Vector2(-6,6)]),Color.WHITE)
		else:canvas.draw_circle(pt,4.,U.JADE if who.health>0 else Color.TOMATO)

func loot_line(keys:int)->String:
	var a:=PackedStringArray()
	for j in 3:
		if keys&(1<<j):a.append(D.CHARMS[j])
	return "   /   ".join(a)

func hud(ui,p:FortPlayer,tint:Color)->bool:
	var v:FortVaults=ui.v
	var s:=v.s
	var t:=v.elapsed
	var pt:=B.flat(p.position)
	var top:float=27.+s.crew.size()*51.
	ui.ribbon(139,top,241,58,U.GOLD)
	ui.say("CHAMBER  %02d / 20    ·    "%(s.index+1)+ui.clock(s.until-t),139,top+22,14,U.GOLD)
	ui.say("Haul   ·   %d gold"%s.cargo,139,top+44,17,U.PAPER,true)
	if s.phase in ["win","lost"]:
		var win:bool=s.phase=="win"
		ui.ribbon(640,214,719,265,tint)
		ui.say(("The Underkingdom falls" if s.index==D.END else "Brought home safe") if win else "The deep claims its due",640,273,34,tint,true)
		if win:
			ui.say("%d gold    ·    %d crystal    ·    +%d XP each"%[s.loot.gold,s.loot.crystal,s.xp],640,320,21,U.GOLD)
			var extra:Dictionary=s.loot.duplicate();extra.erase("gold");extra.erase("crystal")
			ui.say(FortSmith.C.supplies(extra),640,353,16)
			ui.say(loot_line(s.keys),640,392,19,U.JADE,true)
		else:
			ui.say("Unbanked treasure lost   ·   %d gold"%s.cargo,640,337,21,U.GOLD)
			ui.say("Your equipment and past hauls are safe.",640,384,17)
		ui.say("Lift returns in   "+ui.clock(s.next-t),640,446,16)
		return true
	if s.phase=="boss":
		ui.radar(p)
		if t<s.notice_end:ui.say(s.message,640,124,17,U.JADE,true)
		elif s.crew.size()>1 and s.shield and not s.finale:ui.say("Split up   ·   Break two wards within 4s for healing",640,124,16,U.JADE)
		return false
	if s.phase!="rail" and s.room!="raid":map(ui,p)
	ui.ribbon(640,16,654,78,tint)
	ui.say(D.REGIONS[s.zone],640,48,27,tint,true)
	if s.phase=="rail":
		ui.say("The King’s Railway   ·   Grab the passing gold with A or D",640,77,16)
		var beat:=clampi(ceili((t-s.began-3.84)/2.5),0,4)
		var until:float=s.began+3.+beat*2.5-t
		if until>=-.84:
			var right:bool=s.rail_marks[beat]==1
			var x:=878 if right else 402
			var caught:bool=s.grab.has(beat)
			var color:Color=U.JADE if caught else (U.GOLD if until<.84 else U.MUTED)
			ui.ribbon(x,434,199,65,color)
			ui.say("+4   GOLD" if caught else ("[ D ]    RIGHT" if right else "LEFT    [ A ]"),x,465,20,color,true)
			ui.bar(x-66,476,132,5,1.-absf(until)/1.73,color)
		ui.ribbon(640,610,506,66,tint)
		ui.say("Rail gold   ·   %d / 5      /      Arrival   "%s.grab.size()+ui.clock(s.next-t),640,639,18)
		ui.bar(445,651,390,5,(t-s.began)/D.RIDE,tint)
		return true
	if s.phase=="route":
		var prompt:="Choose the next stop or bank your haul"
		if s.votes.size():prompt="Crew vote   ·   Leader breaks ties   /   "+ui.clock(s.next-t)
		elif s.room!="raid" and (s.hidden or not (s.secrets&(1<<s.zone))):
			if s.hidden:prompt="Secret secured   ·   Miner’s luck"
			elif s.open:prompt="Optional   ·   Cross the new bridge to the gold diamond"
			elif pt.distance_to(s.map.lever)<3.:prompt="[E]   Lift the loose stone"
			else:prompt="Optional   ·   Search the islands for a loose stone"
		ui.say(prompt,640,78,16)
		if t<s.notice_end:ui.say(s.message,640,123,18,U.GOLD,true)
		for i in 3:
			if i>=s.routes.size() and i!=2:continue
			var x:=640+(i-1)*(313 if s.routes.size()==2 else 163)
			var selected:bool=s.votes.get(p.peer_id,-1)==i
			var c:Color=U.JADE if selected else (U.GOLD if i==2 else (Color("ff9667") if i else tint))
			var title:String="Bank & return" if i==2 else ("King’s Railway" if s.routes[i]=="rail" else D.TITLES[s.routes[i]])
			ui.ribbon(x,584,302,85,c)
			ui.say("[%d]   "%(i+1)+title,x,619,20,c,true)
			var line:="Keep %d gold"%v.deep.gold_due() if i==2 else ("Danger   ·   Double gold" if i else "Continue")
			if i==0 and s.routes[0]=="rail":line=D.REGIONS[s.zone+1]
			if s.crew.size()>1:line+="    /    %d votes"%s.votes.values().count(i)
			ui.say(line,x,646,15)
		ui.say(loot_line(s.keys),640,697,15,U.GOLD)
		return true
	var task:String=D.TASK[s.room]
	if s.room=="bells":
		var key:int=s.sequence[s.step]
		var text:String=D.CLUES[key][(s.step/2+s.seed)%2] if D.riddle(s) else D.SEALS[key]
		task="Echo %d / %d   ·   "%[s.step+1,s.sequence.size()]+text+"   ·   [E]"
	elif s.room=="treasure":task+="   ·   E   /   %d left"%s.doors.size()
	else:task+="    /    %d left"%s.foes.size()
	ui.say(task,640,77,16)
	if t<s.notice_end:ui.say(s.message,640,124,18,U.GOLD,true)
	return false
