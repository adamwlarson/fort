extends Node
## Host simulation for the Underkingdom. FortVaults owns membership, entry
## checkpoints and combat. Only the bank and the lift site survive a save.
const D:=preload("res://scripts/fort_deep_book.gd")
const B:=preload("res://scripts/fort_vault_book.gd")
var v:FortVaults
var s:Dictionary:
	get:return v.s
var w:FortWorld:
	get:return v.w
var t:float:
	get:return v.elapsed
var bank:=D.blank()
var shaft:=Vector3.INF
var strikes:Dictionary={}
var catches:Dictionary={}
var rescued:Dictionary={}
var ward_by:=-1
var ward_at:=-10.

func active()->bool:return s.get("deep",false)
func worn(p:FortPlayer)->int:return bank.worn.get(p.class_id,-1)
func at_lift(p:FortPlayer)->bool:return p.position.distance_to(shaft)<4.9

func rally(id:int,rank:int)->void:
	if not at_lift(w.players[id]) or rank<1 or rank>mini(20,bank.level+1):return
	v.elapsed=0.
	v.s={"deep":true,"phase":"rally","run":s.run+1,"gate":1,"crew":[id],"lead":id,"depth":rank,"until":48.}
	w.broadcast("recv_notice",["%s calls for an expedition   ·   The Underkingdom   /   L to join"%w.players[id].display_name])
	v.sync()

func begin()->void:
	v.rng.seed=int(w.expedition.seed_value)+s.run*1367+bank.banks*65537+int(Time.get_ticks_usec()%65521)
	s.merge({"cargo":0,"keys":0,"zone":0,"room":"","seed":0,"step":0,"hard":false,"votes":{},"routes":[],"doors":[],"broken":[],"fall":[],"open":false,"cleared":false,"hidden":false,"map":{},"tiles":[],"rail_marks":[],"grab":{},"until":2400.,"message":"","notice_end":0.,"stage":0,"secrets":0},true)
	strikes.clear();rescued.clear()
	ride()

func reset()->void:
	v.sequence=0;v.combo=0;v.cannon.clear()
	s.cast="";s.foes=[];s.hazards=[];s.impact=[];s.burst=-10.;s.next=t+3.4
	s.center=Vector2.ZERO;s.yaw=0.;s.life=0.;s.max=0.;s.mercy=0.
	s.shield=false;s.united=false;s.finale=false;s.breaks=0;s.broken=[];s.fall=[]
	s.votes={};s.message="";s.stage+=1;s.step=0;s.cleared=false;s.hidden=false
	s.open=false;s.doors=[];s.map={};s.tiles=[];s.seed=v.rng.randi()
	s.reveal=false;s.duet=false;ward_by=-1
	s.zone=s.index/5;s.gate=[1,0,2,0][s.zone]
	for id in s.crew:
		var p:FortPlayer=w.players[id]
		p.vault_dash=0.
		w.revive_progress.erase(id)
		w._set_health(id,maxf(p.health+p.max_health*.32,p.max_health*.55))
		p.invulnerable=1.6

func place(train:=false)->void:
	for n in s.crew.size():
		var pt:Vector3=B.ORIGIN+D.seat(n)
		if not train:
			var start:Vector2=D.FIRST if s.room=="raid" else D.SPAWN
			pt=B.at(start+Vector2((n%4-(mini(4,s.crew.size())-1)*.5)*2.18,2.26*(n/4)),.08)
		w.broadcast("recv_teleport",[s.crew[n],pt,false])

func ride()->void:
	reset()
	s.phase="rail";s.room="rail";s.began=t;s.next=t+D.RIDE;s.rail_marks=[];s.grab={}
	catches.clear()
	for j in 5:s.rail_marks.append(v.rng.randi_range(0,1))
	v.sync();place(true)

func enter(kind:String,danger:bool)->void:
	reset()
	s.room=kind;s.hard=danger;s.phase="trial";s.began=t
	if kind=="raid":
		s.phase="boss";s.center=Vector2(0,-3.)
		s.max=roundf((5400. if s.zone==1 else 8900.)*(1.+.60*(s.party_size-1))*(1.+.19*(s.depth-1)))
		s.life=s.max;s.mercy=t+3.55;s.next=t+4.2
		for id in s.crew:w._set_health(id,w.players[id].max_health)
	else:
		s.map=D.layout(s.seed);s.tiles=D.ground(s.map,false)
		var spots:Array=s.map.spots
		s.sequence=[]
		match kind:
			"bells":
				s.doors=spots.slice(0,4)
				for i in 6+s.zone+int(danger):
					var n:=v.rng.randi_range(0,3)
					if i and n==s.sequence.back():n=(n+1)%4
					s.sequence.append(n)
			"treasure":s.doors=spots.slice(0,6)
			_:wave()
	v.sync();place()

