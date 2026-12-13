extends SceneTree
const Sites:=preload("res://scripts/fort_home_sites.gd")
var w:FortWorld
var p:FortPlayer
var errors:=0
var film:=false
var out:="res://build/run40/"
var cam:Camera3D
func _initialize()->void:run.call_deferred()
func check(ok:bool,words:String)->void:
	print("PASS " if ok else "FAIL ",words)
	if not ok:errors+=1

func find_site(kind:String,turn:=0)->Vector3:
	var reason:Dictionary={}
	for z in range(-10,11):
		for x in range(-10,11):
			var at:=Vector3(4*x,FortCastle.BASE,4*z)
			if at.length()<21. or at.length()>46.:continue
			p.position=at+Vector3(0,.2,6).rotated(Vector3.UP,turn*PI*.5)
			var why:String=w.home.sites.inspect(1,kind,at,turn).why
			if why=="":return at
			reason[why]=1+reason.get(why,0)
	print(reason)
	return Vector3.INF

func build(kind:String,at:Vector3,turn:=0,style:=0,fid:=0)->void:
	w.clock+=1.
	w.request_action("home",{"page":"build","kind":kind,"pos":at,"turn":turn,"style":style,"fid":fid})

func act(fid:int,cmd:String,arg:=0)->void:
	w.clock+=1.
	w.request_action("home",{"page":"item","fid":fid,"cmd":cmd,"arg":arg})

func frame(file:String)->void:
	if not film:return
	for i in 32:await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out+file+".png")

func key(code:int)->void:
	var evt:=InputEventKey.new();evt.pressed=true;evt.physical_keycode=code
	p._unhandled_input(evt)

