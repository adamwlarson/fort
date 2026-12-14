extends SceneTree
## End-to-end city, population, trophies, railway and checkpoint coverage.
var p:FortPlayer
var w:FortWorld
var failures:=0
func _initialize()->void:run.call_deferred()

func check(ok:bool,msg:String)->void:
	if not ok:failures+=1
	print("PASS " if ok else "FAILED ",msg)

func step(n:int)->void:
	for i in n:await physics_frame

func key(k:int)->void:
	var ev:=InputEventKey.new();ev.physical_keycode=k;ev.keycode=k;ev.pressed=true
	Input.parse_input_event(ev)
	await step(2)
	ev=ev.duplicate();ev.pressed=false;Input.parse_input_event(ev)
	await step(2)

func click(b:Button)->void:
	var ev:=InputEventMouseButton.new();ev.position=b.get_global_rect().get_center()
	ev.button_index=MOUSE_BUTTON_LEFT;ev.pressed=true;root.push_input(ev,true)
	ev=ev.duplicate();ev.pressed=false;root.push_input(ev,true)
	await step(2)

const B:=preload("res://scripts/fort_kingdom_book.gd")
var k
func send(cmd:String,arg:=0,cell:=Vector2i.ZERO,face:=0,dye:=0)->void:
	w.clock+=1.;k.send(cmd,arg,cell,face,dye)
func stock()->void:
	for item in B.PRICE:
		for name in item:w.shared[name]=2000
	w.shared.cinder=50
