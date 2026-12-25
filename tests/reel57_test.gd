extends SceneTree
# Fort 57: raiders reel, get knocked back, fly and get up again. The host's side and a client's side.
var failed:=0
var w:FortWorld
var p:FortPlayer
var next:=930000
const HOME:=Vector3(30,0,30)
func check(ok:bool,what:String)->void:
	print(("PASS " if ok else "FAIL ")+what)
	if not ok:failed+=1
func _initialize()->void:run.call_deferred()
func clear()->void:
	for id in w.enemies.keys():w.recv_enemy_dead(id)
	w.raiders.projectiles.clear()
func pass_time(seconds:float,each:=Callable())->void:
	for i in roundi(seconds*60):
		w.clock+=1/60.
		w._simulate_enemies(1/60.);w._animate_enemies(1/60.)
		if each.is_valid():each.call()
		if i%8==0:await physics_frame
func add(kind:String,offset:=Vector3(0,0,1.5),elite:="",camp:=-1)->Dictionary:
	next+=1
	w.recv_enemy(next,kind,FortGround.on(p.position+offset,3. if kind in ["Ashwing","Bombwing"] else 0.),5000.,camp,elite)
	return w.enemies[next]
func blow(e:Dictionary,kind:String,power:=2.)->void:
	FortReel.react(w,[int(e.node.get_meta("enemy_id"))],kind,p.position,power)