func run()->void:
	film=DisplayServer.get_name()!="headless"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	var main:Node=load("res://scenes/main.tscn").instantiate()
	root.add_child(main);main._solo()
	w=main.world;p=w.local_player();w.set_process(false);p.set_physics_process(false)
	w.autosave_enabled=false
	var h:=w.home;var ui:=w.hud.house
	await physics_frame
	key(KEY_O)
	check(w.menu_open and ui.open and ui.page=="book","O opens the live catalogue")
	await frame("Cottage")
	ui.groups[1].pressed.emit()
	await frame("Inn")
	ui.groups[2].pressed.emit()
	ui.keys[1].pressed.emit()
	ui.dye.pressed.emit()
	check(ui.selected=="Stable" and ui.style==1,"change collection, select a stable and change finish")
	await frame("Stable")
	ui.place.pressed.emit()
	check(not w.menu_open and ui.tool.kind=="Stable","placement releases the mouse to the game")
	key(KEY_Q);key(KEY_ESCAPE)
	check(ui.tool.kind=="","escape leaves placement")
	w.set_hearth_level(3)
	for k in w.resource_nodes:
		if w.resource_nodes[k].node.position.length()<62.:w.recv_resource(k,0,false)
	for k in GameData.RESOURCES:w.shared[k]=900
	await physics_frame;await physics_frame
	var home:=find_site("Cottage")
	check(home.is_finite(),"cottage site found")
	if not home.is_finite():quit(1);return
	var start:=w.shared.duplicate()
	# Put a resource on a known legal spot to test the site survey, then clear it.
	var res:Dictionary=w.resource_nodes[0]
	var original:Vector3=res.node.position
	res.node.position=home;res.amount=1
	var survey:=h.sites.inspect(1,"Cottage",home,0)
	check(survey.clearance.has(home) and survey.why!="","survey flags the resource blocking a building")
	build("Cottage",home)
	check(start==w.shared and h.items.is_empty(),"survey cannot authorize a blocked placement")
	res.node.position=original;res.amount=0
	var fee:=h.sites.price("Cottage")
	build("Cottage",home)
	check(h.items.size()==5 and h.beds.has(p.class_id),"cottage contains five pieces and sets a personal bed")
	check(w.shared.wood==start.wood-fee.wood and w.shared.stone==start.stone-fee.stone,"materials charged exactly once")
	var balance:=w.shared.duplicate()
	build("Cottage",home)
	check(balance==w.shared and h.items.size()==5,"duplicate build does not charge")
	var bed:int=h.beds[p.class_id]
	p.position=home+Vector3(0,.1,-1.9)
	await physics_frame;await physics_frame
	check(h.destination(p).is_finite(),"bed has an unobstructed rescue location")
	p.health=32;p.travel_mode=1;act(bed,"rest")
	check(p.health==32 and not h.social.poses.has(1),"rejected mounted rest grants no healing")
	p.travel_mode=0;act(bed,"rest")
	check(p.health==62 and h.social.poses[1].mood=="rest","daytime rest heals and changes pose")
	act(bed,"rest")
	check(p.health==62,"rest cooldown")
	act(bed,"home")
	check(not h.beds.has(p.class_id),"owner can choose the hearth for rescue")
	p.position=home+Vector3(0,.1,-.5)
	var moved_bed:Vector3=h.items[bed].pos+Vector3.BACK*.25
	build("Bed",moved_bed,0,0,bed)
	check(h.items[bed].pos==moved_bed and not h.beds.has(p.class_id),"moving a bed preserves hearth rescue")
	act(bed,"home")
	check(h.beds.get(p.class_id)==bed,"owner can choose the moved bed again")
	var chest:=bed+2
	p.carrying.wood=8;act(chest,"store")
	check(h.items[chest].stash.wood==8 and p.carrying.wood==0,"coffer stores pack supplies")
	act(chest,"salvage");check(h.items.has(chest),"cannot pack a full coffer")
	act(chest,"dye");check(h.items[chest].style==1,"recolour in place")
	act(chest,"store",1);check(p.carrying.wood==8 and h.items[chest].stash.wood==0,"withdraw from personal stash")
	act(chest,"store")
	var old_pos:Vector3=h.items[chest].pos
	build("Chest",old_pos+Vector3.FORWARD*.25,1,2,chest)
	check(h.items[chest].style==2 and h.items[chest].pos!=old_pos and h.items[chest].stash.wood==8,"move a loaded coffer without losing stock")
	var before:=h.items.size()
	build("Chair",home+Vector3(0,0,-4))
	check(h.items.size()==before,"cannot put a chair inside the bed")
	build("Chair",home+Vector3(100,0,0))
	check(h.items.size()==before,"far placement rejected")
	var deck:=Sites.cells(h.items[bed].pos,Sites.half("Bed",0))[0]
	w.pieces.request_remove(1,deck)
	check(w.pieces.pieces.has(deck),"cannot salvage an occupied floor")
	if film:
		cam=Camera3D.new();cam.fov=71.;w.add_child(cam);cam.current=true
		p.hide();w.hud.hide();w.readability.hide()
		for j in 36:FortVista.update_light(w,.28,.4)
		cam.position=home+Vector3(.34,2.2,1.21);cam.look_at(home+Vector3(0,1.2,-3.35))
		await frame("Bedroom")
	var inn:=find_site("Tavern")
	check(inn.is_finite(),"tavern site found")
	if not inn.is_finite():quit(1);return
	build("Tavern",inn,0,1)
	check(h.items.size()==19,"tavern furnished in one action")
	await physics_frame;await physics_frame
	if film:
		await create_timer(1.65).timeout
		cam.position=inn+Vector3(.5,2.5,1.55);cam.look_at(inn+Vector3(-1,1.25,-4.))
		await frame("Tavern")
		cam.position=inn+Vector3(-.2,1.72,-1.3);cam.look_at(inn+Vector3(-.65,1.47,-4.42))
		await frame("Brewer")
		w.hud.show()
	var games:=bed+10
	p.position=h.items[games].pos+Vector3.BACK*1.4
	ui.station(games)
	check(ui.open and ui.page=="social","visit the games table")
	w.clock+=.5;ui.send("cards");ui.refresh()
	await frame("Games")
	check(ui.felt.visible,"table overlay shows the dealt hand")
	ui.tabs[3].pressed.emit()
	await frame("Social")
	ui.tabs[2].pressed.emit()
	await frame("Fishing")
	ui.tabs[1].pressed.emit()
	await frame("Nearby")
	ui.close_panel()
	w.clock+=1.
	var fixture:=find_site("Planter",1)
	var pot:=h.next_id
	build("Planter",fixture,1)
	check(h.items.has(pot),"standalone garden creates its foundation")
	p.position=fixture+Vector3(0,.15,1.45);p.look_yaw=0.
	w.clock+=.5;key(KEY_E)
	check(ui.open and ui.page=="life" and ui.fid==pot,"E selects a nearby planter")
	ui.press(0)
	check(h.life.crops.has(pot),"a menu action plants carrots")
	ui.close_panel()
	w.clock+=.5
	build("Planter",fixture+Vector3.RIGHT*4,1,1,pot)
	check(h.items[pot].pos==fixture,"growing plot cannot be moved")
	var saved:=FortSave.capture(w)
	var problem:=FortSave.validate(saved)
	check(problem.is_empty(),"checkpoint validation "+problem)
	var data:Dictionary=saved.world.home
	check(not data.has("social") and not data.life.has("casts"),"transient activity excluded from saves")
	var old:=saved.duplicate(true);old.world.erase("home")
	check(FortSave.validate(old)=="","legacy save with no homes accepted")
	var broken:=saved.duplicate(true);broken.world.home.items[chest].stash.wood=-1
	check(FortSave.validate(broken)!="","reject corrupted stash")
	var serial:int=h.next_id
	h.salvage(chest)
	h.receive(data,true)
	check(h.next_id==serial and h.items[chest].stash.wood==8 and h.life.crops.has(pot),"restore furnishings, stash and pending crops")
	p.position=moved_bed+Vector3(0,.1,2.)
	act(bed,"home")
	var extra:=find_site("Bed")
	if extra.is_finite():build("Bed",extra)
	check(h.items.has(serial) and not h.beds.has(p.class_id),"placing a second bed preserves hearth rescue")
	p.position=moved_bed+Vector3(0,.1,2.)
	act(bed,"home")
	check(h.beds.get(p.class_id)==bed,"owner can select the original bed after building another")
	w.pieces.destroy(deck,1.,"")
	w.clock+=2.;w.home.tick(.02)
	check(not h.items.has(bed) and h.destination(p)==Vector3.INF,"lost floor clears bed and restores default rescue")
	main.queue_free()
	for i in 4:await process_frame
	print("HOME40_RESULT ","PASS" if errors==0 else "FAIL")
	quit(errors)
