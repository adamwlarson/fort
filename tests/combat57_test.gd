extends SceneTree
## Fort 57: chains, the charge, the dodge and what it is good for, requests that lie, and lunges
## that stop at walls, ledges and bodies. The local dwarf is driven by its real buttons.
var failed:=0
var w:FortWorld
var p:FortPlayer
var heard:Array=[]
var spot:Vector3

class Loud extends "res://scripts/main.gd":
	var heard:Array=[]
	func broadcast_world(method:String,args:Array)->void:
		if method in ["recv_move","recv_charge","recv_dodge","recv_landed","recv_evaded"]:heard.append([method]+args)
		super(method,args)

func _initialize()->void:run.call_deferred()
func check(ok:bool,what:String)->void:
	print(("PASS " if ok else "FAIL ")+what)
	if not ok:failed+=1

func button(action:String,down:bool)->void:
	var event:=InputEventAction.new();event.action=action;event.pressed=down
	Input.parse_input_event(event);Input.flush_buffered_events()
func tap(action:String)->void:button(action,true);button(action,false)
func ticks(n:int)->void:
	for i in n:await physics_frame
func seconds(t:float)->void:
	var until:=w.clock+t
	while w.clock<until:await physics_frame
func moves()->Array:return heard.filter(func(h):return h[0]=="recv_move").map(func(h):return h[2])
func count(method:String)->int:return heard.filter(func(h):return h[0]==method).size()
func foe(id:int,at:Vector3,hp:=100000.,kind:="Raider")->Dictionary:
	w.recv_enemy(id,kind,FortGround.on(at),hp,-1,"");w.enemies[id].stun=1e6
	return w.enemies[id]
func clean()->void:
	for id in w.enemies.keys():w.recv_enemy_dead(id)
	for action in ["attack","heavy","move_forward","move_back","move_left"]:button(action,false)
	p.stand_down();p.attack_cooldown=0.;p.dodge_delay=0.;p.dodge_ready=-1.;p.dodge_until=-1.;p.chain_until=-1.;p.counter_until=-1.;p.leap_until=-1.;p.charge_from=-1.
	w.delayed_hits.clear();w.cooldowns.clear();w.recv_teleport(1,spot,false);p.invulnerable=0.;p.health=p.max_health;p.look_yaw=0.
	await ticks(12);heard.clear()

func run()->void:
	table()
	FortSave.test_directory="res://build/combat57_%d"%OS.get_process_id()
	FortGround.home_override=FortGround.HOME;seed(3434)
	var main:Node=load("res://scenes/main.tscn").instantiate()
	main.set_script(Loud);heard=main.heard
	root.add_child(main);main._solo()
	while main.world==null or main.world.local_player()==null:await process_frame
	w=main.world;p=w.local_player();w.autosave_enabled=false;FortStrike.hinted=true
	await create_timer(.3).timeout
	# A stage of our own, away from trees and slopes.
	spot=Vector3(0,41.,60)
	var floor_shape:=BoxShape3D.new();floor_shape.size=Vector3(24,1,24)
	Visuals.add_static_collision(w,floor_shape,Vector3(0,40.5,60))
	await chains();await charging();await dodging();await lies();await lunges();await signatures();await riding();await other_uses();await vault()
	print("COMBAT57_RESULT ","FAIL" if failed else "PASS")
	quit(1 if failed else 0)

func table()->void:
	check(FortMoves.next("",false)=="light1" and FortMoves.next("light3",false)=="light1" and FortMoves.next("light1",true)=="sweep" and FortMoves.next("light2",true)=="launch" and FortMoves.next("light3",true)=="signature" and FortMoves.next("sweep",true)=="smash","light and heavy lead where the book says")
	var sound:=true;var gain:=true
	for weapon in FortMoves.BLADES+FortMoves.MAULS+["Pike"]:
		for move in FortMoves.MOVES:sound=sound and FortMoves.rest(weapon,move)>FortMoves.windup(weapon,move) and FortMoves.push(weapon,move,1.)<=6.5
		var hold:=0.;var time:=0.
		for move in FortMoves.LIGHTS:hold+=FortMoves.damage(weapon,move);time+=FortMoves.rest(weapon,move)
		var chain:=(hold+FortMoves.damage(weapon,"signature"))/(time+FortMoves.rest(weapon,"signature"))
		var old:=(3.35 if weapon in FortMoves.BLADES else 3.)/(3.*float(GameData.WEAPONS[weapon].cooldown))
		gain=gain and hold/time/old>.95 and hold/time/old<1.12 and chain/old>1.2 and chain/old<1.45
		print("  %s: hold %.2f, finisher chain %.2f of Fort 56"%[weapon,hold/time/old,chain/old])
	check(sound,"no move can start before the last one has landed")
	check(gain,"holding light is worth what it was, chaining clearly more")

