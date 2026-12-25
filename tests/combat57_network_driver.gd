extends SceneTree
## Headless, one host and two or more clients. Every client fights with its own buttons: chain,
## charge and dodge. All machines must show the same moves in the same order, each blow once, and a
## client's roll must keep it from being hurt.
var failures:=0
var seen:Array=[]
var swings:Dictionary={}

class Loud extends "res://scripts/main.gd":
	var seen:Array
	func broadcast_world(method:String,args:Array)->void:
		if method in ["recv_move","recv_dodge","recv_landed","recv_evaded","recv_charge"]:seen.append([method]+args)
		super(method,args)

func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->void:
	print(("PASS " if ok else "FAILED ")+label)
	if not ok:failures+=1
func until(test:Callable,seconds:=28.0)->bool:
	var deadline:=Time.get_ticks_msec()+int(seconds*1000)
	while not test.call() and Time.get_ticks_msec()<deadline:await create_timer(.02).timeout
	return test.call()
func button(action:String,down:bool)->void:
	var event:=InputEventAction.new();event.action=action;event.pressed=down
	Input.parse_input_event(event);Input.flush_buffered_events()
func tap(action:String)->void:button(action,true);button(action,false)

## What this machine shows for each dwarf, read from the dwarf itself.
func watch(w:FortWorld)->void:
	for id in w.players:
		var p:FortPlayer=w.players[id]
		var now:="dodge" if p.dodge_time>0. else ("charge" if p.charge>=0. else p.move)
		# The same move twice running still shows: its blow is ahead again.
		var row:Dictionary=swings.get_or_add(id,{"last":"","left":0.,"list":[],"evaded":0,"counter":-1.})
		if now!="" and (now!=row.last or (p.move!="" and p.contact_left>row.left+.05 and row.left<=0.)):row.list.append(now)
		if p.counter_until>row.counter+.5:row.evaded+=1
		row.counter=p.counter_until;row.last=now;row.left=p.contact_left

func run()->void:
	var main:Node=load("res://scenes/main.tscn").instantiate()
	var server:bool="--server" in OS.get_cmdline_user_args()
	if server:main.set_script(Loud);main.seen=seen
	root.add_child(main)
	main.port_edit.value=24857
	main.internet_toggle.button_pressed=false
	var crew:=3
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--expected-players="):crew=int(arg.get_slice("=",1))
	if server:main._host();main._start_match()
	else:main._join()
	check(await until(func():return is_instance_valid(main.world)),"connected")
	if not is_instance_valid(main.world):quit(1);return
	var w:FortWorld=main.world
	w.autosave_enabled=false;FortStrike.hinted=true
	var eyes:=watch.bind(w);physics_frame.connect(eyes)
	var shape:=BoxShape3D.new();shape.size=Vector3(60,1,24)
	Visuals.add_static_collision(w,shape,Vector3(0,40.5,60))
	var p:=w.local_player()
	var plan:=["light1","light2","launch","charge","smash","dodge","smash"]
	if server:
		w.phase_time=9999.
		check(await until(func():return main.ready_peers.size()==crew-1 and w.players.size()==crew),"all peers ready")
		await create_timer(1.5).timeout
		var i:=0
		for id in w.players:
			var at:=Vector3(-20.+i*9.,41.05,60);i+=1
			w.broadcast("recv_enemy",[5800+w.players[id].class_id,"Raider",at+Vector3(0,0,-2.2),50000.,-1,""])
			w.enemies[5800+w.players[id].class_id].stun=1e6
			w.broadcast("recv_teleport",[id,at,false])
		for q in w.players.values():q.invulnerable=0.
		# A blow for whoever rolls, the moment the host hears of it, and one again when the roll is long over.
		var clients:=w.players.keys().filter(func(id):return id!=1)
		var tested:Dictionary={}
		var blows:=func()->bool:
			for id in clients:
				var q:FortPlayer=w.players[id]
				if tested.has(id) or w.clock>=q.dodge_until:continue
				var hp:=q.health
				w._set_health(id,hp-20.);w._set_health(id,hp-20.);tested[id]=q.health==hp
			return clients.all(func(id):return seen.filter(func(s):return s[0]=="recv_landed" and s[1]==id).size()>=5)
		var done:=await until(blows,30.)
		check(done,"every client's blows reach the host")
		check(tested.size()==clients.size() and tested.values().all(func(ok):return ok),"a client's roll lets the blow pass")
		check(seen.filter(func(s):return s[0]=="recv_evaded").size()==clients.size(),"and earns one counter each")
		for id in clients:
			var mine:=seen.filter(func(s):return s[1]==id and s[0]=="recv_move")
			check(mine.map(func(s):return s[2])==["light1","light2","launch","smash","smash"],"client %d: moves as pressed %s"%[id,mine.map(func(s):return s[2])])
			if mine.size()==5:check(mine[3][4]>.85 and mine[4][4]==1.,"its charge counted (%.2f), and so did the counter"%mine[3][4])
			w._set_health(id,w.players[id].health-20.)
			check(w.players[id].health<w.players[id].max_health,"afterwards it can be hurt again")
	else:
		check(await until(func():return w.enemies.has(5800+p.class_id) and p.position.y>40. and p.is_on_floor()),"on the stage")
		await create_timer(1.).timeout
		var enemy:=5800+p.class_id
		p.look_yaw=0.
		var before:float=w.enemies[enemy].hp
		tap("attack")
		await physics_frame
		check(p.move=="light1","the swing starts with the click, before the host answers")
		await physics_frame;tap("attack")
		await until(func():return p.move=="light2",3.);await physics_frame;tap("heavy")
		await until(func():return p.move=="launch",3.)
		check(await until(func():return w.enemies.has(enemy) and w.enemies[enemy].hp<before-60.,4.),"its damage comes back")
		await until(func():return p.attack_cooldown<=0.,3.);await create_timer(FortMoves.GRACE+.25).timeout
		button("heavy",true);await create_timer(1.05).timeout;button("heavy",false)
		await until(func():return p.attack_cooldown>0.,2.)
		await until(func():return p.attack_cooldown<=0.,3.);await create_timer(.2).timeout
		var start:=p.position
		tap("dodge");await physics_frame
		check(p.dodge_time>0. and str(p.animation_player.current_animation) in ["Backstep","Air"],"the dodge starts with the key")
		check(await until(func():return p.counter_until>w.clock,3.),"the host confirms the perfect dodge")
		tap("heavy");await create_timer(1.3).timeout
		check(p.position.distance_to(start)>2.5,"and it really moved")
	# Every machine saw everyone do the same.
	check(await until(func():return w.players.keys().filter(func(id):return id!=1).all(func(id):return swings.has(id) and swings[id].list.size()>=plan.size()),12.),"everyone's moves were shown here")
	for id in w.players:
		if id!=1:check(swings.get(id,{"list":[]}).list==plan and swings[id].evaded==1,"dwarf %d here: %s"%[id,swings.get(id,{"list":[]}).list])
	await create_timer(2.5 if server else .8).timeout
	physics_frame.disconnect(eyes)
	print("NETWORK_RESULT ","SERVER" if server else "CLIENT"," ","PASS" if failures==0 else "FAIL")
	main.multiplayer.multiplayer_peer.close()
	main.multiplayer.multiplayer_peer=OfflineMultiplayerPeer.new()
	main.queue_free()
	await create_timer(.15).timeout
	quit(failures)
