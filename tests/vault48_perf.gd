extends SceneTree
## Live renderer + host simulation, eight local characters, no network traffic.
## Run windowed, VSync disabled, -- --fort-test. Results exclude load and warmup.
var w:FortWorld
var v:FortVaults
var out:="res://build/perf48/performance/"
func _initialize()->void:run.call_deferred()

func sample(label:String,seconds:=3.)->void:
	var delta:=PackedFloat64Array()
	var start:=Time.get_ticks_usec()
	var last:=start
	var peak:=0
	var next:=0.
	while Time.get_ticks_usec()-start<seconds*1000000.:
		await process_frame
		var now:=Time.get_ticks_usec()
		if now-last>20000:print("SLOW ",label," frame=",delta.size()," wall_ms=",(now-last)*.001," cast=",v.s.get("cast","")," t=",v.elapsed)
		delta.append((now-last)*.001);last=now
		peak=maxi(peak,RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		if v.local() and v.elapsed>next:
			for id in v.s.crew:
				var p:FortPlayer=w.players[id]
				var aim:Vector2=(v.s.center-FortVaults.B.flat(p.position)).normalized()
				w._resolve_hit(id,Vector3(aim.x,0,aim.y),"Crossbow")
				w.recv_action(id,"attack",FortVaults.B.at(v.s.center))
			next=v.elapsed+.89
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
	w=main.world;v=w.vaults;w.autosave_enabled=false;w.set_hearth_level(3)
	var p:=w.local_player()
	for n in range(1,8):w.add_network_player(n+1,{"class":n,"name":["Edda","Fenn","Moss","Briar","Tor","Clay","Anvil","Dain"][n],"ready":true})
	await create_timer(1.).timeout
	for i in 3:
		var dir:=Vector3.FORWARD.rotated(Vector3.UP,v.theatre.entrances[i].rotation.y)
		p.look_yaw=v.theatre.entrances[i].rotation.y;p.look_pitch=-.075
		w.recv_teleport(1,FortGround.on(v.portals[i]-dir*3.65,.1))
		await create_timer(.86).timeout
		if i==0:await sample("Approach",2.)
		w.clock+=1.;v.send("call",i)
		for id in range(2,9):v.action(id,{"cmd":"join","arg":0,"run":v.s.run})
		w.clock+=1.;v.send("start")
		if not v.local() or v.s.crew.size()!=8:push_error("Fixture party failed");quit(1);return
		v.finish_trial();v.trial();v.finish_trial();v.summon()
		v.s.life=v.s.max
		for n in 8:
			var point:=Vector2(0.,10.) if n==0 else FortVaults.B.ring(1.+n*.68,7.6)
			w.recv_teleport(n+1,FortVaults.B.at(point,.12))
			w.players[n+1].invulnerable=30.
		await create_timer(1.55).timeout
		v.sequence=[2,1,0][i]
		v.telegraph(v.live())
		await create_timer(.38).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg(out+"crew%d.jpg"%i,.96)
		await sample(FortVaults.B.SIGIL[i],4.)
		if v.s.phase!="boss":push_error("Encounter ended early");quit(1);return
		v.finish(false);v.tick(6.)
	await create_timer(.5).timeout
	print("VAULT48 LIVE PASS")
	main.queue_free();await process_frame;quit()