func wave()->void:
	var scale:float=(1.+.21*(s.depth-1))*(1.+.42*(s.party_size-1))*(1.+.14*s.zone)*(1.35 if s.hard else 1.)
	var spots:Array=s.map.spots
	var count:int=mini(spots.size(),4+s.zone/2+int(s.hard))
	match s.room:
		"keeper","cache":
			var spot:Vector2=s.map.end if s.hidden else spots[0]
			s.foes.append(v.enemy("keeper",spot,roundf((1150.+s.zone*340.)*scale)))
		"hunt":
			for j in count:s.foes.append(v.enemy("brood",spots[(j+s.step)%spots.size()],roundf(165.*scale)))
		"wards":
			for j in count:s.foes.append(v.enemy("ward",spots[(j+s.step)%spots.size()],roundf(172.*scale)))

func hint(msg:String)->void:
	s.message=msg;s.notice_end=t+2.45

func interact(id:int)->void:
	if s.phase not in ["trial","route"] or not v.inside(id) or w.players[id].health<=0:return
	var q:=B.flat(w.players[id].position)
	if s.phase=="route":
		if s.room=="raid" or s.open or not s.votes.is_empty() or s.secrets&(1<<s.zone):return
		if q.distance_to(s.map.lever)<3.:
			s.open=true;s.tiles=D.ground(s.map,true)
			hint("A bridge rises to a hidden vault");v.sync()
		return
	if s.room not in ["treasure","bells"]:return
	for j in s.doors.size():
		if q.distance_to(s.doors[j])>2.95:continue
		if s.room=="bells":
			if j!=s.sequence[s.step]:
				s.reveal=true;v.harm(id,9.);hint("Wrong note   ·   Find "+D.SEALS[s.sequence[s.step]])
				v.sync();return
			s.reveal=false;s.step+=1;hint(D.SEALS[j]+"   ·   In tune")
		else:
			s.doors.remove_at(j);s.cargo+=3;hint("Coffer recovered   ·   +3 gold")
		s.points[id]+=5
		w.broadcast("recv_fx",[B.at(q,1.8),Color(D.TINT[s.zone]),"✦","deep_seal%d"%j if s.room=="bells" else "chest"])
		if (s.room=="bells" and s.step==s.sequence.size()) or s.doors.is_empty():complete()
		else:v.sync()
		return

func combat_clear()->void:
	if s.room in ["hunt","wards"] and s.step<1+int(s.hard):
		s.step+=1
		if s.room=="wards":s.room="hunt";hint("The seals break   ·   The brood awakens")
		else:hint("Reinforcements   ·   Wave %d"%(s.step+1))
		wave();s.next=t+2.2;s.cast="";s.hazards=[];v.sync()
	else:complete()

func complete()->void:
	var raid:bool=s.room=="raid"
	var gained:int=(9+s.zone*4+s.depth*2)*(2 if s.hard else 1)
	if raid:
		gained+=60+(35 if s.united else 0)
		s.keys|=2 if s.zone==1 else 4
	elif s.room=="cache" or s.room=="keeper":s.keys|=1;gained+=22
	if s.hidden:s.secrets|=1<<s.zone
	s.cargo+=gained
	s.cleared=true;s.phase="route";s.next=0.;s.began=t
	s.shield=false;s.finale=false;s.hazards=[];s.foes=[];s.doors=[];s.cast=""
	s.votes={};s.impact=[];s.fall=[];s.burst=-10.
	v.cannon.clear()
	for id in s.crew:
		w._set_health(id,maxf(w.players[id].health,w.players[id].max_health*.6))
		w.revive_progress.erase(id)
	hint("Recovered   ·   +%d gold"%gained)
	if s.index==D.END:bank_run();return
	if not s.hidden:
		var choices:=D.shuffle(["bells","hunt","wards","treasure"],v.rng)
		choices.erase(s.room)
		s.routes=[choices[0],choices[1]]
		if s.index%5==2:s.routes[1]="keeper"
		if s.index%5==3:s.routes=["raid" if s.zone%2 else "keeper"]
		elif s.index%5==4:s.routes=["rail"]
	v.sync()

func gold_due()->int:
	for id in s.crew:
		if w.players.has(id) and worn(w.players[id])==0:return s.cargo+s.cargo/4
	return s.cargo

