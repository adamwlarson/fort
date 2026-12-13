extends SceneTree
## Exercise actual home actions, sharing, timing, and persistence. Furniture is
## installed directly so the test focuses on the systems using each station.
const Life:=preload("res://scripts/fort_homestead.gd")
var w:FortWorld
var p:FortPlayer
var life:Life
var fails:=0

func _initialize()->void:run.call_deferred()

func check(ok:bool,msg:String)->void:
	print("PASS " if ok else "FAIL ",msg)
	if not ok:fails+=1

func act(fid:int,cmd:String,arg:=0,approach:=true)->void:
	w.clock+=1.25
	if fid and approach:p.position=w.home.items[fid].pos+Vector3.BACK*1.8
	w.request_action("home",{"page":"life","fid":fid,"cmd":cmd,"arg":arg})

func water()->void:
	p.position=Vector3.ZERO
	act(0,"cast")
	check(not life.fishing(1),"casting on land rejected")
	w.expedition.configure(7240)
	w.set_hearth_level(5)
	life.menu(1,0)
	var lake:=life.lake_hint
	check(lake.is_finite() and FortGround.wet(lake.x,lake.z),"fishing guide points to a real lake")
	if not lake.is_finite():return
	p.position=FortGround.on(lake)
	act(0,"cast")
	check(life.fishing(1),"a cast from the lake shore")
	if not life.fishing(1):return
	var c:Dictionary=life.casts[1]
	check(c.spot.y==FortGround.WATER and FortGround.wet(c.spot.x,c.spot.z),"float lands in water")
	check(life.state().casts.has(1) and not life.save().has("casts"),"live fishing replicates without resurrecting a cast on load")
	act(0,"reel")
	check(life.records.is_empty() and not life.fishing(1),"a premature strike yields nothing")
	act(0,"cast")
	w.clock=life.casts[1].bite+3.0
	life.tick(0.0)
	check(not life.fishing(1),"a missed bite expires")
	act(0,"cast")
	p.position+=Vector3.RIGHT*3.0
	life.tick(0.0)
	check(not life.fishing(1),"moving away pulls the line free")
	p.position=FortGround.on(lake)
	act(0,"cast")
	life.animate(.1)
	w.clock=life.casts[1].bite+.1
	life.tick(.1)
	life.animate(.1)
	check(life.menu(1,0).body.contains("BITE"),"the reel prompt follows the host clock")
	act(0,"reel")
	life.animate(.1)
	var catch_count:=int(life.pantry.get("fish",0))
	check(catch_count>0 and life.records.size()==1 and not life.fishing(1),"timed reel lands a recorded fish")
	act(0,"reel")
	check(life.pantry.fish==catch_count,"repeated reel cannot duplicate a fish")
	act(0,"cast",98)
	check(not life.fishing(1),"unknown bait refused")
	var before:int=life.pantry.ale
	act(0,"cast",4)
	check(life.fishing(1) and life.pantry.ale==before-1,"moon pike lure costs one brewed ale")
	w.clock=life.casts[1].bite-.95
	act(0,"reel")
	check(life.records.has(3) and life.pantry.fish==catch_count+2,"a fast strike secures the target fish")

func garden()->void:
	p.position=Vector3.ZERO
	act(1,"sow",0,false)
	check(life.crops.is_empty(),"distant requests are rejected")
	for i in 3:
		act(i+1,"sow",i)
		var before:float=life.crops[i+1].done
		act(i+1,"water",i)
		var after:float=life.crops[i+1].done
		act(i+1,"water",i)
		act(i+1,"harvest",i)
		check(after<before and life.crops[i+1].done==after and not life.can_remove(i+1),"watering once hastens "+Life.CROPS[i].name+" and early harvest fails")
		check(life.menu(1,i+1).buttons[0].disabled,"a second watering is disabled")
	life.animate(.1)
	w.clock+=24.0
	life.animate(.1)
	w.clock+=42.0
	life.animate(.1)
	for i in 3:
		act(i+1,"harvest",i)
		act(i+1,"harvest",i)
		check(life.pantry[Life.CROPS[i].key]==4 and life.can_remove(i+1),"one harvest of "+Life.CROPS[i].name)

