extends SceneTree
var w:FortWorld
var p:FortPlayer
var fails:=0
var cam:Camera3D
var out:="res://build/roads/"
var shoot:=false
func _initialize()->void:run.call_deferred()
func check(ok:bool,what:String)->void:
	print("PASS " if ok else "FAIL ",what)
	if not ok:fails+=1
func action(held:=false)->void:
	w.clock+=1.
	w.request_action("interact",{"held":held})
func snap(tag:String,at:Vector3,look:Vector3)->void:
	if not shoot:return
	cam.position=at;cam.look_at(look)
	for i in 28:await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out+tag+".png")
	print("SHOT ",tag)

func run()->void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):out=a.trim_prefix("--out=").trim_suffix("/")+"/"
		if a=="--shoot":shoot=true
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	var main:Node=load("res://scenes/main.tscn").instantiate()
	root.add_child(main);main._solo()
	w=main.world;w.autosave_enabled=false;w.set_process(false)
	p=w.local_player();p.set_physics_process(false);w.phase_time=145.
	p.hide();w.hud.hide();w.readability.hide()
	cam=Camera3D.new();cam.fov=53;w.add_child(cam);cam.current=true
	w.expedition.configure(7240)
	if DisplayServer.get_name()!="headless":
		for i in 6:await process_frame
	var roads:=w.roads
	var trail:=roads.trails
	var pts:=p.xp
	var home:Vector3=w.progression.sites[6].node.global_position
	p.position=home
	action()
	check(roads.level(6)==0,"guarded town cannot be allied")
	for id in w.enemies.keys():
		if w.enemies[id].get("camp",-1)==6:w.recv_enemy_dead(id)
	w.shared.crystal=10
	action()
	check(roads.level(6)==1 and w.build_tabs()[-1]=="TOWN","rescue unlocks the settlement page")
	p.position=roads.board(6)+Vector3.RIGHT*1.65
	action(true)
	check(roads.jobs.is_empty(),"holding a previous interaction cannot accept a contract")
	action()
	check(roads.jobs.has(6) and roads.jobs[6].task=="wood","a press at the board accepts the first job")
	var cache:=FortSave.capture(w)
	check(FortSave.validate(cache)=="","quest checkpoint validates")
	roads.jobs.clear()
	roads.receive(cache.world.roads,true)
	check(roads.jobs.has(6),"accepted quests return after load")
	for id in w.resource_nodes:
		var node:Dictionary=w.resource_nodes[id]
		if node.kind!="wood" or node.amount==0 or node.get("axe",1)>1:continue
		p.position=node.node.position+Vector3.BACK*1.6
		w._gather(1,id)
		if roads.complete(6):break
	check(roads.complete(6),"real gathering counts toward the objective")
	var wallet:=int(w.shared.get("gold",0))
	action()
	check(roads.level(6)==1,"cannot turn in from a distant harvest")
	p.position=roads.board(6)+Vector3.RIGHT*1.65;action()
	check(roads.level(6)==2 and int(w.shared.gold)>wallet and p.xp!=pts,"board pays gold and XP, promotes the village")
	var earned:=int(w.shared.gold)
	action(true)
	check(w.shared.gold==earned and not roads.jobs.has(6),"holding E cannot spend or duplicate a reward")
	action()
	var b:=w.pieces
	var count:=b.pieces.size()
	var fields:=[b.key(b.DECK,10,0,0),b.key(b.DECK,11,0,0),b.key(b.DECK,12,0,0)]
	for k in fields:b.recv_piece(k,"Foundation",0,400.)
	roads.recount()
	check(roads.complete(6),"new buildings count")
	b.recv_piece_gone(fields[2],"");action()
	check(roads.level(6)==2 and not roads.complete(6),"removed foundations cannot be cashed in")
	b.recv_piece(fields[2],"Foundation",0,400.)
	action()
	check(roads.level(6)==3 and b.pieces.size()==count+3,"construction opens the market")
	action()
	p.position=Vector3.ZERO
	w.wave=6;w.progression.tick()
	check(w.progression.sites[6].opened and not w.progression.guarded(6),"the village stays rescued across distant nights")
	for k in fields:b.recv_piece_gone(k,"")
	for n in 4:
		trail.start()
		check(trail.live() and trail.current.kind==n,"event %d found an open site"%n)
		if not trail.live():break
		var e:=trail.current
		var point:Vector3=e.points[0]
		p.position=point+Vector3.BACK
		if shoot:
			w.is_night=n==0 or n==3
			for i in 50:FortVista.update_light(w,.25,.43)
			if n==0:
				w.is_night=false;action();w.is_night=true
			var center:Vector3=(e.points[0]+e.points[1]+e.points[2])/3. if e.points.size()==3 else point
			var eye:Vector3=[Vector3(-8,4,13),Vector3(-2.1,2.35,3.4),Vector3(-4.1,2.3,5.2),Vector3(-4,3.2,9)][n]
			for angle in 8:
				var place:=center+eye.rotated(Vector3.UP,angle*PI/4.)
				await snap("event%d_%d"%[n,angle],place,center+Vector3.UP*1.46)
			w.is_night=false
		var gold:=int(w.shared.gold)
		check(FortSave.validate(FortSave.capture(w))=="","event %d can be saved"%n)
		match n:
			0:
				if not e.mask:action()
				w.phase_time-=36;trail.tick()
				check(e.mask==0,"the lantern run can be retried after expiry")
				for here in e.points:
					p.position=here+Vector3.BACK;action()
			1:
				action();check(trail.leader()==p.class_id,"the guide is identified by dwarf slot")
				p.health=0;trail.tick();p.health=p.max_health
				check(trail.leader()==-1,"downed guides return their escort")
				action();p.position=Vector3.ZERO;trail.tick()
			2:
				p.carrying.wood=1;action()
				check(trail.live() and p.carrying.wood==1,"no partial wagon charge")
				p.carrying.wood=5;action()
				check(p.carrying.wood==2,"the traveller pays exactly three wood")
			3:
				var melody:=trail.order()
				p.position=e.points[melody[2]]+Vector3.BACK
				action();check(e.mask==0,"wrong note resets melody")
				for j in melody:
					p.position=e.points[j]+Vector3.BACK;action()
		check(not trail.live() and w.shared.gold>gold and trail.finished==n+1,"event %d pays once"%n)
		if trail.live():trail.reset(0.)
	p.position=roads.board(6)+Vector3.RIGHT*1.65
	check(roads.complete(6),"a roadside rescue earns festival status")
	action()
	check(roads.level(6)==4 and roads.offer(6).task=="post","a new contract starts after the landmark")
	var k:=b.key(b.FILL,8,-3,0)
	check("Coppercross" in b.reason("ClockTower",k,0),"host requires rank from the matching village")
	b.recv_piece(k,"HarvestMill",0,440.)
	b.recv_piece(b.key(b.FILL,9,-3,0),"HarvestMill",0,440.)
	var stock:=int(w.shared.wood)
	roads.dawn();roads.dawn()
	check(w.shared.wood==stock+12,"one delivery per design per dawn")
	for visit in 25:
		p.position=roads.board(6)+Vector3.RIGHT*1.65
		action()
		var job:=roads.job(6)
		if job.task=="build":
			# Add real ledger rows until the net build target is reached.
			for j in job.goal:b.recv_piece(b.key(b.DECK,visit+20,j,0),"Foundation",0,400.)
		elif job.task=="post":
			p.position=Vector3.ZERO;w.clock+=1.;roads.tick()
			p.position=roads.board(6)+Vector3.RIGHT*1.65
		else:roads.credit(job.task,job.goal)
		action()
	check(roads.level(6)==29,"repeatable jobs continue beyond the authored stages")
	var saved:=FortSave.capture(w)
	check(FortSave.validate(saved)=="","long-lived villages and buildings save together")
	saved.world.roads.jobs[6]={"task":"invented"}
	check(FortSave.validate(saved)!="","invalid contracts do not load")
	main.queue_free()
	var end:=Time.get_ticks_msec()+400
	while Time.get_ticks_msec()<end:await process_frame
	print("ROADS39_RESULT ","PASS" if fails==0 else "FAIL"," failures=",fails)
	quit(1 if fails else 0)
