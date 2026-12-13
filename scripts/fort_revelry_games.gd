extends RefCounted
## A round belongs to a particular table, never to the client that opened it.
## Players decide independently. Only face-up cards are in the public state.
const ROUND_TIME:=40.0
const SUITS:=["♥","♠","♦","♣"]
const RANKS:=["A","2","3","4","5","6","7","8","9","10","J","Q","K"]
const TITLES:={"cards":"Crown Twenty-One","dice":"Cinder Dice"}
var tables:Dictionary={}
var decks:Dictionary={}
var wins:Dictionary={}
var sequence:=0
var rng:=RandomNumberGenerator.new()
var w:FortWorld
var next_check:=0.

func _init(world:FortWorld)->void:
	w=world
	rng.randomize()

func serial()->int:
	sequence+=1
	return sequence

static func _seat(name:String)->Dictionary:
	return {"name":name,"hand":[],"score":0,"done":false,"bust":false,"guard":false,"token":0}

static func card(face:int)->String:
	return RANKS[face%13]+SUITS[floori(float(face)/13)]

static func _total(hand:Array)->int:
	var sum:=0
	var ace:=false
	for face:int in hand:
		var pip:=mini(10,face%13+1)
		sum+=pip
		if pip==1:ace=true
	return sum+10 if ace and sum<=11 else sum

func _draw(fid:int,s:Dictionary)->void:
	var t:Dictionary=tables[fid]
	if s.done:return
	s.token=serial()
	if t.kind=="cards":
		if decks[fid].is_empty():
			s.done=true
			return
		s.hand.append(decks[fid].pop_back())
		s.score=_total(s.hand)
		s.done=s.score>=21
		s.bust=s.score>21
	else:
		var roll:=rng.randi_range(1,6)
		s.hand.append(roll)
		if roll==1:
			s.bust=not s.guard
			s.guard=false
		else:
			if roll==6:s.guard=true
			s.score+=roll
		s.done=s.bust or s.hand.size()>=6
	t.last=s.hand.back()
	t.move=s.token

func _start(fid:int)->void:
	var t:Dictionary=tables[fid]
	t.stage="play"
	t.until=w.clock+ROUND_TIME
	if t.kind=="cards":
		var deck:=range(52)
		for i in range(deck.size()-1,0,-1):
			var j:=rng.randi_range(0,i)
			var face:int=deck[i]
			deck[i]=deck[j]
			deck[j]=face
		decks[fid]=deck
		_draw(fid,t.house)
		for pass_number in 2:
			for s in t.seats.values():_draw(fid,s)
	else:
		# Open on a blank score, so nobody loses without making a choice.
		for s in t.seats.values():s.token=serial()
	_settle(fid)

func _settle(fid:int)->void:
	var t:Dictionary=tables[fid]
	if t.stage!="play":return
	for s in t.seats.values():
		if not s.done:return
	var house:Dictionary=t.house
	while not house.done and house.score < (17 if t.kind=="cards" else (17 if house.guard else 12)):
		_draw(fid,house)
	house.done=true
	decks.erase(fid)
	t.stage="result"
	t.until=w.clock+60.
	var best:int=0 if house.bust else house.score
	var winners:Array=[]
	for id in t.seats:
		var s:Dictionary=t.seats[id]
		if s.bust or s.score<=0 or s.score<best:continue
		if s.score>best:
			winners.clear()
			best=s.score
		winners.append(id)
	var tied:bool=not house.bust and best==house.score
	if winners.is_empty():
		t.result="Everyone burned!" if house.bust else "The house wins"
	elif tied:
		t.result="Draw with the house"
	else:
		for id in winners:wins[id]=int(wins.get(id,0))+1
		t.result="%s wins!"%t.seats[winners.front()].name if winners.size()==1 else "%d players share the crown!"%winners.size()

func _seated(id:int)->bool:
	for t in tables.values():
		if t.stage!="result" and t.seats.has(id):return true
	return false

func _leave(fid:int,id:int)->void:
	var t:Dictionary=tables[fid]
	t.seats.erase(id)
	if t.seats.is_empty():
		remove(fid)
		return
	if t.leader==id:t.leader=t.seats.keys()[0]
	_settle(fid)

func remove(fid:int)->void:
	decks.erase(fid)
	tables.erase(fid)

func act(id:int,fid:int,cmd:String,arg:int)->bool:
	var t:Dictionary=tables.get(fid,{})
	if TITLES.has(cmd):
		if not t.is_empty() and t.stage!="result":return false
		if _seated(id):return false
		t={"kind":cmd,"leader":id,"stage":"wait","seats":{},"house":_seat("House"),
			"token":serial(),"until":w.clock+60.,"move":0,"last":-1}
		tables[fid]=t
		t.seats[id]=_seat(w.players[id].display_name.left(14))
		if w.players.size()==1:_start(fid)
		return true
	if t.is_empty() or t.stage=="result":return false
	if cmd=="join" and t.stage=="wait" and not _seated(id) and arg==t.token:
		t.seats[id]=_seat(w.players[id].display_name.left(14))
		return true
	if not t.seats.has(id):return false
	if cmd=="leave" and arg==t.token:
		_leave(fid,id)
		return true
	if t.stage=="wait" and cmd=="start" and t.leader==id and arg==t.token:
		_start(fid)
		return true
	var s:Dictionary=t.seats[id]
	if t.stage!="play" or s.done or arg!=s.token or w.clock>=t.until:return false
	match cmd:
		"draw":_draw(fid,s)
		"bank":
			if s.hand.is_empty():return false
			s.done=true
		_:return false
	_settle(fid)
	return true

