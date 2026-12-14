extends SceneTree
## End-to-end gear, input, progression and checkpoint coverage.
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

const C:=FortSmith.C
var shops:Array[int]=[]

func smith(cmd:String,id:int,arg:int,fid:int,expected:=true)->void:
	var revision:int=w.smith.book(p).rev
	w.clock+=1.
	w.server_action(p.peer_id,"smith",{"cmd":cmd,"id":id,"arg":arg,"fid":fid,"rev":revision})
	if (w.smith.book(p).rev==revision+1)!=expected:check(false,"%s id %d arg %d station %d   %s"%[cmd,id,arg,fid,w.toast_text])

func visit(index:int)->void:
	p.position=w.home.items[shops[index]].pos+Vector3.BACK*1.88

func run()->void:
	if not "--fort-test" in OS.get_cmdline_user_args():quit(1);return
	FortSave.test_directory="res://build/perf46/save-"+str(Time.get_ticks_usec())
	FortGround.home_override=FortGround.HOME;seed(3434)
	var main:Node=load("res://scenes/main.tscn").instantiate()
	root.add_child(main);main._solo()
	w=main.world;p=w.local_player();w.autosave_enabled=false
	await step(12)
	p.set_physics_process(false);w.set_process(false)
	var ui=w.hud.outfitter
	var health:=p.max_health
	var legacy:=FortSave.capture(w);legacy.world.erase("smith")
	check(FortSave.validate(legacy)=="","legacy save without smith data")
	p.position=FortHearthGrowth.workshop(w)+Vector3.RIGHT
	w.open_forge()
	await key(KEY_I)
	check(ui.visible and not w.forge_open,"workshop shortcut hands focus to equipment")
	await key(KEY_I)
	await key(KEY_I)
	check(ui.visible and w.menu_open and not ui.primary.disabled,"I opens free day-one gear patterns near workshop")
	var timber:int=w.shared.wood
	await click(ui.pin)
	check(ui.pinned.get("id")==0,"pin a recipe")
	await click(ui.primary)
	check(p.max_health==health+10 and w.shared.wood==timber-6,"click craft spends shared stock and equips helm")
	check(ui.pinned.is_empty(),"craft clears matching pin")
	w.clock+=1.;await click(ui.swap)
	check(p.max_health==health and w.smith.book(p).owned.has(0),"unequip retains owned item")
	w.clock+=1.;await click(ui.swap)
	check(p.max_health==health+10,"equip again from wardrobe")
	await key(KEY_ESCAPE);check(not w.menu_open,"Escape releases the menu")
	var stock:=w.shared.duplicate()
	smith("craft",0,0,0,false)
	smith("craft",9,0,0,false)
	smith("craft",-1,0,0,false)
	smith("process",72,0,0,false)
	smith("enchant",0,-1,0,false)
	smith("dye",0,99,0,false)
	smith("improve",0,1,0,false)
	check(w.shared==stock,"locked, stale and invalid requests are atomic")
	for mat in GameData.RESOURCES:w.shared[mat]=3500
	for id in [1,2,3]:smith("craft",id,0,0)
	check(p.boons.has("builder") and p.boons.work==32,"four Builder pieces activate both bonuses")
	p.invulnerable=0;var hp:=p.health
	w._set_health(p.peer_id,hp-25)
	check(is_equal_approx(p.health,hp-24),"guard mitigates damage")
	for key_id in w.resource_nodes:
		if w.resource_nodes[key_id].node.position.length()<53.:w.recv_resource(key_id,0,false)
	p.position=Vector3(-17,.5,12);p.look_yaw=0
	smith("craft",4,0,0,false)
	var menu=w.hud.house
	await key(KEY_O);await click(menu.groups[3])
	check(menu.open and menu.selected=="Bench","build menu exposes eight workshops")
	for i in 8:
		var key_id:int=w.home.next_id
		w.clock+=1.
		if i==0:await click(menu.place)
		else:menu.tool.begin(C.STATIONS[i],0)
		menu.tool.suggest();menu.tool.update()
		if menu.tool.report.get("why","")!="":check(false,menu.tool.report.why);quit(1);return
		menu.tool.commit();await step(2)
		check(w.home.items.has(key_id) and w.home.items[key_id].get("saved_timber",false),"place "+C.NAMES[i]+" with builder discount")
		if not w.home.items.has(key_id):quit(1);return
		shops.append(key_id)
		p.position=Vector3(-17.+((i+1)%4)*4.,.5,12.+((i+1)/4)*5.)
	p.position=Vector3(20,1,-15)
	var before:=w.shared.duplicate()
	smith("process",0,0,shops[2],false)
	check(w.shared==before,"remote processing never spends materials")
	visit(2)
	w.clock+=1.;menu.station(shops[2])
	check(ui.visible and ui.tab==1,"Smelter opens at refining")
	await click(ui.primary)
	check(w.shared.get("copper")==4,"refine copper to crew stock")
	ui.close_panel()
	smith("process",1,0,shops[2],false)
	smith("improve",0,1,shops[2],false)
	w.set_hearth_level(3)
	w.progression.unlocked.append("Stormstring")
	check(C.ancient(w),"mithril stays learned after a sanctum reset")
	smith("process",1,0,shops[2])
	check(w.shared.get("mithril")==3,"ancient smelting")
	visit(3);smith("process",2,0,shops[3]);smith("process",3,0,shops[3])
	visit(5);smith("process",4,0,shops[5]);smith("process",5,0,shops[5]);smith("process",6,0,shops[5])
	check(w.shared.get("leather")==7 and w.shared.get("pigment")==14 and FortCooking.has(p,"fleet"),"both hides, two pigments and cordial")
	visit(1);smith("craft",9,0,shops[1],false);smith("craft",0,1,shops[1],false)
	for mat in C.REFINED:w.shared[mat]=3500
	for i in 8:
		visit(i)
		if i==0:
			w.clock+=1.;menu.station(shops[0])
			await click(ui.tabs[4]);await click(ui.primary)
			check(w.smith.tier(shops[0])==2,"station UI upgrades the nearby workbench")
			ui.close_panel()
		else:smith("improve",0,1,shops[i])
		smith("improve",0,2,shops[i])
		check(w.smith.tier(shops[i])==3,"master "+C.NAMES[i])
	visit(2);smith("process",7,0,shops[2],false)
	for i in [6,7,8]:w.roads.ranks[i]=1
	w.expedition.tales.progress["rime"]=99;w.expedition.bosses_defeated=1
	smith("process",7,0,shops[2])
	for f in 6:
		for s in 9:
			var id:=f*9+s
			var shop:int=C.SHOP[s]
			visit(shop)
			var level:int=w.smith.book(p).owned.get(id,[0])[0]
			for rank in range(level,3):smith("craft",id,rank,shops[shop])
		check(p.boons.has(["builder","lantern","blink","ice","dragon","wild"][f]),"complete "+C.SETS[f])
	check(w.smith.book(p).owned.size()==54,"all 54 patterns crafted and ranked up")
	var iron:int=w.shared.iron
	visit(4);smith("enchant",45,2,shops[4])
	check(w.shared.iron==iron-2,"master enchanting table halves costs")
	visit(5);smith("dye",45,4,shops[5])
	check(w.smith.book(p).owned[45]==[3,2,4] and p.boons.health==35,"rune and colour preserve rank")
	var saved:=FortSave.capture(w)
	var bad:=saved.duplicate(true);bad.world.smith[p.class_id].wear[1]=45
	check(FortSave.validate(bad)!="","reject wrong-slot ownership")
	bad=saved.duplicate(true);bad.world.home.items[shops[0]].rank=9
	check(FortSave.validate(bad)!="","reject invalid workshop rank")
	var err:=FortSave.write_slot("slot1",w)
	var save:=FortSave.read_slot("slot1")
	check(err=="" and save.error=="","disk checkpoint "+err+" "+save.error)
	if not save.has("data"):quit(1);return
	var balance:int=w.shared.pigment
	main.queue_free()
	for frame in 6:await process_frame
	main=load("res://scenes/main.tscn").instantiate();root.add_child(main);main._solo()
	w=main.world;p=w.local_player();w.autosave_enabled=false;w.set_process(false);p.set_physics_process(false)
	FortSave.restore(w,save.data);FortSave.restore_player(w,p)
	check(w.smith.book(p).owned[45]==[3,2,4] and p.boons.has("wild") and p.boons.health==35,"fresh world restores kit and all bonuses")
	check(w.smith.tier(shops[0])==3 and w.shared.pigment==balance,"station ranks and materials survive disk save")
	visit(0)
	var wood:int=w.shared.wood
	w.clock+=1.;w.server_action(1,"home",{"page":"build","kind":"Bench","pos":w.home.items[shops[0]].pos,"turn":1,"style":1,"fid":shops[0]})
	check(w.home.items[shops[0]].style==1 and w.smith.tier(shops[0])==3 and w.home.items[shops[0]].saved_timber,"reorienting a station retains rank and paid price")
	w.clock+=1.;w.server_action(1,"home",{"cmd":"salvage","fid":shops[0]})
	check(w.shared.wood==wood+5 and not w.home.items.has(shops[0]),"salvage only returns timber actually spent")
	main.queue_free();await step(5)
	print("FORGE_RESULT ","PASS" if failures==0 else "FAILED ",failures)
	quit(failures)
