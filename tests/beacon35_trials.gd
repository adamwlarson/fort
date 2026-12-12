extends SceneTree
# Optional host simulation for first-night tuning. Run with --fixed-fps 60
# --script res://tests/beacon35_trials.gd -- --fort-test <seed> <role> <towers> <party> [guided] [wood reserve].
# Same fixed positions and supplies on every run. No dashing or tactical movement.
func _initialize()->void:run.call_deferred()

func run()->void:
	var args:=OS.get_cmdline_user_args()
	if args.size()<5 or args[0]!="--fort-test":
		push_error("Pass --fort-test <seed> <role> <towers> <party> [guided] [wood reserve]")
		quit(1);return
	var value:=int(args[1])
	var role:=int(args[2])
	var towers:=int(args[3])
	var party:=int(args[4])
	var guided:=args.size()>5 and args[5]=="guided"
	seed(value)
	var main:Node=load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main._on_class_selected(role)
	main._solo()
	var w:FortWorld=main.world
	w.autosave_enabled=false
	w.expedition.configure(value)
	w.encounters.unlock(1)
	if w.pieces.pieces.is_empty():w.pieces.starter()
	for i in range(1,party):w.recv_player(i+1,{"name":"Helper","class":(role+i)%8})
	for i in party:
		var dwarf:FortPlayer=w.players[i+1]
		dwarf.position=Vector3(1.65,.6,1.98).rotated(Vector3.UP,i*TAU/party)
		dwarf.target_position=dwarf.position
	var reserve:=int(args[6]) if args.size()>6 else (12 if guided else 24)
	w.shared.wood=reserve
	w.shared.stone=12
	for i in towers:
		var site:=w.construction.flank() if guided else Vector3(4,.6,-8.5 if i==0 else 8.5)
		if not site.is_finite():
			push_error("No legal tower site")
			quit(1);return
		w._spawn_defense("Watchtower",site,0,false)
	for i in 40:await process_frame
	seed(value)
	w.director.rng.seed=value
	w._advance_phase()
	Input.action_press("repair");Input.action_press("attack")
	var window:=0.0;var longest:=0.0;var ticks:=0;var false_calls:=0
	while w.is_night and not w.ended and ticks<5500:
		ticks+=1
		if ticks%6==0:
			var crowd:=0
			for e in w.enemies.values():
				if e.get("camp",-1)==-1 and e.node.position.length()<6:crowd+=1
			if crowd>0 and w.director.status().begins_with("BREATHER"):false_calls+=1
			for id in w.players:
				var p:FortPlayer=w.players[id]
				var near:=w._nearest_enemy(p.position,10)
				if near<0 or p.health<=0:continue
				var aim:Vector3=w.enemies[near].node.position-p.position
				p.look_yaw=atan2(-aim.x,-aim.z)
				if id!=1:
					w.server_action(id,"attack",{"direction":p.aim_direction()})
					w.server_action(id,"repair",{})
				if p.ability_cooldown<=0 and ((p.role_id==0 and crowd>=4) or (p.role_id==1 and p.health<82) or p.role_id==2):
					w.server_action(id,"ability",{})
		await process_frame
		if w.director.status().begins_with("BREATHER"):window+=1.0/60
		else:window=0
		longest=maxf(longest,window)
	var d:=w.director.metrics
	print("TRIAL ",JSON.stringify({"reserve":reserve,"layout":"guide" if guided else "split","seed":value,"role":role,"party":party,"towers":towers,"remaining":w.fort_health,"hold":snappedf(w.director.elapsed,.1),"repair_window":snappedf(longest,.1),"false_calls":false_calls,"downs":d.downs,"spawns":d.spawned,"kills":d.killed,"wood":d.repair_wood}))
	main.queue_free()
	await process_frame;await process_frame
	quit(0 if ticks<5500 and false_calls==0 else 1)