func chains()->void:
	await clean()
	var e:=foe(5701,spot+Vector3(0,0,-1.7))
	e.node.position=spot+Vector3(0,0,-1.7)
	button("attack",true);await seconds(2.4);button("attack",false)
	check(moves().slice(0,4)==["light1","light2","light3","light1"],"holding left repeats three blows "+str(moves()))
	check(count("recv_landed")>=3 and e.hp<100000.,"and they land")
	for row in [[1,"sweep"],[2,"launch"],[3,"signature"]]:
		await clean()
		foe(5702,spot).node.position=spot+Vector3(0,0,-1.6)
		tap("attack")
		for i in int(row[0])-1:await ticks(6);tap("attack");await seconds(FortStrike.rest(p,"light%d"%(i+1)))
		await ticks(4);tap("heavy")
		await seconds(FortStrike.rest(p,"light%d"%row[0])+.1)
		check(moves().back()==row[1] and moves().size()==int(row[0])+1,"%d light and a heavy: %s %s"%[row[0],row[1],moves()])
	await clean()
	tap("attack");await seconds(FortStrike.rest(p,"light1")+FortMoves.GRACE+.1);tap("attack");await ticks(2)
	check(moves()==["light1","light1"],"a pause ends the chain")
	await clean()
	tap("attack");await ticks(3);var began:=p.animation_player.current_animation
	check(p.move=="light1" and began=="Axe_Swing","a click shows its swing at once")
	Input.action_press("move_left");await ticks(20);Input.action_release("move_left")
	check(p.position.distance_to(spot)>.4,"and the feet keep moving")

func charging()->void:
	await clean()
	var e:=foe(5710,spot);e.node.position=spot+Vector3(0,0,-1.7)
	button("heavy",true);await ticks(4)
	check(p.charge>=0. and count("recv_charge")==1 and moves().is_empty(),"holding right draws the blow back")
	await seconds(1.);button("heavy",false);await ticks(3)
	check(moves()==["smash"] and heard.filter(func(h):return h[0]=="recv_move")[0][4]>.98 and p.charge<0.,"letting go strikes with the full charge")
	await seconds(.5);var full:float=100000.-e.hp
	await clean()
	e=foe(5711,spot);e.node.position=spot+Vector3(0,0,-1.7)
	tap("heavy");await ticks(3)
	check(moves()==["smash"] and heard.filter(func(h):return h[0]=="recv_move")[0][4]<.1,"a tap is a heavy blow without charge")
	await seconds(.5);var plain:float=100000.-e.hp
	check(plain>0. and full/plain>1.8 and full/plain<2.05,"a full charge hits about twice as hard (%.2f)"%(full/plain))
	await clean()
	button("heavy",true);await ticks(5);w.menu_open=true;await ticks(2);w.menu_open=false
	check(p.charge<0. and p.charge_from<0.,"a menu lets the charge go")
	button("heavy",false);await clean()
	button("heavy",true);await ticks(5);tap("dodge");await ticks(2)
	check(p.charge<0. and p.dodge_time>0. and moves().is_empty(),"so does a dodge")

