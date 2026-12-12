extends SceneTree

## Exercise the disk format including actual world teardown and a new expedition.
var fails:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,why:String)->void:
	print("PASS " if ok else "FAIL ",why)
	if not ok:fails+=1

func run()->void:
	FortSave.test_directory="user://roads-check-"+str(Time.get_ticks_usec())
	var main:Node=load("res://scenes/main.tscn").instantiate()
	root.add_child(main);main._solo()
	var w:FortWorld=main.world
	w.autosave_enabled=false;w.set_process(false)
	var p:=w.local_player()
	p.set_physics_process(false)
	w.set_hearth_level(3)
	for site in [6,7,8]:w.roads.rescue(site)
	w.roads.ranks[6]=4;w.roads.ranks[7]=2;w.roads.enroll(8)
	w.roads.credit("crystal",2)
	w.roads.trails.start()
	p.position=w.roads.trails.current.points[0]+Vector3.RIGHT
	w.request_action("interact")
	var mark:=w.roads.trails.current.points[0] as Vector3
	var amount:=w.roads.trails.current.mask as int
	check(amount==1,"first flame has a timer")
	p.level=73;p.stat_points=0;p.rune="stride,roots";p.legacy_claims=13
	var ok:=FortSave.write_slot("slot1",w)
	check(ok=="","village and trail saved "+ok)
	var file:=FortSave.read_slot("slot1")
	check(file.error=="","checksum and deserialization")
	if not file.has("data"):quit(1);return
	main.queue_free()
	for i in 5:await process_frame
	main=load("res://scenes/main.tscn").instantiate()
	root.add_child(main);main._solo();w=main.world;w.set_process(false)
	p=w.local_player();p.set_physics_process(false);w.autosave_enabled=false
	FortSave.restore(w,file.data);FortSave.restore_player(w,p)
	var r:=w.roads
	check(r.level(6)==4 and r.level(7)==2 and r.level(8)==1,"different town levels restored")
	check(r.jobs[8].value==2 and r.jobs[8].goal==4,"half-complete request restored")
	check(r.trails.current.mask==amount and r.trails.current.points[0]==mark,"lit lamps restore at the same location")
	check(p.level==73 and p.rune=="stride,roots" and p.legacy_claims==13,"rune and cache choices persist")
	check(w.progression.sites[6].node.get_node("VillageQuarter").rank==4,"festival art restored")
	for i in [1,2]:
		p.position=r.trails.current.points[i]+Vector3.RIGHT;w.clock+=1.
		w.request_action("interact")
	check(r.trails.finished==1 and not r.trails.live(),"can finish the same event after a full restart")
	var old:Dictionary=file.data.duplicate(true)
	old.world.erase("roads")
	check(FortSave.validate(old)=="","older expedition remains valid")
	r.receive({},true)
	check(r.level(6)==1 and r.revision>0,"a previously opened village migrates as an ally")
	for invalid in [null,{"rank":{}},{"rank":{20:6},"revision":1,"dawn":2,"jobs":{}}]:
		old.world.roads=invalid
		check(FortSave.validate(old)!="","invalid progress rejected before restore")
	var trail:=r.trails
	var prev:=-1
	var bags:=true
	for season in 12:
		var types:={}
		for i in 4:
			trail.sequence=season*4+i
			var k:=trail.next_kind()
			bags=bags and prev!=k
			types[k]=true;prev=k
		bags=bags and types.size()==4
	check(bags,"all four encounters in each circuit and no immediate repeats")
	main.queue_free()
	for i in 4:await process_frame
	print("ROAD_SAVE39_RESULT ","PASS" if fails==0 else "FAIL")
	quit(1 if fails else 0)
