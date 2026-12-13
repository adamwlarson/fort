extends RefCounted
## Social poses, live music and tavern rounds last for this session only.
## The server owns all choices and deck order. Every peer draws its own props.
const Games:=preload("res://scripts/fort_revelry_games.gd")
const Band:=preload("res://scripts/fort_revelry_band.gd")
const Pose:=preload("res://scripts/fort_revelry_pose.gd")
const Props:=preload("res://scripts/fort_revelry_props.gd")
const VOICES:=["lute","drum","bell"]
const BRIEF:={"toast":3.,"wave":2.55,"bow":2.55,"cheer":2.45}
const GESTURES:=["dance","step","wave","toast","bow","cheer","sit"]
const TITLES:=["Highland jig","Heel & toe","Wave","Raise a mug","Bow","Cheer","Sit down"]
var w:FortWorld
var games:Games
var poses:Dictionary={}
var rigs:Dictionary={}
var strikes:Dictionary={}
var markers:Dictionary={}
var offset:=0.
var last_step:=-1

func _init(world:FortWorld)->void:
	w=world
	games=Games.new(w)
	Band.warm(world)

func state()->Dictionary:
	return {"time":w.clock,"poses":poses.duplicate(true),"tables":games.tables.duplicate(true),"wins":games.wins.duplicate()}

func receive(data:Dictionary)->void:
	offset=float(data.get("time",w.clock))-w.clock
	poses=data.get("poses",{}).duplicate(true)
	games.tables=data.get("tables",{}).duplicate(true)
	games.wins=data.get("wins",{}).duplicate()
	_table_art()

func instrument(id:int)->int:
	return VOICES.find(poses.get(id,{}).get("mood",""))

func _taken(fid:int,id:int)->bool:
	for peer in poses:
		if peer!=id and poses[peer].fid==fid:return true
	return false

func action(id:int,fid:int,cmd:String,arg:int)->void:
	var p:FortPlayer=w.players.get(id)
	if not p or p.health<=0 or p.mounted_ballista>=0:return
	var kind:String=w.home.items.get(fid,{}).get("kind","")
	if fid and not w.home.in_reach(p,fid):return
	if cmd=="stop":
		if poses.erase(id):w.home.social_changed()
		return
	if w.home.life.fishing(id):
		w.personal(id,"Reel in your line before joining the party.")
		return
	if p.travel_mode!=0:
		w.personal(id,"Dismount to join the festivities.")
		return
	if kind=="Games":
		if games.act(id,fid,cmd,arg):
			_table_art()
			w.home.social_changed()
		return
	if cmd in ["instrument","song","note"]:
		if fid!=0 and kind!="Lute":return
		if cmd=="note":
			var voice:=instrument(id)
			if voice<0 or arg<0 or arg>7:return
			if poses[id].song:
				poses[id].song=false
				w.home.social_changed()
			w.broadcast("recv_revelry",[id,VOICES[voice],arg])
			return
		if cmd=="song":
			if instrument(id)<0:return
			poses[id].song=not poses[id].song
			w.home.social_changed()
			return
		if arg<0 or arg>=VOICES.size():return
		cmd=VOICES[arg]
		# The stand lends an instrument. A band can gather anywhere.
		fid=0
	elif cmd=="rest":
		if kind!="Bed" or p.class_id!=w.home.items[fid].slot:return
	elif cmd in GESTURES:
		if fid and not (kind=="Chair" and cmd=="sit" or kind=="Table" and cmd in ["toast","cheer","bow"]):return
	else:return
	if cmd in ["sit","rest"] and fid and _taken(fid,id):
		w.personal(id,"That spot is taken.")
		return
	poses[id]={"fid":fid,"mood":cmd,"start":w.clock,"pos":p.position,"song":false}
	if cmd=="rest" and not w.is_night and w._allow(id,"nap",45.):
		w._set_health(id,minf(p.max_health,p.health+30.))
	w.home.social_changed()

func event(id:int,cmd:String,arg:int)->void:
	var p:FortPlayer=w.players.get(id)
	var voice:=VOICES.find(cmd)
	if not p or voice<0 or arg<0 or arg>=8:return
	strikes[id]={"at":w.clock,"note":arg}
	Band.play(w,p,voice,arg)

func removed(fid:int)->void:
	var changed:=games.tables.has(fid)
	games.remove(fid)
	for id in poses.keys():
		if poses[id].fid==fid:
			poses.erase(id)
			changed=true
	if changed:
		_table_art()
		w.home.social_changed()

func _interrupted(p:FortPlayer,row:Dictionary)->bool:
	if not p or p.health<=0. or p.mounted_ballista>=0 or p.travel_mode!=0:return true
	return p.action_time>0 or p.position.distance_squared_to(row.pos)>.38*.38 or p.velocity.length_squared()>2.25