func dodging()->void:
	await clean()
	Input.action_press("move_left");await ticks(1);tap("dodge");Input.action_release("move_left");await ticks(1)
	var way:Vector3=p.roll_dir
	check(count("recv_dodge")==1 and way.dot(Vector3.LEFT)>.98 and p.visual_root.basis.z.dot(way)>.98,"a roll goes where the player steers, body first")
	await seconds(.55);var gone:=Vector2(p.position.x-spot.x,p.position.z-spot.z).length()
	check(gone>4.2 and gone<5.1,"it covers its distance (%.2f m)"%gone)
	await clean();p.face(Vector3.FORWARD)
	tap("dodge");await seconds(.55)
	check(p.position.z-spot.z>4. and p.visual_root.basis.z.dot(Vector3.FORWARD)>.95 and heard.back()[3]==true,"without steering it is a step back, still facing the fight")
	await clean()
	var wall_shape:=BoxShape3D.new();wall_shape.size=Vector3(.5,4,8)
	var wall:Node=Visuals.add_static_collision(w,wall_shape,spot+Vector3(-2.2,2,0));await ticks(2)
	Input.action_press("move_left");await ticks(1);tap("dodge");await seconds(.55);Input.action_release("move_left")
	check(p.position.x>spot.x-2.,"walls stop a roll")
	wall.queue_free();await clean()
	# Safety.
	var hp:=p.health
	tap("dodge");await ticks(2);w._set_health(1,hp-20.);w._set_health(1,hp-20.)
	check(p.health==hp and count("recv_evaded")==1,"blows pass through a roll, and count once")
	tap("heavy");await seconds(.45)
	check(moves()==["smash"] and heard.filter(func(h):return h[0]=="recv_move")[0][4]==1.,"the next heavy comes fully charged")
	await clean()
	tap("dodge");await seconds(float(FortMoves.DODGE.safe)+.04);w._set_health(1,hp-20.)
	check(p.health<hp and count("recv_evaded")==0,"the end of a roll is not safe")
	await clean();p.invulnerable=3.;w._set_health(1,hp-20.)
	check(p.health==hp and count("recv_evaded")==0 and p.counter_until<w.clock,"spawn protection is not a perfect dodge")
	await clean()
	# Cancelling.
	var e:=foe(5720,spot);e.node.position=spot+Vector3(0,0,-1.7)
	tap("attack");await ticks(5);tap("dodge");await seconds(.5)
	check(e.hp==100000. and count("recv_landed")==0 and count("recv_dodge")==1,"a dodge takes back a blow that has not landed")
	await clean()
	tap("dodge");await ticks(3);tap("attack");await seconds(.5)
	check(moves()==["light1"],"a click during the roll swings out of it")
	await clean()
	tap("dodge");await ticks(3);tap("dodge");await seconds(.4)
	check(count("recv_dodge")==1,"no second roll before its time")
	w.toggle_build_mode();await clean();var turn:=w.build_rotation
	tap("dodge");await ticks(2);check(count("recv_dodge")==0,"no dodge while building")
	w.toggle_build_mode();check(is_equal_approx(turn,w.build_rotation),"and no build turned by it")
	# The boss.
	await clean()
	w.recv_enemy(5730,"Kilnmaw",spot+Vector3(0,0,-3),1200.,-10,"");var maw:Dictionary=w.enemies[5730]
	hp=p.health
	tap("dodge");await ticks(2)
	w.expedition.maw._burst(p.position,5.,30.,0.)
	check(p.health==hp and count("recv_evaded")==1,"Kilnmaw's slam can be dodged")
	await clean()
	w.recv_enemy(5731,"Kilnmaw",spot+Vector3(0,0,-1.5),1200.,-10,"");maw=w.enemies[5731]
	maw.maw="charge";maw.maw_way=Vector3.BACK;maw.maw_at=w.clock+9.;maw.maw_hits=[];maw.maw_past=[]
	w.set_process(false);tap("dodge")
	for i in 3:w.expedition.maw._charge(5731,maw,.016)
	p.dodge_until=-1.
	for i in 2:w.expedition.maw._charge(5731,maw,.016)
	maw.maw_at=w.clock-1.;w.expedition.maw._charge(5731,maw,.016);w.set_process(true)
	check(p.health==hp and FortKilnmaw.exposed(maw),"rolling through its charge leaves the furnace open")

func lies()->void:
	await clean()
	for bad in [{},{"direction":"north"},{"direction":Vector3(NAN,0,0)},{"direction":Vector3.ZERO},{"direction":Vector3.UP},{"direction":7,"heavy":"yes","charge":"all"}]:
		if not bad.is_empty():w.server_action(1,"attack",bad)
	check(moves().is_empty(),"attacks without a direction are refused")
	w.server_action(1,"attack",{"direction":Vector3.FORWARD,"heavy":true,"charge":1e30})
	check(moves()==["smash"] and heard.back()[4]==0.,"a charge the host never saw is worth nothing")
	await clean()
	w.server_action(1,"charge",{"on":true});p.stop_charge();p.charge_from=w.clock-.3
	w.server_action(1,"attack",{"direction":Vector3.FORWARD,"heavy":true,"charge":1.})
	check(heard.back()[4]>.25 and heard.back()[4]<.55,"the host's clock limits the charge (%.2f)"%heard.back()[4])
	await clean()
	w.server_action(1,"charge",{"on":true});p.stop_charge();p.charge_from=w.clock-3.
	w.server_action(1,"attack",{"direction":Vector3.FORWARD,"heavy":true,"charge":NAN})
	check(heard.back()[4]==0.,"a charge that is not a number is none")
	await clean();p.set_physics_process(false)
	var start:=w.clock;var n:=0
	while w.clock<start+3.:
		w.server_action(1,"attack",{"direction":Vector3.FORWARD});n+=1;await process_frame
	var most:=0.;var fits:=0
	for i in 12:
		if most*.97<=3.:fits+=1
		most+=FortStrike.rest(p,FortMoves.LIGHTS[i%3])
	check(moves().size()<=fits+1 and moves().size()>=fits-1,"asking every frame wins no extra blows (%d of %d, %d asked)"%[moves().size(),fits,n])
	heard.clear();w.cooldowns.clear();start=w.clock
	while w.clock<start+2.:
		w.server_action(1,"dodge",{"direction":Vector3(NAN,1,0)});await process_frame
	check(count("recv_dodge")==3,"nor extra dodges (%d in two seconds)"%count("recv_dodge"))
	check(heard.filter(func(h):return h[0]=="recv_dodge").all(func(h):return h[2].is_finite() and h[2].length()>.9),"a broken direction becomes a step back")
	p.set_physics_process(true)

