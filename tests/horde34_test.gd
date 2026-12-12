extends SceneTree
# Fort 34: the shared raid map, and what raiders choose to do with it.
var failures:=0
var w:FortWorld
func _initialize()->void:run.call_deferred()
func check(ok:bool,message:String)->void:
	print(("PASS " if ok else "FAIL ")+message)
	if not ok:failures+=1

## Advance the raid by hand at thirty frames a second.
func step(seconds:float,until:Callable=Callable())->bool:
	for i in int(seconds*30.0):
		w.clock+=1.0/30;w._simulate_enemies(1.0/30);w.raiders.tick()
		await physics_frame
		if until.is_valid() and until.call():return true
	return false

func clear_raid()->void:
	for id in w.enemies.keys():w.recv_enemy_dead(id)

func wall(at:Vector3,yaw:float,hp:=850.0)->int:
	w._spawn_defense("MetalWall",FortGround.on(at),yaw,false)
	var id:=w.next_defense_id-1
	w.defenses[id].hp=hp;w.defenses[id].max_hp=maxf(hp,850.0);w.defenses[id].erase("work")
	return id

func run()->void:
	var main:Node=load("res://scenes/main.tscn").instantiate();root.add_child(main);main.port_edit.value=24793;main._host();main._start_match()
	w=main.world;var p:=w.local_player();w.set_process(false);p.set_physics_process(false);p.invulnerable=100000
	w.fort_health=100000;w.fort_max_health=100000;w.is_night=true;w.wave=5
	var field:FortField=w.horde.field
	# A yard well clear of the castle, with the trees taken out of it.
	var yard:=Vector3(32,0,0)
	for id in w.resource_nodes:
		if w.resource_nodes[id].node.position.distance_to(yard)<22 and w.resource_nodes[id].amount>0:w.recv_resource(id,0,false)
	for i in 4:await physics_frame
	field.settle()
	check(field.ready and field.size>=96,"the raid map covers the ground out to where raids appear")
	check(field.kind[field.index(Vector3(.5,0,.5))]==FortField.SOLID and field.cost(field.index(Vector3(1.5,0,1.5)),false)==0,"the hearth is solid and the ground around it is where raiders strike from")
	check(field.cost(field.index(Vector3(30.5,0,.5)),false)<FortField.FAR and field.open[field.index(yard)]==1,"open ground has a planned walk to the hearth and needs no collision checks")

	# --- an Ember Runner crosses the platform and reaches the hearth
	p.position=FortGround.on(Vector3(-40,0,30),.1)
	w.recv_enemy(34001,"EmberRunner",FortGround.on(Vector3(34,0,6)),5000)
	var before:=w.fort_health
	await step(22.0,func():return w.fort_health<before)
	check(w.fort_health<before,"an Ember Runner finds its way onto the platform and burns the hearth (ended %s)"%str(w.enemies[34001].node.position.snapped(Vector3.ONE*.1)))
	clear_raid()

	# --- a walled yard with one gap: raiders use the gap and leave the walls alone
	var ids:Array[int]=[]
	for side in 4:
		for n in 4:
			if side==1 and n==1:continue
			var along:=-4.2+n*2.8
			var at:=yard+(Vector3(along,0,-6) if side==0 else (Vector3(6,0,along) if side==1 else (Vector3(along,0,6) if side==2 else Vector3(-6,0,along))))
			ids.append(wall(at,0.0 if side%2==0 else PI/2))
	for i in 4:await physics_frame
	p.position=FortGround.on(yard,.1)
	field.settle()
	var west:=FortGround.on(yard+Vector3(-15,0,0))
	check(field.kind[field.index(yard+Vector3(-6,0,.5))]==FortField.BREAK and field.owner.has(field.index(yard+Vector3(-6,0,.5))),"a new wall is read from its collider as something breakable")
	check(field.cost(field.index(west),true)<FortField.LEASH,"a dwarf inside a walled yard is still worth hunting")
	w.recv_enemy(34002,"Raider",west,5000)
	check(not FortHorde.looter(34002,w.enemies[34002]) and FortHorde.looter(34001,{"kind":"Raider"}),"three raiders in four hunt dwarves; the fourth is a looter")
	var raider:Dictionary=w.enemies[34002]
	var hp_before:=p.health;p.invulnerable=0
	var reached:=await step(30.0,func():return p.health<hp_before)
	p.invulnerable=100000
	var untouched:=true
	for id in ids:
		if not w.defenses.has(id) or w.defenses[id].hp<w.defenses[id].max_hp:untouched=false
	check(reached and untouched,"with a gap in the wall the raider walks round to the dwarf and leaves the wall alone (ended %s)"%str(raider.node.position.snapped(Vector3.ONE*.1)))
	clear_raid()

	# --- close the gap: now the wall is in the way, and it is the wall that gets hit
	var plug:=wall(yard+Vector3(6,0,-1.4),PI/2,20.0)
	ids.append(plug)
	for id in ids:w.defenses[id].hp=20.0
	for i in 4:await physics_frame
	field.settle()
	w.recv_enemy(34006,"Raider",west,5000);raider=w.enemies[34006]
	var struck:=await step(20.0,func():
		for id in ids:
			if not w.defenses.has(id) or w.defenses[id].hp<20.0:return true
		return false)
	check(struck and int(raider.get("act",0))==FortHorde.WALL,"with the yard sealed the raider batters the wall between it and the dwarf")
	hp_before=p.health;p.invulnerable=0
	reached=await step(40.0,func():return p.health<hp_before)
	p.invulnerable=100000
	check(reached,"once the wall falls the map is re-read and the raider comes through the breach")
	clear_raid()

	# --- looters make for the hearth even with a dwarf in reach of the map
	p.position=FortGround.on(Vector3(30,0,30),.1)
	for i in 3:await physics_frame
	field.settle()
	var start:=FortGround.on(Vector3(-30,0,0))
	w.recv_enemy(34009,"Raider",start,5000);w.recv_enemy(34010,"Raider",start+Vector3(0,0,2),5000)
	await step(4.0)
	var looter:Vector3=w.enemies[34009].node.position;var hunter:Vector3=w.enemies[34010].node.position
	check(looter.length()<start.length()-5.0 and hunter.distance_to(p.position)<(start+Vector3(0,0,2)).distance_to(p.position)-3.0,"the looter heads for the hearth while the hunter heads for the dwarf")
	clear_raid()

	# --- a dwarf nobody can reach is given up on
	p.position=FortGround.on(Vector3(-30,0,-20),9.0)
	field.settle()
	w.recv_enemy(34014,"Raider",FortGround.on(Vector3(-36,0,-20)),5000);raider=w.enemies[34014]
	await step(9.0,func():return float(raider.get("spurn_until",0.0))>w.clock)
	check(float(raider.get("spurn_until",0.0))>w.clock,"a raider stuck beneath an unreachable dwarf loses interest")
	clear_raid()

	# --- archers shoot dwarves, bombwings stay on the buildings
	p.position=FortGround.on(Vector3(-30,0,-20),.1)
	w._spawn_defense("Watchtower",FortGround.on(Vector3(-30,0,-32)),0,false)
	w.recv_enemy(34018,"FireArcher",FortGround.on(Vector3(-30,0,-40)),500);w.recv_enemy(34019,"Bombwing",FortGround.on(Vector3(-30,0,-40),5.8),500)
	check(w.raiders.aim(w.enemies[34018]).distance_to(p.position)<.1 and w.raiders.aim(w.enemies[34019]).distance_to(p.position)>5.0,"fire archers aim at a dwarf in range; bombwings keep to buildings")
	clear_raid()

	# --- the packed raid snapshot survives the trip
	w.recv_enemy(34030,"Sapper",Vector3(-123.4,2.5,88.1),321.0);w.enemies[34030].node.rotation.y=1.0;w.enemies[34030].attack=1.5;w.enemies[34030].fuse_at=w.clock+5
	var packets:=w.enemy_packets()
	w.enemies[34030].hp=1.0;w.enemies[34030].attack=0.0
	for packet in packets:w.recv_enemy_packet(packet)
	var back:Dictionary=w.enemies[34030]
	check(packets.size()==1 and packets[0].size()==FortWorld.SWARM_RECORD and back.target.distance_to(Vector3(-123.4,2.5,88.1))<.05 and absf(angle_difference(back.yaw,1.0))<.03 and is_equal_approx(back.hp,321.0) and absf(back.attack-1.5)<.06 and back.warning_armed,"a raider's place, facing, health and lit fuse survive the packed snapshot")
	clear_raid()

	# --- many raiders stay cheap
	p.position=FortGround.on(Vector3(0,0,14),.1)
	seed(34)
	for i in 400:
		var angle:=randf()*TAU;var radius:=randf_range(30,50)
		w.recv_enemy(35000+i,["Raider","Raider","EmberRunner","Brute","Raider","Prowler"][i%6],FortGround.on(Vector3(sin(angle)*radius,0,cos(angle)*radius)),5000)
	await step(1.0)
	var spent:=0
	for i in 60:
		w.clock+=1.0/30
		var began:=Time.get_ticks_usec();w._simulate_enemies(1.0/30);spent+=Time.get_ticks_usec()-began
		await physics_frame
	var each:=spent/60.0/1000.0
	print("HORDE34 400 raiders: %.2f ms a frame"%each)
	check(each<12.0,"four hundred raiders are simulated in a few milliseconds a frame")
	print("HORDE34_RESULT ","PASS" if failures==0 else "FAIL %d"%failures)
	main.multiplayer.multiplayer_peer.close();main.multiplayer.multiplayer_peer=OfflineMultiplayerPeer.new();main.queue_free();await process_frame;quit(1 if failures>0 else 0)