func tick(_delta:float)->void:
	var changed:=games.tick(w.home.items)
	for id in poses.keys():
		var row:Dictionary=poses[id]
		if _interrupted(w.players.get(id),row) or (BRIEF.has(row.mood) and w.clock-row.start>=BRIEF[row.mood]):
			poses.erase(id)
			changed=true
	if changed:
		_table_art()
		w.home.social_changed()

func _table_art()->void:
	for fid in markers.keys():
		var mark:Dictionary=markers[fid]
		if games.tables.has(fid) and mark.move==games.tables[fid].move and is_instance_valid(mark.node):continue
		if is_instance_valid(mark.node):mark.node.queue_free()
		markers.erase(fid)
	for fid in games.tables:
		var row:Dictionary=games.tables[fid]
		if row.move==0 or markers.has(fid) or not w.home.items.has(fid):continue
		var prop:=Props.token(w.home.items[fid].node,row)
		markers[fid]={"move":row.move,"node":prop}
		if w.sound:w.sound.play_at("ui_click",w.home.items[fid].pos,-7.,1.3,16.)

func animate(_delta:float)->void:
	if poses.is_empty() and rigs.is_empty():return
	for id in rigs.keys():
		var rig:Pose=rigs[id]
		var p:FortPlayer=w.players.get(id)
		if not is_instance_valid(rig) or not poses.has(id) or rig.mood!=poses[id].mood or rig.chair!=(poses[id].mood=="sit" and poses[id].fid!=0) or _interrupted(p,poses[id]):
			if is_instance_valid(rig):rig.detach(p)
			rigs.erase(id)
			strikes.erase(id)
	var now:=w.clock+offset
	var step:=floori(now/Band.STEP)
	for id in poses:
		var p:FortPlayer=w.players.get(id)
		var row:Dictionary=poses[id]
		if _interrupted(p,row) or not is_instance_valid(p.dwarf_visual):continue
		if row.fid and not w.home.items.has(row.fid):continue
		if not rigs.has(id):
			var rig:=Pose.new()
			rig.attach(p,row.mood,row.mood=="sit" and row.fid!=0)
			rigs[id]=rig
		var pose:Pose=rigs[id]
		pose.anchor(p,w.home.items.get(row.fid,{}))
		pose.elapsed=maxf(0.,now-row.start)
		pose.beat=now
		pose.influence=smoothstep(.0,.2,pose.elapsed)
		if BRIEF.has(row.mood):pose.influence*=smoothstep(0.,.25,BRIEF[row.mood]-pose.elapsed)
		if row.song and step!=last_step:
			var part:Array=Band.REEL[instrument(id)]
			var note:int=part[posmod(step,part.size())]
			if note!=Band.SILENT:event(id,row.mood,note)
		if strikes.has(id):
			pose.hit=1.-smoothstep(0.,.25,w.clock-strikes[id].at)
			pose.note=strikes[id].note
	last_step=step

func menu(id:int,fid:int)->Dictionary:
	var kind:String=w.home.items.get(fid,{}).get("kind","")
	var stop:={"label":"Stand up" if poses.get(id,{}).get("mood") in ["sit","rest"] else "Finish gesture","cmd":"stop","close":true}
	match kind:
		"Games":return games.menu(id,fid,w.clock+offset)
		"Chair":
			var seat:={"label":"Take a seat","cmd":"sit","close":true,"disabled":_taken(fid,id)}
			return {"title":"Fireside chair","body":"Settle in for a while. Move to get back up.","buttons":[stop if poses.get(id,{}).get("fid")==fid else seat]}
		"Table":
			return {"title":"The long table","body":"Make a toast with the crew.","buttons":[{"label":"Raise a mug","cmd":"toast","close":true},{"label":"Cheer","cmd":"cheer","close":true}]}
	var voice:=instrument(id)
	if voice>=0 or kind=="Lute":
		var buttons:Array=[]
		for i in VOICES.size():buttons.append({"label":Band.NAMES[i],"cmd":"instrument","arg":i,"chosen":i==voice,"disabled":i==voice})
		var body:="Choose an instrument. Play with the number keys.\n1  D     2  E     3  F♯     4  G     5  A     6  B     7  C♯     8  D"
		if voice>=0:
			buttons.append({"label":"Pause the reel" if poses[id].song else "Join the reel","cmd":"song"})
			buttons.append({"label":"Put away","cmd":"stop"})
			body+="\nJoin the reel to play in time. A key takes over your part.\nClose with O and keep playing. Move to put it away."
		return {"title":Band.NAMES[voice] if voice>=0 else "Minstrels’ corner","body":body,"buttons":buttons}
	var buttons:Array=[]
	for i in GESTURES.size():buttons.append({"label":TITLES[i],"cmd":GESTURES[i],"close":true})
	buttons.append({"label":"Play music","cmd":"instrument","arg":0})
	if poses.has(id):buttons.append(stop)
	return {"title":"By the hearth","body":"Move to finish a gesture. Dancing dwarves share a beat.\nPlay a tune or join the band with a portable instrument.","buttons":buttons}