func bank_run()->void:
	var cleared:bool=s.index==D.END
	s.loot=D.haul(gold_due(),s.index,s.keys)
	s.xp=25*(s.index+1)+s.keys*12+s.depth*10
	for k in s.loot:w.shared[k]=int(w.shared.get(k,0))+s.loot[k]
	w.credit_crystals(s.loot.crystal)
	for id in s.crew:
		var slot:int=w.players[id].class_id
		bank.gear[slot]=int(bank.gear.get(slot,0))|s.keys
		if s.keys and not bank.worn.has(slot):bank.worn[slot]=2 if s.keys&4 else (1 if s.keys&2 else 0)
		FortStats.award(w,id,s.xp)
	bank.banks+=1
	if cleared:
		bank.clears+=1;bank.level=maxi(bank.level,s.depth)
		if bank.best==0 or t<bank.best:bank.best=ceili(t)
	finish(true)

func finish(success:bool)->void:
	s.phase="win" if success else "lost";s.next=t+(9. if success else 5.)
	s.cast="";s.hazards=[];s.foes=[];s.doors=[];s.finale=false;s.impact=[];s.fall=[]
	s.clear_time=ceili(t);s.began=t
	v.sync()

func choose(id:int,option:int,stage:int)->void:
	if stage!=s.stage or not v.inside(id) or s.phase!="route":return
	if option<0 or (option>=s.routes.size() and option!=2):return
	if s.votes.is_empty():s.next=t+18.
	s.votes[id]=option
	if s.votes.size()==s.crew.size():resolve()
	else:v.sync()

func resolve()->void:
	var votes:=[0,0,0]
	for id in s.crew:
		if s.votes.has(id):votes[s.votes[id]]+=1
	if votes.max()==0:s.next=0.;v.sync();return
	var pick:int=s.votes.get(s.lead,-1)
	if pick<0 or votes[pick]<votes.max():pick=votes.find(votes.max())
	if pick==2:bank_run();return
	s.index+=1
	var route:String=s.routes[pick]
	if route=="rail":ride()
	else:enter(route,pick==1)

func rail_key(id:int,side:int,stage:int)->void:
	if stage!=s.stage or s.phase!="rail" or side not in [0,1]:return
	var beat:=roundi((t-s.began-3.)/2.5)
	if beat<0 or beat>=5 or absf(t-s.began-3.-beat*2.5)>.84:return
	if catches.get(id,-1)==beat:return
	catches[id]=beat
	if side!=s.rail_marks[beat] or s.grab.has(beat):return
	s.grab[beat]=id;s.cargo+=4
	hint("Rail gold   ·   +4")
	v.sync()

func equip(p:FortPlayer,key:int)->void:
	if key<0 or key>=3 or (int(bank.gear.get(p.class_id,0))&(1<<key))==0:return
	if worn(p)==key:bank.worn.erase(p.class_id)
	else:bank.worn[p.class_id]=key
	v.sync()

func advance(alive:Array,dt:float)->bool:
	if s.phase=="rail":
		if t>=s.next:enter(["bells","wards","hunt","treasure"][s.zone],false)
		return true
	if s.phase=="route":
		if s.next>0 and (s.votes.size()==s.crew.size() or t>=s.next):resolve()
		elif s.open and not s.hidden and s.votes.is_empty():
			for id in alive:
				if B.flat(w.players[id].position).distance_to(s.map.end)>6.8:continue
				s.phase="trial";s.room="cache";s.hidden=true;s.cleared=false;s.hard=true
				s.next=t+2.1;s.step=0;s.stage+=1
				wave();v.sync();break
		return true
	if s.phase=="boss":
		for id in alive:
			var p:FortPlayer=w.players[id]
			var q:=B.flat(p.position)
			if D.crag(q,s.broken) and p.position.y<B.ORIGIN.y+.42 and t>=rescued.get(id,0.):
				rescued[id]=t+1.5
				w.broadcast("recv_teleport",[id,B.at(q.normalized()*7.65,.17),false])
				v.harm(id,14.)
		return false
	# The warden guards its island. Its smaller kin can fly across the chasm.
	for i in s.foes.size():
		var f:Dictionary=s.foes[i]
		if f.kind=="ward":continue
		var target:int=alive[i%alive.size()]
		var q:=B.flat(w.players[target].position)
		var big:bool=f.kind=="keeper"
		if big and (f.pos.distance_to(q)<3.38 or s.cast!=""):continue
		if not big and f.strike<=t and f.pos.distance_to(q)<2.1:
			v.harm(target,5.);f.strike=t+2.05
		elif f.strike<=t:
			var dest:Vector2=f.pos.move_toward(q,dt*(2.1 if big else 2.84))
			f.pos=D.snap(dest,s.tiles) if big else dest
	return false