func tick(items:Dictionary)->bool:
	if w.clock<next_check:return false
	next_check=w.clock+.25
	var changed:=false
	for id in wins.keys():
		if not w.players.has(id):
			wins.erase(id)
			changed=true
	for fid in tables.keys():
		var t:Dictionary=tables[fid]
		if not items.has(fid) or (w.clock>=t.until and t.stage!="play"):
			remove(fid)
			changed=true
			continue
		if t.stage=="result":continue
		for id in t.seats.keys():
			var p:FortPlayer=w.players.get(id)
			if not p or p.health<=0 or p.position.distance_squared_to(items[fid].pos)>3.8*3.8:
				_leave(fid,id)
				changed=true
				if t.stage=="result":break
		if tables.has(fid) and w.clock>=t.until and t.stage=="play":
			for s in t.seats.values():s.done=true
			_settle(fid)
			changed=true
	return changed

static func _faces(s:Dictionary,cards:bool)->String:
	var tiles:=PackedStringArray()
	for face:int in s.hand:tiles.append(card(face) if cards else str(face))
	return "  ".join(tiles) if not tiles.is_empty() else "—"

static func _value(s:Dictionary)->String:
	if s.bust:return "Bust"
	return str(s.score)+(" + ward" if s.guard and not s.done else "")

static func _choose()->Array:
	return [{"label":"Cinder Dice","cmd":"dice","hint":"Bank before a 1 burns your score."},
		{"label":"Crown Twenty-One","cmd":"cards","hint":"Draw or stand. Stay at or below 21."}]

func menu(id:int,fid:int,server_time:float)->Dictionary:
	var t:Dictionary=tables.get(fid,{})
	if t.is_empty():
		var body:="Challenge the house or gather friends at this table.\nHighest unbroken score wins. No coins at stake.\nCrowns won this session   ·   %d"%int(wins.get(id,0))
		if _seated(id):
			return {"title":"Games table","body":"You already have a seat at another table.","buttons":[]}
		return {"title":"Games table","body":body,"buttons":_choose()}
	var cards:bool=t.kind=="cards"
	var rules:="Aim for 21. Aces count 1 or 11. House stands on 17." if cards else "Six rolls. A 1 burns you. A 6 guards against one 1."
	var left:=maxi(0,ceili(t.until-server_time))
	var seat:Dictionary=t.seats.get(id,{})
	var names:=PackedStringArray()
	var top:Dictionary={}
	var waiting:=0
	for peer in t.seats:
		var s:Dictionary=t.seats[peer]
		names.append(s.name.left(9))
		if not s.done:waiting+=1
		if peer!=id and not s.bust and (top.is_empty() or s.score>top.score):top=s
	var buttons:Array=[]
	var lines:=PackedStringArray()
	var title:String=TITLES[t.kind]
	var leave:={"label":"Leave table","cmd":"leave","arg":t.token,"close":true}
	if t.stage=="wait":
		lines.append(rules)
		lines.append("Invite your crew   ·   %d / 8 seated   ·   %ds"%[names.size(),left])
		lines.append("    ".join(names.slice(0,4)))
		if names.size()>4:lines.append("    ".join(names.slice(4)))
		if seat.is_empty():
			buttons.append({"label":"Take a seat","cmd":"join","arg":t.token,"disabled":_seated(id)})
		else:
			if t.leader==id:buttons.append({"label":"Deal cards" if cards else "Begin round","cmd":"start","arg":t.token})
			else:buttons.append({"label":"Waiting for "+str(t.seats[t.leader].name),"cmd":"start","disabled":true})
			buttons.append(leave)
	elif t.stage=="result":
		lines.append(t.result+"   ·   Your crowns  %d"%int(wins.get(id,0)))
		if not seat.is_empty():lines.append("You     %s    ·    %s"%[_faces(seat,cards),_value(seat)])
		lines.append("House     %s    ·    %s"%[_faces(t.house,cards),_value(t.house)])
		if not top.is_empty():lines.append("%s     %s    ·    %s"%[top.name,_faces(top,cards),_value(top)])
		buttons=_choose()
	else:
		lines.append(rules)
		if not seat.is_empty():
			lines.append("You     %s    ·    %s"%[_faces(seat,cards),_value(seat)])
			if not seat.done:
				buttons.append({"label":"Draw card" if cards else "Roll   %d / 6"%(seat.hand.size()+1),"cmd":"draw","arg":seat.token})
				buttons.append({"label":"Stand" if cards else "Bank %d"%seat.score,"cmd":"bank","arg":seat.token,"disabled":seat.hand.is_empty()})
			buttons.append(leave)
		else:lines.append("Spectating   ·   Join the next round")
		var line:="House shows "+_faces(t.house,true) if cards else "House rolls last"
		if not top.is_empty():line+="   ·   %s has %d"%[top.name,top.score]
		lines.append(line)
		lines.append("%d still playing   ·   %ds until all scores lock"%[waiting,left])
	return {"title":title,"body":"\n".join(lines),"buttons":buttons}
