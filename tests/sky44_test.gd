extends SceneTree
var failures:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,msg:String)->void:
	if not ok:failures+=1;print("FAILED ",msg)
	else:print("PASS ",msg)

func run()->void:
	if not "--fort-test" in OS.get_cmdline_user_args():quit(1);return
	var blocked:=0
	var overlaps:=0
	for key in 128:
		for i in [1,3,4,5,6,7,8,9]:
			var level:int=2 if i==1 else (3 if i<5 else i-1)
			var center:=FortExpedition.Tales.find_center(i,level,key)
			for n in 3:
				var mark:Vector3=center+FortExpedition.Tales.DIRECTIONS[i]*((n-1)*8.)
				if mark.length()<=([0,0,73,153,243,323,403,483,563][level]) or mark.length()>[0,73,153,243,323,403,483,563,643][level]:blocked+=1
				for camp in FortEncounters.layout(key):
					if camp.tier==level and FortGround.flat(camp.pos,mark)<camp.radius:overlaps+=1
	check(blocked==0,"128 seeds keep all markers inside their ring")
	check(overlaps==0,"seeded camps clear of markers (%d overlaps)"%overlaps)
	var main:Node=load("res://scenes/main.tscn").instantiate()
	root.add_child(main);main._solo()
	var w:FortWorld=main.world
	w.autosave_enabled=false;w.set_process(false)
	var p:=w.local_player()
	p.set_physics_process(false)
	w.expedition.configure(3434)
	var t:=w.expedition.tales
	p.position=t.marker(1,0)
	check(not t.interact(1),"locked province")
	p.position=t.marker(0,0)+Vector3.UP*9.
	check(not t.interact(1),"vertical reach")
	p.position=t.marker(0,0)
	w.is_night=true
	check(not t.interact(1),"night watch")
	w.is_night=false;p.health=0
	check(not t.interact(1),"downed guests")
	p.health=p.max_health
	w.clock+=1.;w._interact(1,true)
	check(t.progress.is_empty(),"holding gather skips signals")
	var journal=w.hud.journal
	journal.toggle();journal.flip_book()
	check(journal.open and journal.sky_open and journal.picture.texture!=null,"rendered field guide")
	journal.turn(-1)
	check(journal.primary.disabled and not journal.rows[2].visible,"locked final page")
	journal.turn(1);journal.pin_selected();journal._process(.33)
	check(journal.goal.is_equal_approx(t.marker(0,0)),"tracking first compass")
	var before:=w.expedition.state()
	w.clock+=1.;w._interact(1)
	w.expedition.receive(before)
	check(t.value(0)==1,"out-of-order snapshots cannot erase a discovery")
	var save:=FortSave.capture(w)
	check(FortSave.validate(save).is_empty(),"save with partial progress")
	t.progress.clear()
	w.expedition.receive(save.world.expedition)
	check(t.value(0)==1,"resume mid-tale")
	save.world.expedition.tales={"march":9}
	check(not FortSave.validate(save).is_empty(),"invalid tale rejected")
	save.world.expedition.erase("tales")
	check(FortSave.validate(save).is_empty(),"pre-44 save still loads")
	w.set_hearth_level(8)
	var expected:=int(w.shared.get("gold",0))
	for i in 10:
		var valid:=true
		for n in 3:
			var at:=t.marker(i,n)
			if FortGround.wet(at.x,at.z):print("WATER ",i," / ",n)
			if FortTerrain.reserved(at,3434):print("RIDGE ",i," / ",n)
			valid=valid and t.near(at)==3*i+n
		var steps:=0
		var flips:Array=[]
		if t.MODES[i]==t.WARDS:
			for bits in 8:
				var mask:=t.value(i)
				var choice:=[]
				for bit in 3:
					if bits & (1<<bit):mask^=t.FLIPS[bit];choice.append(bit)
				if mask==7:flips=choice;break
		while not t.done(i) and steps<12:
			if not t.target(i,p.position).is_finite():valid=false;break
			if t.MODES[i]==t.WARDS:
				if flips.is_empty():break
				p.position=t.marker(i,flips.pop_front())
			else:p.position=t.target(i,p.position)
			w.clock+=1.;w._interact(1)
			steps+=1
		expected+=t.gold(i)
		check(valid and t.done(i) and not t.interact(1) and w.shared.gold==expected,"shared reward once for "+t.TITLES[i])
	journal._process(.33)
	check(t.count()==10 and journal.sky_pin==-1,"compass complete and tracker released")
	check(FortSave.validate(FortSave.capture(w)).is_empty(),"completed crew save")
	main.queue_free();await process_frame
	print("SKY44_RESULT ","PASS" if not failures else "FAIL")
	quit(failures)
