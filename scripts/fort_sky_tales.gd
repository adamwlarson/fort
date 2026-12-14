extends RefCounted
## One shared, untimed discovery per province. Only the host changes a dial.
## Positions derive from the expedition's ring order, never the local camera.
const Art:=preload("res://scripts/fort_sky_art.gd")
const KEYS:=["march","elder","iron","storm","rime","resin","spore","cinder","frost","bloom"]
const TITLES:=["The Gilded Gull","Roots Above Rain","The Wayward Mill","The Cloud Skater","Sleep of Giants","The Honey Queen","Mooncap Hollow","The Walking Kiln","Wings of Winter","The Last Orchard"]
const PLACES:=["Marchlands","Elderwood","Rustscar Quarry","Stormglass Basin","Frostvein Ridge","Amberwood","Mycelium Hollow","Cinder Wastes","Glacier Reach","Ancient Gardens"]
const STORIES:=[
	"The Gull has sailed a hundred skies. Her captain still loses the way home every spring. Carry the tailwind between the three compasses to guide her in.",
	"The last fishers of Elderwood cast their lines through the clouds. Light all three roots to call them home. Each compass flips its neighbours too.",
	"The brass mill keeps time for a town that vanished below the quarry. Wind each dial until its needle catches the sun.",
	"A young ray has been chasing its own reflection in the basin. Follow the shifting wind to open a path out of the storm.",
	"The whole ridge rises and falls with a single breath. Seal the three wards before the sleeper stirs. Each flip changes adjacent wards too.",
	"The queen carries an entire summer on her back. Turn the three sun dials to open the hive for the returning swarm.",
	"Once a year the oldest caps float free of the hollow. Follow the silver current from compass to compass to guide the village.",
	"The chain keepers have left the furnace burning. Wind all three valves shut before the mountain sheds its skin.",
	"Glacier birds are born in the dark. Light all three wards to show this one its wings. Each switch flips the wards beside it too.",
	"An orchard floats above the ruins. Follow the path of the water between compasses and send the river over the edge again."]
const COLORS:=["ffd56a","7afcba","ffac59","67dcff","b6ecff","ffcc51","ef8dff","ff713e","72eeff","ff9bb1"]
const DIRECTIONS:=[Vector3.FORWARD,Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK,Vector3.RIGHT,Vector3.FORWARD,Vector3.LEFT,Vector3.BACK,Vector3.FORWARD]
const DISTANCES:=[41.,109.,100.,193.,194.]
const BEARINGS:=["North","West","East","North","South","East","North","West","South","North"]
const NAMES:=["Innermost","Middle","Outermost"]
enum { WIND, WARDS, DIALS }
const MODES:=[WIND,WARDS,DIALS,WIND,WARDS,DIALS,WIND,DIALS,WARDS,WIND]
const ROUTES:={0:"012",3:"1021",6:"21021",9:"021201"}
const FLIPS:=[3,7,6]
const START:=[0,2,57,0,5,27,0,45,3,0]
const FINISH:=99
var w:FortWorld
var progress:Dictionary={}
var centers:Dictionary={}
var layout_seed:=-1
var art:=Art.new()
var weather:=preload("res://scripts/fort_sky_weather.gd").new()

func _init(world:FortWorld)->void:w=world

static func valid(data:Variant)->bool:
	if not data is Dictionary or data.size()>KEYS.size():return false
	for key in data:
		var i:=KEYS.find(key)
		var v:Variant=data[key]
		if i<0 or not (v is int or v is float) or v!=int(v):return false
		if v==FINISH:continue
		if v<0:return false
		match MODES[i]:
			WIND:if v>=ROUTES[i].length():return false
			WARDS:if v>=7:return false
			DIALS:if v<1 or v>63:return false
	return true

func receive(data:Variant)->void:
	if valid(data) and progress!=data:progress=data.duplicate()

func value(i:int)->int:return int(progress.get(KEYS[i],START[i]))
func done(i:int)->bool:return value(i)==FINISH
func count()->int:return progress.values().count(FINISH)
func tier(i:int)->int:
	return (1 if i==0 else (2 if i<=2 else 3)) if i<5 else w.expedition.rare_rank(KEYS[i])+3

func center(i:int)->Vector3:
	var key:=w.expedition.seed_value
	if layout_seed!=key:
		centers.clear();layout_seed=key
	if not centers.has(i):
		var level:=tier(i)
		centers[i]=find_center(i,level,key)
	return centers[i]