func lunges()->void:
	await clean()
	foe(5740,spot).node.position=spot+Vector3(.7,0,-2.4)
	tap("attack");await seconds(.3)
	var gap:=Vector2(p.position.x-spot.x-.7,p.position.z-spot.z+2.4).length()
	check(gap<2.1 and gap>1.1 and p.visual_root.basis.z.dot(Vector3(.7,0,-2.4).normalized())>.98,"a swing steps in and turns to its raider (%.2f m left)"%gap)
	await clean()
	foe(5741,spot).node.position=spot+Vector3(0,0,-1.2)
	tap("attack");await seconds(.3)
	check(p.position.distance_to(spot)<.12,"already close, it stays put")
	await clean()
	foe(5742,spot).node.position=spot+Vector3(0,0,-2.8)
	button("move_back",true);await ticks(2);var at:=p.position;tap("attack");await seconds(.25);button("move_back",false)
	check(p.position.z>at.z,"holding back means no step forward")
	await clean()
	var shape:=BoxShape3D.new();shape.size=Vector3(6,4,.4)
	var wall:Node=Visuals.add_static_collision(w,shape,spot+Vector3(0,2,-1.4));await ticks(2)
	var hidden:=foe(5743,spot);hidden.node.position=spot+Vector3(0,0,-2.4)
	tap("attack");await seconds(.4)
	check(p.position.z>spot.z-.9 and hidden.hp==100000.,"no lunge and no blow through a wall")
	wall.queue_free();await clean()
	var edge:=Vector3(0,41,48.35)
	w.recv_teleport(1,edge,false);await ticks(6);foe(5744,edge).node.position=edge+Vector3(0,0,-2.9)
	tap("attack");await seconds(.5)
	check(p.position.y>40.8 and p.position.z>48.,"and never over an edge %s"%p.position)
	await clean()

func signatures()->void:
	for role in 4:
		await clean()
		p.class_id=role;p.max_health=GameData.class_data(role).hp;p.health=p.max_health-30.
		p.chain_move="light3";p.chain_weapon=p.weapon;p.chain_until=w.clock+1.
		var close:=foe(5750,spot);close.node.position=spot+Vector3(0,0,-1.6)
		if role==0:close.stun=0.
		var behind:=foe(5751,spot);behind.node.position=spot+Vector3(0,0,2.)
		var hp:=p.health
		tap("heavy");await ticks(4)
		if role==3:w._set_health(1,hp-10.)
		while count("recv_landed")==0 and w.clock<w.cooldowns.get("1/attack",0.):await physics_frame
		check(moves()==["signature"] and close.hp<100000. and behind.hp<100000.,"%s strikes all round"%FortMoves.SIGNATURES[role])
		match role:
			0:check(close.stun>1.8 and close.get("taunt",-1)==1,"the bash stuns longer and draws them in")
			1:check(is_equal_approx(p.health,hp+12.),"the bell heals the crew a little")
			2:check(100000.-close.hp>(100000.-behind.hp)*1.3,"the rocket bursts in front")
			3:check(p.health==hp and count("recv_evaded")==0 and p.position.z<spot.z-.2,"the leap is safe, without counting as a dodge")
	p.class_id=0;p.max_health=GameData.class_data(0).hp

