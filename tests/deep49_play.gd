extends SceneTree
## Fixed-step host simulation and normal player physics. A starting Vanguard
## walks between targets, holds the axe, dodges casts and seeks the refuge.
## Only the initial approach to the lift is skipped. No combat state injection.
const B:=preload("res://scripts/fort_vault_book.gd")
var p:FortPlayer
var w:FortWorld
var v:FortVaults
var escape:=Vector2.INF
var seen:=-1

func safe(point:Vector2)->bool:
	for zone in v.s.hazards:
		if B.danger(zone,point):return false
	return true

func sidestep(at:Vector2,goal:Vector2)->Vector2:
	var best:=INF
	var chosen:=Vector2.INF
	for r in [2.45,4.25,6.3]:
		for i in 24:
			var q:=at+B.ring(TAU*i/24.,r)
			if q.length()>15.9 or q.distance_to(v.s.center)<2.75 or not safe(q):continue
			if not safe(q.move_toward(at,.42)):continue
			var score:=at.distance_to(q)+q.distance_to(goal)*.55
			if score<best:best=score;chosen=q
	return chosen
func _initialize()->void:run.call_deferred()
func hold(action:String,yes:bool)->void:
	if yes and not Input.is_action_pressed(action):Input.action_press(action)
	elif not yes and Input.is_action_pressed(action):Input.action_release(action)

const D:=preload("res://scripts/fort_deep_book.gd")
var last_interact:=-1.
var target:=Vector2.INF
var path:=[]
var seed_key:=-1
var planned:=[]
var grabbed:=-1

# Route the test player's feet through the interior of each connected span.
func navigate(at:Vector2,goal:Vector2)->Vector2:
	var tiles:Array=v.s.tiles
	if seed_key!=v.s.seed or target.distance_to(goal)>1.7 or planned.size()!=tiles.size():
		seed_key=v.s.seed;target=goal;planned=tiles;path=[]
		var graph:=AStar2D.new()
		for i in tiles.size():graph.add_point(i,tiles[i].get_center())
		for i in tiles.size():
			for j in range(i):
				if tiles[i].grow(.08).intersects(tiles[j]):graph.connect_points(i,j)
		var start:=graph.get_closest_point(at)
		var end:=graph.get_closest_point(goal)
		if start!=end:path=Array(graph.get_point_path(start,end))
	while not path.is_empty() and at.distance_to(path.front())<1.15:path.pop_front()
	return path.front() if not path.is_empty() else goal

func aim()->void:
	var s:=v.s
	var at:=B.flat(p.position)
	var goal:=at
	var attack:=false
	var reach:=.95
	var circle:=false
	var interact:=false
	if s.phase=="rail":
		var j:=roundi((v.elapsed-s.began-3.)/2.5)
		if j>=0 and j<5 and absf(v.elapsed-s.began-3.-2.5*j)<.26 and grabbed!=j:
			v.send("grab",s.rail_marks[j],s.stage);grabbed=j
	elif s.phase=="route":
		if v.elapsed-s.began>1.35:
			if s.index==0 and not s.hidden:
				goal=s.map.end if s.open else s.map.lever
				interact=not s.open
				if goal.distance_to(at)>1.8:goal=navigate(at,goal)
			else:v.send("route",0,s.stage)
	elif s.phase in ["trial","boss"]:
		if s.finale:goal=s.haven
		elif not s.foes.is_empty():
			goal=s.foes[0].pos;attack=true
			for f in s.foes:
				if (s.phase=="boss" or f.kind=="brood") and at.distance_to(f.pos)<at.distance_to(goal):goal=f.pos
			reach=2.1
			if s.phase=="trial" and s.foes[0].kind!="brood" and goal.distance_to(at)>4.2:
				var via:=navigate(at,goal)
				if via!=goal:reach=.65;attack=false
				goal=via
		elif s.phase=="trial":
			goal=s.doors[s.sequence[s.step] if s.room=="bells" else 0]
			if goal.distance_to(at)>1.8:goal=navigate(at,goal)
			else:interact=true
		else:goal=s.center;attack=true;reach=3.17
		if s.phase=="boss" and (s.finale or not s.foes.is_empty()):
			var block:Vector2=s.center-at
			if block.length()<4.4 and block.normalized().dot((goal-at).normalized())>.62:
				goal=at+block.normalized().orthogonal()*5.;circle=true
		if s.phase=="boss" and not s.finale and s.cast!="" and s.hit-v.elapsed<1.18 and not safe(at) and v.elapsed<s.evade.get(1,0.):
			if seen!=s.fx:seen=s.fx;escape=sidestep(at,goal)
			if escape.is_finite():goal=escape;reach=.6;attack=false
		if s.phase=="trial" and s.room=="hunt" and at.distance_to(goal)>4.:
			goal=D.snap(goal,s.tiles)
	var off:=goal-at
	if off.length()>.04:p.look_yaw=atan2(-off.x,-off.y)
	var swing:=attack and off.length()<reach+1.54 and not circle
	hold("attack",swing);hold("move_forward",off.length()>reach);hold("sprint",off.length()>4.2)
	if interact and off.length()<1.85 and v.elapsed-last_interact>.78:
		w.player_interact(p);last_interact=v.elapsed
	if s.cast!="" and s.hit-v.elapsed<.164 and v.elapsed>=s.evade.get(1,0.) and not safe(at):v.send("dodge")
	if swing and p.ability_cooldown<=0.:w.player_ability(p)

func run()->void:
	if not "--fort-test" in OS.get_cmdline_user_args():quit(1);return
	FortSave.test_directory="res://build/perf49/test-play"
	FortGround.home_override=FortGround.HOME;seed(3434)
	var main:Node=load("res://scenes/main.tscn").instantiate()
	root.add_child(main);main._solo()
	w=main.world;v=w.vaults;p=w.local_player()
	w.autosave_enabled=false;w.expedition.configure(3434)
	for n in 30:await physics_frame
	w.recv_teleport(1,FortGround.on(v.deep.shaft+Vector3.BACK*3.,.2))
	for n in 20:await physics_frame
	v.send("delve")
	for n in 14:await physics_frame
	v.send("start")
	if not v.local():push_error("Lift unreachable");quit(1);return
	v.rng.seed=1049
	var room:=""
	var last_report:=-20.
	for frame in 145000:
		if not v.local():break
		if room!=v.s.phase+v.s.room or v.elapsed-last_report>=20.:
			room=v.s.phase+v.s.room;last_report=v.elapsed
			print("PLAY ",v.s.index," t=%.1f "%v.elapsed,room," hp=",p.health," left=",v.s.foes.size()," boss=",v.s.life," at=",B.flat(p.position)," gold=",v.s.cargo)
		aim();await physics_frame
	var ok:bool=v.deep.bank.clears==1 and not v.local() and p.position.y<200.
	print("PLAY49_RESULT ","PASS" if ok else "FAIL"," clear time ",v.deep.bank.best)
	main.queue_free();await process_frame;quit(0 if ok else 1)
