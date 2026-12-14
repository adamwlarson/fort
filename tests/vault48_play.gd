extends SceneTree
## Real-time host simulation and normal player physics. A starting Vanguard
## walks between targets, holds the axe, dodges casts and seeks the refuge.
## Only the initial approach to each gate is skipped. No combat state injection.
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

func aim()->void:
	var s:=v.s
	var at:=B.flat(p.position)
	var goal:=at
	var attack:=false
	var reach:=.91
	var circling:=false
	if s.phase=="feast" and not s.gifts.has(1):v.send("bless",0)
	if s.phase in ["trial","boss"]:
		if s.finale:goal=s.haven
		elif not s.foes.is_empty():
			goal=s.foes[0].pos
			attack=s.foes[0].kind!="rune"
			for f in s.foes:
				if attack and at.distance_to(f.pos)<at.distance_to(goal):goal=f.pos
			if attack:reach=2.
		else:
			goal=s.center;attack=true;reach=3.1
		if s.phase=="boss" and (s.finale or not s.foes.is_empty()):
			var block:Vector2=s.center-at
			if block.length()<4.4 and block.normalized().dot((goal-at).normalized())>.62:
				goal=at+block.normalized().orthogonal()*5.
				circling=true
	# Read the same red floor a player sees. On a turning cast, move into
	# a gap and keep the dash for a spoke that catches up to the dwarf.
	if s.cast=="Turning stars":
		if seen!=s.fx:
			seen=s.fx;escape=sidestep(at,goal) if not safe(at) else at
		if escape.is_finite():
			goal=escape;reach=.45;attack=false
	var off:=goal-at
	if off.length()>.04:p.look_yaw=atan2(-off.x,-off.y)
	var swing:=attack and off.length()<reach+1.34 and not circling
	hold("attack",swing);hold("move_forward",off.length()>reach)
	hold("sprint",off.length()>4.2)
	if s.cast!="" and s.hit-v.elapsed<.18 and v.elapsed>=s.evade.get(1,0.):
		for zone in s.hazards:
			if B.danger(zone,at):v.send("dodge");break
	if swing and p.ability_cooldown<=0. and s.phase=="boss" and s.foes.is_empty():w.player_ability(p)

func run()->void:
	if not "--fort-test" in OS.get_cmdline_user_args():quit(1);return
	FortSave.test_directory="res://build/perf48/test-play"
	FortGround.home_override=FortGround.HOME;seed(3434)
	var main:Node=load("res://scenes/main.tscn").instantiate()
	root.add_child(main);main._solo()
	w=main.world;v=w.vaults;p=w.local_player()
	w.autosave_enabled=false;w.expedition.configure(3434);w.set_hearth_level(3)
	for n in 30:await physics_frame
	var failed:=0
	for i in 3:
		w.recv_teleport(1,FortGround.on(v.portals[i]+Vector3.BACK*3.,.2))
		for n in 20:await physics_frame
		v.send("call",i)
		for n in 14:await physics_frame
		v.send("start")
		if not v.local():push_error("Gate unreachable");quit(1);return
		seen=-1
		var room:=""
		var last_report:=-20.
		for frame in 26600:
			if not v.local():break
			if room!=v.s.phase or v.elapsed-last_report>=20.:
				room=v.s.phase;last_report=v.elapsed
				print("PLAY ",i," t=%.1f "%v.elapsed,room," hp=",p.health," remaining=",v.s.foes.size()," boss=",v.s.life," relief=",v.s.united)
			aim()
			await physics_frame
		if v.ledger.wins[i]!=1 or v.local() or p.position.y>200.:
			failed+=1
			print("FAILED to clear ",B.ROOMS[i])
		else:print("CLEARED ",B.ROOMS[i]," time=",v.ledger.best[i])
	print("PLAY48_RESULT ","PASS" if failed==0 else "FAIL")
	main.queue_free();await process_frame;quit(failed)