func kitchen()->void:
	act(4,"brew",3)
	act(5,"cook",0)
	check(not life.brews.has(4) and not life.pantry.has("pie"),"wrong stations cannot process recipes")
	act(4,"cook",0)
	check(life.pantry.pie==3 and life.pantry.carrots==2 and life.pantry.barley==3,"ingredients produce a shared meal")
	p.health=25.0
	act(6,"eat",0)
	check(p.health==60.0 and FortCooking.has(p,"hearty") and life.pantry.pie==2,"a serving at the table heals and grants regeneration")
	act(5,"brew",3)
	act(5,"brew",4)
	act(5,"collect",3)
	life.animate(.4)
	check(life.menu(1,5).buttons[0].disabled,"collect blocked while fermenting")
	check(life.pantry.barley==1 and life.pantry.berries==4 and not life.can_remove(5),"one paid batch per cask")
	var snapshot:=FortSave.capture(w)
	check(FortSave.validate(snapshot)=="","a brewing batch passes save validation")
	life.receive({},true)
	life.receive(snapshot.world.home.life,true)
	check(life.brews.has(5) and life.pantry.pie==2,"pantry and batch restore")
	snapshot.world.home.life.brews[5].done=NAN
	check(FortSave.validate(snapshot)!="","malformed timers rejected before restore")
	w.clock+=30.0
	life.animate(.4)
	check(not life.menu(1,5).buttons[0].disabled,"ready batch opens the tap")
	act(5,"collect",3)
	act(5,"collect",3)
	act(7,"serve",3)
	check(life.pantry.ale==3 and FortCooking.has(p,"fleet") and life.can_remove(5),"four mugs shared across taps and casks")
	check(w.home.social.poses.get(1,{}).get("mood")=="toast","a drink raises a mug")

func animals()->void:
	act(8,"select_pet",1)
	check(life.families.is_empty(),"higher-tier animal locked")
	act(8,"select_pet",0)
	act(8,"adopt",0)
	act(8,"adopt",0)
	check(life.families[0].count==1,"an unfed animal is not created")
	act(1,"sow",0)
	w.clock+=45.0
	act(1,"harvest",0)
	act(8,"adopt",0)
	act(8,"breed",0)
	act(8,"train",0)
	check(life.families[0].count==3 and w.pets.pets.is_empty(),"a pair produces one young, not yet a worker")
	life.animate(.1)
	var due:float=life.families[0].done
	act(8,"pet",0)
	act(8,"pet",0)
	check(life.families[0].done==due-10.0,"each dwarf can bond once per litter")
	check(life.menu(1,8).body.contains("Pebble"),"newborn joins the family roster")
	act(9,"select_pet",0)
	check(life._selected(8)==-1 and life._selected(9)==0,"moving the herd does not clone it")
	w.home.salvage(9)
	check(life.families[0].fid==0 and life.families[0].count==3,"dismantling a pen saves its family")
	act(8,"select_pet",0)
	w.clock+=91.0
	life.animate(.1)
	act(8,"train",0)
	act(8,"train",0)
	check(w.pets.pets.size()==1 and life.families[0].count==2,"one adult enters the existing worker pool and the pair remains")
	var saved:=FortSave.capture(w)
	check(FortSave.validate(saved)=="","worker and family save together")
	saved.world.home.life.families[0].fid=4
	check(FortSave.validate(saved)!="","a herd cannot inhabit a fireplace")

func run()->void:
	var main:Node=load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main._solo()
	w=main.world
	w.set_process(false)
	w.autosave_enabled=false
	p=w.local_player()
	p.set_physics_process(false)
	life=w.home.life
	if DisplayServer.get_name()!="headless":
		for i in 6:await process_frame
	for kind in ["Planter","Planter","Planter","Fireplace","Keg","Table","Bar","Stable","Stable"]:
		var fid:=w.home.next_id
		w.home.next_id+=1
		w.home.install(fid,{"kind":kind,"pos":Vector3(4.*fid-20.,0,24.),"style":0,"slot":p.class_id,"yaw":0.0,"name":"Host","stash":{}})
		var page:=life.menu(1,fid)
		check(not page.buttons.is_empty() and page.buttons.size()<=9,kind+" menu")
	garden()
	kitchen()
	animals()
	water()
	check(Life.valid(life.save(),w.home.items),"full livelihood snapshot round trip")
	if DisplayServer.get_name()!="headless":
		for i in 18:await process_frame
	main.queue_free()
	for i in 5:await process_frame
	print("HOMESTEAD40_RESULT ","PASS" if fails==0 else "FAIL"," failures=",fails)
	quit(1 if fails else 0)
