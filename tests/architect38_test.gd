extends SceneTree
const P:=preload("res://scripts/fort_pieces.gd")
var errors:=0
var w:FortWorld
var p:FortPlayer
var b:FortPieces
var anchor:=P.key(P.DECK,10,0,0)
func _initialize()->void:run.call_deferred()
func check(value:bool,what:String)->void:
	print(("PASS " if value else "FAIL ")+what)
	if not value:errors+=1
func action(kind:String,data:Dictionary={})->void:
	w.clock+=1
	w.request_action(kind,data)
func run()->void:
	var main:Node=load("res://scenes/main.tscn").instantiate()
	root.add_child(main);main._solo()
	w=main.world;p=w.local_player();b=w.pieces
	w.autosave_enabled=false;w.set_process(false);p.set_physics_process(false)
	w.expedition.configure(8402);w.encounters.unlock(1);w.set_hearth_level(3)
	for key in GameData.RESOURCES:w.shared[key]=500
	p.position=Vector3(40,.6,9)
	# Clear only the test patch. All real placement rules and support checks stay active.
	for r in w.resource_nodes.values():
		if FortGround.flat(r.node.position,P.place(anchor))<12:r.amount=0
	w.scenery_keepouts=w.scenery_keepouts.filter(func(a):return FortGround.flat(a.pos,P.place(anchor))>12)
	var book:=b.plans
	var start:=b.pieces.size()
	for i in book.BOOK.size():
		var all_ok:=true
		for t in 4:
			var before:=w.shared.duplicate()
			var quote:=book.inspect(book.recipe(i,anchor,t),1)
			if quote.why!="":print("blocked ",i," ",t," ",quote.why);all_ok=false;continue
			var payload:={"plan":i,"turn":t,"anchor":anchor}
			action("piece_plan",payload)
			all_ok=all_ok and b.pieces.size()==start+quote.items.size() and b.unsupported().is_empty()
			for res in quote.cost:all_ok=all_ok and w.shared[res]==before[res]-quote.cost[res]
			var paid:=w.shared.duplicate()
			action("piece_plan",payload)
			all_ok=all_ok and paid==w.shared
			action("piece_undo")
			all_ok=all_ok and w.shared==before and b.pieces.size()==start
		check(all_ok,str(book.BOOK[i][0])+" in four directions, exact charge, duplicate and undo")
	w.shared.wood=0
	action("piece_plan",{"anchor":anchor,"plan":2})
	check(b.pieces.size()==start and w.shared.stone==500,"short stock cannot leave half a house")
	w.shared.wood=500
	action("piece_plan",{"anchor":anchor,"plan":500})
	action("piece_plan",{"anchor":P.key(P.DECK,0,20,0),"plan":0})
	check(b.pieces.size()==start,"invented and remote patterns rejected")
	var end:=P.key(P.DECK,10,-2,0)
	action("piece_plan",{"anchor":anchor,"kind":"Foundation","end":end})
	check(b.pieces.size()==start+3 and w.shared.stone==488,"three-tile line spends only twelve stone")
	var post:=P.key(P.CORNER,10,0,0)
	b.recv_piece(post,"WoodPost",0,300.)
	action("piece_undo")
	check(b.pieces.has(anchor) and b.pieces.has(post),"cannot undo a foundation another player used")
	b.recv_piece_gone(post,"")
	action("piece_undo")
	check(w.shared.stone==500,"safe undo returns only the paid cost")
	action("piece_plan",{"anchor":anchor,"plan":5})
	var counter:=P.key(P.FILL,10,0,0)
	p.position=P.place(counter)+Vector3.BACK*2.5
	var stall:=FortMerchant.nearest(w,p.position)
	check(stall=="stall/"+str(counter),"free market works away from castle rooms")
	if stall!="":
		var old:int=w.shared.wood
		FortMerchant.trade(w,1,stall,"wood",true,w.castle.revision,w.wave)
		check(w.shared.wood==old-5,"real trade reaches the shared economy")
		var shelter:=FortMerchant.price(w,stall,"iron")
		b.recv_piece_gone(P.key(P.FILL,10,0,1),"")
		check(FortMerchant.price(w,stall,"iron")>shelter,"roof discount ends on roof loss")
	var depot:=P.key(P.FILL,11,0,0)
	var bank:int=w.shared.wood;p.carrying.wood=4;p.position=P.place(depot)+Vector3.BACK*2.
	action("interact")
	check(w.shared.wood==bank+4 and p.carrying.wood==0,"field depot banks the actual pack")
	var state:=b.state()
	for k in b.pieces.keys():b.recv_piece_gone(k,"")
	b.receive(state)
	check(b.stations.size()==2 and b.pieces.has(counter),"both workstations return after restore")
	for k in b.pieces.keys():b.recv_piece_gone(k,"")
	p.position=Vector3(40,.6,9)
	action("piece_plan",{"anchor":anchor,"plan":6})
	var stock:=int(w.shared.wood)+int(w.shared.stone)
	w.castle.next_tick=0;w.castle.tick()
	check(int(w.shared.wood)+int(w.shared.stone)>stock,"staffed workshops collect from real resources")
	action("piece_undo")
	action("piece_plan",{"anchor":anchor,"plan":7})
	p.position=Vector3(40,.6,-2.)
	action("interact")
	action("interact",{"held":true})
	check("Masonry" in w.castle.research,"covered scriptorium pays for a crew technology")
	var balance:=w.shared.duplicate()
	for tick in 8:action("interact",{"held":true})
	check(w.castle.research.size()==1 and w.shared==balance,"one press only buys the displayed technology")
	check(FortSave.validate(FortSave.capture(w))=="","custom buildings validate in a checkpoint")
	main.queue_free()
	for i in 5:await process_frame
	print("ARCHITECT38_RESULT ","PASS" if not errors else "FAIL")
	quit(1 if errors else 0)