func riding()->void:
	await clean()
	p.set_travel_mode(FortMounts.HORSE)
	foe(5760,spot).node.position=spot+Vector3(0,0,-2.2)
	button("heavy",true);await ticks(4)
	check(moves()==["light1"] and p.charge<0. and p.glide_left<=0. and str(p.animation_player.current_animation).begins_with("Ride_"),"in the saddle right click is a light blow, without a step")
	button("heavy",false);tap("dodge");await ticks(2)
	check(count("recv_dodge")==0,"and there is no roll")
	w.server_action(1,"dodge",{"direction":Vector3.LEFT});check(count("recv_dodge")==0,"even if asked for")
	p.set_travel_mode(FortMounts.FOOT);await clean()

## What the same buttons did before still works, and nothing is left hanging.
func other_uses()->void:
	await clean()
	button("heavy",true);await ticks(3);check(p.charge>=0. and count("recv_charge")==1,"a charge is announced")
	p._call_off();button("heavy",false);await ticks(2)
	check(heard.filter(func(h):return h[0]=="recv_charge" and not h[2]).size()==1 and p.charge<0.,"and so is giving it up")
	await clean()
	p.mounted_ballista=987654;p.attack_cooldown=0.;var shots:=0;var last:=0.
	button("attack",true)
	for i in 130:
		if p.attack_cooldown>last:shots+=1
		last=p.attack_cooldown;await physics_frame
	check(shots>=2 and moves().is_empty(),"holding fire works a ballista whatever the dwarf carries (%d)"%shots)
	button("attack",false);p.mounted_ballista=-1
	await clean()
	p.owned_weapons.append("Crossbow");p.equip_weapon("Crossbow");await ticks(3)
	tap("dodge");await ticks(4);tap("attack");await ticks(2)
	check(p.dodge_time>0. and p.roll_left>0.,"a shot does not cut a roll short")
	await seconds(.6);check(p.attack_cooldown>0.,"it follows when the roll is over")
	p.equip_weapon("Axe");await clean()
	p.corrected({"move":"light1","chain":.8,"wait":.4,"dodge":.3})
	check(p.attack_cooldown>=.39 and FortStrike.upcoming(p,w.clock,true)=="sweep","a refused swing puts the chain back where the host has it")
	await clean()

func vault()->void:
	await clean()
	var v:=w.vaults;const B:=preload("res://scripts/fort_vault_book.gd")
	w.recv_teleport(1,v.portals[0]+Vector3.BACK*3.4);w.clock+=2.;v.tick(.01)
	v.send("call",0);w.clock+=1.;v.send("start");w.clock+=1.
	check(v.local(),"into the vault")
	if not v.local():return
	v.s.phase="boss";v.s.foes=[v.enemy("ward",Vector2(0,-3),5000.),v.enemy("ward",Vector2(1.6,-2.6),5000.),v.enemy("ward",Vector2(0,9),5000.)]
	v.s.center=Vector2(0,-14);v.s.life=1e6;v.s.max=1e6;v.s.cast="";v.s.hazards=[];v.s.next=v.elapsed+60.
	p.position=B.at(Vector2(0,1.5));p.velocity=Vector3.ZERO;p.look_yaw=0.;p.invulnerable=0.;await ticks(20)
	heard.clear();p.attack_cooldown=0.;w.cooldowns.clear();p.chain_until=-1.
	tap("attack");await seconds(.4)
	check(v.s.foes.filter(func(f):return f.hp<5000.).size()==1 and p.position.z<B.ORIGIN.z+1.5,"a light blow steps to one foe")
	tap("heavy");await seconds(.8)
	check(moves()==["light1","sweep"] and v.s.foes.filter(func(f):return f.hp<5000.).size()==2 and heard.back()[0]=="recv_landed" and heard.back()[3]==[-1],"a sweep takes the ones beside it %s"%[moves()])
	p.health=p.max_health;p.invulnerable=0.;w.clock+=3.
	var key:=InputEventKey.new();key.physical_keycode=KEY_CTRL;key.pressed=true;p._unhandled_input(key)
	check(v.last_dodge.has(1) and p.dodge_time>0.,"Ctrl is the vault's dodge too")
	check(float(w.cooldowns.get("1/attack",-100.))<=w.clock+FortVaults.DODGE_REST+.01 and p.attack_cooldown<=FortVaults.DODGE_REST+.01,"a vault dodge does not lock the arms")
	v.harm(1,30.)
	check(p.health==p.max_health and count("recv_evaded")==1,"which earns the counter as well")
	p.position=B.at(Vector2(0,-16.4));p.vault_dash=0.;p.invulnerable=0.;await seconds(.5)
	foe(5770,B.at(Vector2(0,-18.)));tap("attack");await seconds(.4)
	check(B.flat(p.position).length()<=B.LIMIT+.05,"a lunge stays inside the arena")
