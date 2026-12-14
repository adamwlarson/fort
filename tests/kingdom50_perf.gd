extends SceneTree
## Live renderer + host simulation, eight local characters, no network traffic.
## Run windowed, VSync disabled, -- --fort-test. Results exclude load and warmup.
var w:FortWorld
const B:=preload("res://scripts/fort_kingdom_book.gd")
var k
var out:="res://build/perf50/performance/"
func _initialize()->void:run.call_deferred()

func sample(label:String,seconds:=3.)->void:
	var delta:=PackedFloat64Array()
	var start:=Time.get_ticks_usec()
	var last:=start
	var peak:=0

	while Time.get_ticks_usec()-start<seconds*1000000.:
		await process_frame
		var now:=Time.get_ticks_usec()
		delta.append((now-last)*.001);last=now
		peak=maxi(peak,RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	delta.sort()
	print("BENCH ",label," frames=",delta.size()," mean_fps=%.1f median_ms=%.2f p95_ms=%.2f max_ms=%.2f peak_calls=%d"%[delta.size()*1000000./(last-start),delta[delta.size()/2],delta[int(delta.size()*.95)],delta[-1],peak])

func run()->void:
	if not "--fort-test" in OS.get_cmdline_user_args():quit(1);return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):out=arg.trim_prefix("--out=")+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	FortSave.test_directory=out+"save"
	FortGround.home_override=FortGround.HOME;seed(3434)
	var main:Node=load("res://scenes/main.tscn").instantiate()
	root.add_child(main);main._solo()
	w=main.world;k=w.kingdom;w.autosave_enabled=false;w.set_hearth_level(3)
	var p:=w.local_player()
	for n in range(1,8):w.add_network_player(n+1,{"class":n,"name":["Edda","Fenn","Moss","Briar","Tor","Clay","Anvil","Dain"][n],"ready":true})
	await create_timer(1.).timeout
	Engine.max_fps=0;DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	p.look_yaw=0.;p.look_pitch=-.17
	w.recv_teleport(1,Vector3(0,.8,6.))
	print("DEVICE ",RenderingServer.get_video_adapter_name(),"  DISPLAY ",root.size)
	await create_timer(1.).timeout
	await sample("Keep")
	for item in B.PRICE:
		for name in item:w.shared[name]=2999
	var cells:=[Vector2i(0,-1),Vector2i(-1,-1),Vector2i(1,-1),Vector2i(1,0),Vector2i(0,-2),Vector2i(-2,-1),Vector2i(1,-2),Vector2i(-2,0),Vector2i(-1,-2),Vector2i(2,-1),Vector2i(-1,0),Vector2i(1,0),Vector2i(2,-2),Vector2i(2,0),Vector2i(-2,-2)]
	for i in cells.size():
		var id:int=i if i<12 else 1
		var q:Vector2i=cells[i]
		if k.legal(q,id)!="":q=k.available(id).front()
		w.clock+=1.;k.send("plan",id,q,0,i%2)
		if k.s.plots.size()!=i+1:push_error("Unable to place "+B.NAME[id]);quit(1);return
		var site:Dictionary=k.s.plots[i]
		print(B.NAME[id],"   ",site.cell)
		for phase in 3:
			k.work(site,1,23)
		k.sync()
	w.vaults.deep.bank.clears=1;w.vaults.deep.bank.gear[p.class_id]=3
	for i in 3:w.vaults.ledger.wins[i]=1
	for i in 5:w.clock+=1.;k.send("honor",i)
	for i in range(1,14):w.clock+=1.;k.send("hire",i)
	for i in [3,4,5,6,8,9,12,13]:w.clock+=1.;k.send("finish",i,Vector2i.ZERO,0,1+i%6)
	FortGround.ensure(w)
	await create_timer(1.25).timeout
	await sample("Kingdom")
	w.recv_teleport(1,B.at(k.s.plots[3])+Vector3(0,.22,7.25))
	await create_timer(.9).timeout
	await sample("Market")
	k.ui.open(0,0)
	await create_timer(.55).timeout
	await sample("Charter")
	k.ui.close()
	w.recv_teleport(1,B.pole(k.s.plots[9]));w.clock+=1.;k.send("ride")
	if not k.local():push_error("Railway failed");quit(1);return
	await create_timer(1.2).timeout
	await sample("Railway")
	await create_timer(4.6).timeout
	await sample("Auralis")
	k.send("return")
	main.queue_free();await process_frame;await process_frame;quit()