func gap(a:Vector3,b:Vector3)->float:return Vector2(a.x-b.x,a.z-b.z).length()
func run()->void:
	FortSave.test_directory="res://build/test_save_reel57"
	seed(57)
	var main:Node=load("res://scenes/main.tscn").instantiate();root.add_child(main);main._solo()
	while main.world==null or main.world.local_player()==null:await process_frame
	w=main.world;w.autosave_enabled=false;w.set_process(false);w.set_physics_process(false)
	await create_timer(.3).timeout
	p=w.local_player();p.set_physics_process(false);w.recv_teleport(1,FortGround.on(HOME),false);p.invulnerable=0.;p.health=p.max_health
	w.is_night=true;w.wave=1
	await physics_frame
	w.horde.field.settle()
	# What each kind makes of it.
	var e:=add("Raider");blow(e,"stagger",1.)
	check(e.reel.kind=="stagger" and FortReel.helpless(e,w.clock) and e.stun<.35,"a light blow staggers for a moment")
	await pass_time(.4);check(not e.has("reel") and not FortReel.helpless(e,w.clock),"and it is over at once")
	clear();e=add("Raider");var from:Vector3=e.node.position;blow(e,"knock",2.)
	await pass_time(.7);var far:=gap(from,e.node.position)
	check(far>2. and far<4.5,"a knock drives it back several metres (%.1f)"%far)
	clear();e=add("Raider");from=e.node.position;blow(e,"launch",3.)
	var peak:=[0.];var ends:=float(e.reel_until)-w.clock
	await pass_time(ends-.05,func():peak[0]=maxf(peak[0],FortReel.lift(e)))
	check(peak[0]>=1.55 and peak[0]<=2.25,"a launch throws it %.2f m up"%peak[0])
	check(ends>1.25 and ends<1.65,"helpless for %.2f s"%ends)
	check(gap(from,e.node.position)<3.2 and absf(e.node.position.y-FortGround.height(e.node.position.x,e.node.position.z))<.05,"the host keeps it on the ground, not far off")
	await pass_time(.15);check(not e.has("reel") and e.visual.transform.is_equal_approx(Transform3D.IDENTITY),"it stands as before when it is over")
	for row in [["Brute","launch","knock"],["Shieldguard","knock","stagger"],["Thornshield","launch","knock"],["Stonebear","stagger","flinch"],["Chieftain","knock","stagger"],["Colossus","launch","flinch"],["Vargan","launch","flinch"],["Emberdrake","launch","flinch"],["Ashwing","launch","knock"],["Rabbit","launch","knock"],["Yak","launch","stagger"]]:
		clear();e=add(row[0]);blow(e,row[1],3.)
		check(e.reel.kind==row[2] and (row[2]!="flinch" or not FortReel.helpless(e,w.clock)),"%s: %s becomes %s"%row)
		if row[2]=="flinch" and row[0]!="Stonebear":check(e.stun==0. and not e.has("impulse"),"%s keeps its ground and its attack"%row[0])
	clear();e=add("Raider",Vector3(0,0,1.5),"Frenzied");blow(e,"launch",3.);check(e.reel.kind=="knock","a champion is not thrown into the air")
	# Interrupts.
	clear();e=add("Raider",Vector3(0,0,1.));await pass_time(.12)
	check(e.has("swing_target"),"a raider beside a dwarf starts a swing");blow(e,"stagger",1.);p.health=p.max_health
	check(not e.has("swing_target"),"a stagger calls it off");await pass_time(.25);check(p.health==p.max_health,"nothing lands meanwhile")
	await pass_time(3.);check(p.health<p.max_health,"but it attacks again afterwards")
	clear();p.health=p.max_health;e=add("Raider",Vector3(0,0,1.))
	for i in 24:
		if w.enemies.is_empty():break
		blow(e,"stagger",1.);await pass_time(.25)
	check(p.health<p.max_health,"endless light blows do not hold a raider for ever")
	clear();p.health=p.max_health;e=add("Briarhart",Vector3(0,0,7.));e.vale_next=0.;await pass_time(.1)
	check(e.has("vale_cast"),"a briarhart winds up its charge");blow(e,"stagger",1.);check(e.has("vale_cast"),"a poke does not stop it")
	blow(e,"knock",2.);check(not e.has("vale_cast"),"a knock does")
	clear();e=add("Thornseer",Vector3(0,0,7.));e.cool=0.;await pass_time(.1)
	check(e.has("briar_cast"),"a thornseer casts");blow(e,"launch",3.);check(not e.has("briar_cast") and e.has("reel"),"a launch breaks the spell")
	await pass_time(4.);check(e.has("dest") and not FortReel.helpless(e,w.clock),"and the legion takes it back")
	# Juggling.
	clear();e=add("Raider");blow(e,"launch",3.);var most:=0.;var pops:=0
	for i in 8:
		await pass_time(.3);var before:float=e.reel.get("t",0.) if e.has("reel") else INF
		blow(e,"stagger",1.);most=maxf(most,FortReel.lift(e))
		if e.has("reel") and e.reel.t<before:pops+=1
		if pops>=FortReel.POPS:break
	await pass_time(.25);most=maxf(most,FortReel.lift(e));check(pops==3 and most<2.7,"struck in the air it pops up three times, never higher than %.1f m"%most)
	blow(e,"launch",3.);check(e.reel.t>.2,"a fourth blow does not");await pass_time(1.6);check(not FortReel.helpless(e,w.clock),"and it comes down")
	# Walls, gates, the edge of the map, slopes.
	for row in [["Barricade"],["MetalWall"],["Gatehouse"]]:
		clear();var at:=FortGround.on(HOME+Vector3(0,0,4.));w._spawn_defense(row[0],at,0,false)
		var d:Dictionary=w.defenses.values()[-1];d.erase("work")
		if row[0]=="Gatehouse":d.gate_open=0.;d.gate_target=0.;FortGates.pose(d)
		for i in 4:await physics_frame
		w.horde.field.mark(at,5.);w.horde.field.settle()
		for i in 5:
			var foe:=add("Raider",Vector3(i*.3-.6,0,2.2));w._damage_enemy(next,1.,Vector3(0,0,4.5));blow(foe,"knock" if i%2 else "launch",5.6)
		await pass_time(1.7)
		var shut:bool=row[0]!="Gatehouse" or not FortGates.passable(d)
		check(shut and w.enemies.values().all(func(o):return o.node.position.z<at.z),"%s: nobody is thrown through"%row[0])
		w.recv_remove_defense(w.defenses.keys()[-1])
	for i in 4:await physics_frame
	w.horde.field.settle()
	clear();var edge:=w.frontier_radius()-1.4
	w.recv_teleport(1,FortGround.on(Vector3(edge-1.4,0,0)),false);e=add("Raider",Vector3(1.4,0,0));w._damage_enemy(next,1.,Vector3(4.5,0,0));blow(e,"knock",5.6);await pass_time(.7)
	check(Vector2(e.node.position.x,e.node.position.z).length()<w.frontier_radius(),"nor over the edge of the map")
	clear();FortGround.home_override=FortGround.HOME
	# Inside the keep it slides over the floor, not under it.
	w.recv_teleport(1,Vector3(4,FortCastle.BASE,2),false);e=add("Raider",Vector3(0,0,1.5));e.node.position.y=FortCastle.BASE+.02;blow(e,"launch",3.);await pass_time(1.3)
	check(absf(e.node.position.y-FortCastle.BASE)<.12,"on a castle floor it stays on the floor (%.2f)"%(e.node.position.y-FortCastle.BASE))
	# Fliers: pushed, but flying on.
	w.recv_teleport(1,FortGround.on(HOME),false);clear();e=add("Ashwing",Vector3(0,0,2.));from=e.node.position;blow(e,"launch",3.);await pass_time(.7)
	check(gap(from,e.node.position)>1. and absf(e.node.position.y-from.y)<.1,"a flier is pushed and keeps its height");await pass_time(1.);check(e.moving,"and flies on")
	# The last blow, in the air.
	clear();e=add("Raider");blow(e,"launch",3.);await pass_time(.3);var body:Node3D=e.node;e.hp=1.;w._damage_enemy(next,50.,Vector3(0,1,1));check(not w.enemies.has(next) and is_instance_valid(body),"killed in the air it leaves a body")
	# A client: only messages and position packets.
	clear();e=add("Raider");var id:=next;blow(e,"launch",3.);var packets:=[]
	for i in 20:
		await pass_time(.08);packets.append(w.enemy_packets()[0] if w.enemy_packets().size()>0 else PackedByteArray())
	var landed:Vector3=e.node.position
	clear();e=add("Raider");e.node.set_meta("enemy_id",id);w.enemies.erase(next);w.enemies[id]=e
	var peer:=ENetMultiplayerPeer.new();peer.create_client("127.0.0.1",1)
	var old:=w.multiplayer.multiplayer_peer;w.multiplayer.multiplayer_peer=peer
	check(not w.multiplayer.is_server(),"(playing the client now)")
	w.receive("recv_reel",[[id,424242],"launch",p.position,3.]);var high:=0.
	for packet in packets:
		if not packet.is_empty():w.recv_enemy_packet(packet)
		for k in 5:w.clock+=.016;w._animate_enemies(.016);high=maxf(high,FortReel.lift(e))
	check(high>1.5 and not e.has("reel") and gap(e.node.position,landed)<.4,"a client shows the same flight and ends where the host does")
	w.receive("recv_reel",[[id],"pop",p.position,1.]);check(e.reel.kind=="launch","a late joiner copes with a blow in the middle of a juggle")
	w.multiplayer.multiplayer_peer=old
	print("REEL57 ","OK" if failed==0 else "FAILED %d"%failed)
	quit(1 if failed else 0)