func ward_fell(id:int)->void:
	if ward_by>=0 and ward_by!=id and t-ward_at<=4. and not s.duet:
		s.duet=true;s.cargo+=18
		hint("In harmony   ·   +18 gold   ·   Party healed")
		for peer in v.live():
			var p:FortPlayer=w.players[peer]
			w._set_health(peer,p.health+21.)
			w.broadcast("recv_fx",[p.position+Vector3.UP,Color("8affc9"),"+21","heal"])
	ward_by=id;ward_at=t

func power_for(p:FortPlayer,power:float)->float:
	if worn(p)==2:
		strikes[p.peer_id]=int(strikes.get(p.peer_id,0))+1
		if strikes[p.peer_id]%5==0:return power*2.
	return power

func telegraph(alive:Array)->void:
	var j:=v.sequence
	var target:Vector2=B.flat(w.players[alive[j%alive.size()]].position)
	var dir:Vector2=(target-s.center).normalized()
	if dir.length_squared()<.1:dir=Vector2.DOWN
	var shapes:=[]
	var raid:bool=s.phase=="boss"
	var name_:String=["Spore drift","Falling masonry","Singing glass","Cinder rain"][s.zone]
	var power:=10.
	var warn:=1.94
	s.fall=[]
	if not raid:
		var heavy:bool=s.room in ["cache","keeper"]
		if heavy and j%3==1:
			shapes.append(B.disc(s.foes[0].pos,13.6,4.6));name_="Shelter beneath the shell";power=23.
		elif heavy and j%3==0:
			shapes.append(B.disc(s.foes[0].pos,6.1));name_="Crushing claws";power=21.
		if not heavy or j%3!=1:
			for id in alive:shapes.append(B.disc(B.flat(w.players[id].position),3.23 if heavy else 2.2))
		if s.hard:warn-=.32;power+=4.
	elif not s.foes.is_empty():
		name_="Chains of the deep";power=18.
		for id in alive:shapes.append(B.disc(B.flat(w.players[id].position),2.64))
	elif j%4==1 and s.broken.size()<6:
		name_="The floor gives way";power=21.;warn=2.7
		var start:=v.rng.randi_range(0,7)
		for n in 8:
			var k:=(n+start)%8
			if k in s.broken:continue
			s.fall.append(k);shapes.append(B.disc(D.split(k),D.CRACK+.15))
			if s.fall.size()==2:break
	elif s.zone==1:
		power=22.
		if j%4==2:
			name_="Crossed strings"
			for k in range(-2,3):shapes.append(B.lane(target+dir.orthogonal()*k*6.8,dir,1.52))
			shapes.append(B.lane(target,dir.orthogonal(),1.74))
		elif j%4==0:
			name_="Funeral roses"
			for id in alive:shapes.append(B.disc(B.flat(w.players[id].position),3.35))
			for k in 7:shapes.append(B.disc(s.center+B.ring(j+k*TAU/7.,8.),3.15))
		else:
			name_="Quiet at the center";warn=2.87
			shapes.append(B.disc(s.center,38.,6.2))
	else:
		power=26.;warn=1.77
		if j%4==0:
			name_="Furnace breath"
			for k in range(-2,3):
				var ray:=dir.rotated(.43*k)
				shapes.append(B.lane(s.center+ray*12.,ray,1.46,13.))
		elif j%4==2:
			name_="Rings of slag";warn=2.34
			shapes.append(B.disc(Vector2.ZERO,5.8))
			shapes.append(B.disc(Vector2.ZERO,16.9,10.8))
		else:
			name_="Tail sweep"
			shapes.append(B.disc(s.center,7.5))
			shapes.append(B.lane(target,dir,2.14))
	s.cast=name_;s.power=power;s.hazards=shapes
	s.began=t;s.hit=t+warn;s.yaw=atan2(dir.x,dir.y);s.fx+=1
	v.sync()

func shatter()->void:
	if not s.fall.is_empty():
		s.broken.append_array(s.fall);s.fall=[]

func controls(code:int)->bool:
	if s.phase=="rail" and code in [KEY_A,KEY_D,KEY_LEFT,KEY_RIGHT]:
		v.send("grab",int(code in [KEY_D,KEY_RIGHT]),s.stage);return true
	if s.phase=="route" and code in [KEY_1,KEY_2,KEY_3]:
		v.send("route",code-KEY_1,s.stage);return true
	return false