func run()->void:
	if not "--fort-test" in OS.get_cmdline_user_args():quit(1);return
	FortSave.test_directory="res://build/perf50/save-"+str(Time.get_ticks_usec())
	FortGround.home_override=FortGround.HOME;seed(3434)
	var main:Node=load("res://scenes/main.tscn").instantiate()
	root.add_child(main);main._solo()
	w=main.world;p=w.local_player();w.autosave_enabled=false;k=w.kingdom
	await step(14);w.set_process(false);p.set_physics_process(false)
	var old:=FortSave.capture(w);old.world.erase("kingdom");old.build="49"
	check(FortSave.validate(old)=="","old expedition needs no charter")
	await key(KEY_Y);check(k.ui.panel.visible and w.menu_open,"Y opens the charter")
	await click(k.ui.primary)
	print("START PLOTS ",k.ui.slots)
	check(k.ui.choosing and not k.ui.slots.is_empty(),"fresh expeditions can charter land")
	if k.ui.slots.is_empty():quit(1);return
	w.shared.wood=2;w.shared.stone=0
	var cell:Vector2i=k.ui.cell
	send("plan",1,cell);send("plan",0,Vector2i.ZERO);send("plan",0,cell,0,6)
	check(k.s.plots.is_empty(),"locked buildings, occupied land and unearned paints rejected")
	await key(KEY_R);w.clock+=1.;await click(k.ui.primary)
	check(k.s.plots.size()==1 and not k.ui.panel.visible,"click reserves land once")
	if k.s.plots.is_empty():quit(1);return
	var lot:Dictionary=k.s.plots[0]
	check(lot.face==1 and lot.paid=={"wood":2} and w.shared.wood==0,"rotation and partial deposit")
	send("plan",0,cell)
	check(k.s.plots.size()==1 and k.covers(B.at(lot),0.),"duplicate refused and site protected")
	var saved:=FortSave.capture(w)
	check(FortSave.validate(saved)=="","partial payment survives capture")
	var bad:=saved.duplicate(true);bad.world.kingdom.plots[0].paid.stone=9999
	check(FortSave.validate(bad)!="","broken deposit rejected")
	var swap:Vector2i=k.available(0).back()
	send("move",0,swap,2)
	check(lot.cell==swap and lot.face==2 and lot.paid=={"wood":2} and not k.covers(B.q(cell),0.),"district moves preserve deposits and free the original site")
	send("move",0,Vector2i.ZERO,1)
	check(lot.cell==swap,"cannot move onto the Hearth")
	stock();p.position=B.pole(lot)
	for i in 12:
		w.clock+=1.;w.player_interact(p,true)
	check(k.has(0) and k.beds()==2 and k.s.people.has(0),"three construction stages welcome Bryn")
	if not k.has(0):quit(1);return
	k.ui.open()
	await click(k.ui.move_btn);w.clock+=1.
	check(k.ui.choosing and k.ui.moving,"charter offers relocation")
	await click(k.ui.primary)
	check(k.s.plots.size()==1 and lot.cell!=swap and k.s.people[0]==0,"relocated hall keeps its builder")
	send("hire",1);send("hire",5);send("hire",2)
	check(k.s.people.size()==2,"jobs and beds required")
	var walker:Node3D=k.art.population.folk[0].body
	var pos:=walker.position
	w.phase_time=w.day_length()*.18
	for i in 70:k.tick(.041)
	check(walker.position.distance_to(pos)>.25,"resident travels to gallery")
	w.set_hearth_level(3);w.phase_time=120.
	for id in range(1,12):
		var options:Array=k.available(id)
		if options.is_empty():push_error("No plots for "+B.NAME[id]);quit(1);return
		send("plan",id,options.front(),0,1)
		check(k.index(id)>=0,"charter "+B.NAME[id])
		if k.index(id)<0:quit(1);return
		var site:Dictionary=k.s.plots[k.index(id)]
		if id==1:
			w.clock+=5.;k.tick(.1);check(site.labor==1,"builder assists funded work")
		while site.step<3:
			k.work(site,1,B.need(id))
		k.sync()
	check(k.beds()==6 and k.has(11),"mine and city complete")
	for i in [2,4,12,13]:send("hire",i)
	check(k.s.people.size()==6 and k.vacancy()==-1,"legendary and underground jobs")
	for i in 4:send("trade")
	check(k.s.trade==3,"caravan lots shared and limited")
	send("honor",4);check(not k.lava(),"unearned skull rejected")
	w.vaults.deep.bank.clears=1;w.vaults.deep.bank.level=1;w.vaults.deep.bank.banks=1
	send("honor",4);check(k.lava() and k.dye(6),"Orrox lights the forge and unlocks Dragonfire")
	send("finish",0,Vector2i.ZERO,0,6)
	check(k.s.plots[0].style==6,"change an existing district’s finish")
	var before:int=w.shared.cinder
	send("armor");check(w.shared.cinder==before,"no remote smithing")
	p.position=B.pole(k.s.plots[k.index(2)])
	for i in 4:send("armor",0)
	check(w.smith.book(p).wear.get(0)==36 and w.shared.cinder==before-3,"forge, equip and upgrade to rank three")
	check(FortSmith.valid(w.smith.profiles),"armor uses saved inventory")
	for tab in 6:
		k.ui.open(tab,0)
		for i in k.ui.COUNT[tab]:k.ui.select(tab,i)
		k.ui.close()
	send("ride");check(not k.local(),"railway requires station")
	p.position=B.pole(k.s.plots[k.index(9)])
	var back:=p.position
	send("ride")
	check(k.local() and k.underway(1) and not w.hud.visible,"board the train")
	if not k.local():quit(1);return
	var station:Vector2i=k.s.plots[9].cell
	w.clock+=1.;k.send("move",9,k.available(9).front())
	check(k.s.plots[9].cell==station,"station cannot move while passengers are away")
	var copy:=FortSave.capture(w)
	check(copy.characters[p.class_id].position==back and copy.world.kingdom==k.s,"train checkpoint returns to surface")
	w.clock+=9.;k.tick(.1)
	check(k.underground_valid(1,p.position) and not k.underground_valid(1,back),"safe railway arrival")
	p.position=k.mineral(5)
	var ore:int=w.shared.aether
	for i in 2:w.clock+=1.;w.player_interact(p)
	check(w.shared.aether==ore+3 and k.s.seams==32,"ore cannot be mined twice")
	var error:=FortSave.write_slot("slot1",w)
	print("SAVE ",error," / ",FortSave.validate(FortSave.capture(w)))
	var read:=FortSave.read_slot("slot1")
	check(error=="" and read.error=="" and read.data.world.kingdom==k.s,"full kingdom save roundtrip")
	w.clock+=1.
	await key(KEY_ESCAPE)
	check(p.position==back and not k.local() and w.hud.visible,"surface restored")
	var income:Dictionary=k.daily()
	var gold:int=w.shared.gold;k.dawn()
	check(w.shared.gold==gold+income.gold and k.s.trade==0 and k.s.seams==0,"dawn production, new caravan and seams")
	send("ride");w.is_night=true;k.tick(.2)
	check(not k.local() and p.position==back,"night recalls passengers")
	if read.error=="":
		var expected:Dictionary=k.s.duplicate(true)
		main.queue_free();await step(4)
		main=load("res://scenes/main.tscn").instantiate();root.add_child(main)
		main.pending_save=read.data;main._solo();w=main.world;w.autosave_enabled=false;k=w.kingdom
		await step(4)
		check(k.s==read.data.world.kingdom and k.has(11) and k.s.people==expected.people and not k.local(),"restart restores districts, work and jobs")
	print("KINGDOM50_RESULT ","PASS" if failures==0 else "FAIL"," failures=",failures)
	main.queue_free();await step(4);quit(failures)