## Keep all three stops off seeded camps. The Elderwood road also skirts
## Hollowback, whose cavern and summit can occupy the same ground coordinate.
static func find_center(i:int,level:int,key:int)->Vector3:
	var distance:float=DISTANCES[i] if i<5 else 280.+80.*(level-4)
	var road:Vector3=DIRECTIONS[i]
	if i==0 or i==2:return road*distance
	var best:=road*distance
	var best_gap:=-INF
	for lateral in [0.,-2.,2.]:
		for shift in [0.,14.,-14.,28.,-28.,32.]:
			var at:Vector3=road*(distance+shift)+road.cross(Vector3.UP)*lateral
			if i==1 and (shift<-27. or shift>30.):continue
			var gap:=INF
			for step in [-8.,0.,8.]:
				var mark:Vector3=at+road*step
				if i==1:
					var local:=mark-FortTerrain.origin(key)
					gap=minf(gap,maxf(absf(local.x)-27.,absf(local.z)-31.))
				for site in FortEncounters.layout(key):
					if site.tier==level:gap=minf(gap,FortGround.flat(mark,site.pos)-site.radius)
			if gap>2.:return at
			if gap>best_gap:best=at;best_gap=gap
	return best

func marker(i:int,n:int)->Vector3:
	var at:=FortGround.on(center(i)+DIRECTIONS[i]*((n-1)*8.))
	if i==1 and w.expedition.terrain_enabled and FortTerrain.reserved(at,w.expedition.seed_value):
		return FortTerrain.safe_position(at,w.expedition.seed_value)
	return at

func remaining(i:int,n:int)->int:
	if done(i):return 0
	match MODES[i]:
		WIND:return 1 if int(ROUTES[i][value(i)])==n else 0
		WARDS:return 1-(value(i)>>n & 1)
	return value(i)>>(2*n) & 3

func target(i:int,pos:Vector3)->Vector3:
	if done(i):return Vector3.INF
	var best:=Vector3.INF
	for n in 3:
		if MODES[i]==WARDS:
			# Invert FLIPS over binary values and choose the closest useful switch.
			var needed:=7^value(i)
			var inner:=(needed>>1 & 1)^(needed>>2 & 1)
			var outer:=(needed & 1)^(needed>>1 & 1)
			var middle:=(needed & 1)^inner
			if not [inner,middle,outer][n]:continue
		elif not remaining(i,n):continue
		var at:=marker(i,n)
		if at.distance_squared_to(pos)<best.distance_squared_to(pos):best=at
	return best

func hint(i:int)->String:
	if done(i):return "Tale complete"
	match MODES[i]:
		WIND:return "Wind  %d / %d   ·   %s next"%[value(i),ROUTES[i].length(),NAMES[int(ROUTES[i][value(i)])]]
		WARDS:return "Light all wards   ·   "+"   ".join(["off" if remaining(i,0) else "ON","off" if remaining(i,1) else "ON","off" if remaining(i,2) else "ON"])
	return "Turns left   ·   %d   /   %d   /   %d"%[remaining(i,0),remaining(i,1),remaining(i,2)]

func near(pos:Vector3)->int:
	if w.is_night or w.ended:return -1
	for i in KEYS.size():
		if tier(i)>w.hearth_level or done(i) or FortGround.flat(pos,center(i))>11.:continue
		for n in 3:
			if marker(i,n).distance_squared_to(pos)<8.41:return i*3+n
	return -1

func prompt(pos:Vector3)->String:
	var idx:=near(pos)
	if idx<0:return ""
	var i:=idx/3
	var n:=idx%3
	var verb:String=["Catch wind","Flip linked wards","Turn dial"][MODES[i]]
	var action:="E   "+verb+"    /    " if MODES[i]==WARDS or remaining(i,n) else ""
	return action+hint(i)+"    ·    N   Sky tales"

func points(i:int)->int:return 20+tier(i)*5
func gold(i:int)->int:return 6+tier(i)*2
func bonus(i:int)->Dictionary:return {KEYS[i]:3} if i>=5 else {"wood":8}

func interact(peer:int)->bool:
	if not w.multiplayer.is_server() or not w.players.has(peer):return false
	var p:FortPlayer=w.players[peer]
	if p.health<=0:return false
	var idx:=near(p.position)
	if idx<0:return false
	var i:=idx/3
	var n:=idx%3
	if MODES[i]!=WARDS and not remaining(i,n):return false
	var v:=value(i)
	match MODES[i]:
		WIND:
			v+=1
			if v==ROUTES[i].length():v=FINISH
		WARDS:
			v^=FLIPS[n]
			if v==7:v=FINISH
		DIALS:
			v-=1<<(2*n)
			if v==0:v=FINISH
	progress[KEYS[i]]=v
	w.expedition.event_revision+=1
	var at:=marker(i,n)
	if done(i):
		w.roads.pay(at,TITLES[i]+("   ·   Frostwalker patterns" if i==4 else "")+FortMounts.unlock_text(w,i),points(i),gold(i),bonus(i))
		w.broadcast("recv_full",[w.full_state()])
	else:
		w.broadcast("recv_fx",[at+Vector3.UP*1.4,Color(COLORS[i]),hint(i),"deposit"])
	return true

func animate(delta:float)->void:
	if DisplayServer.get_name()!="headless" and w.local_player():art.animate(self,delta)
