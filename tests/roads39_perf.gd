extends SceneTree
## Fort 39. Use Compatibility with --disable-vsync --resolution 1280x720
## --script res://tests/roads39_perf.gd -- --fort-test [--out=absolute/path]
## No fixed game step or frame limit. Run in a solo session on an idle machine.
const SEED:=3434
const SAMPLE_USEC:=3000000
const VIEW:=Vector3(-2.91,3.73,-12.97)
const AIM:=Vector3(.08,3.66,3.61)
var w:FortWorld
var p:FortPlayer
var eye:Camera3D
var out:=""
var csv:FileAccess
var raw:FileAccess
var fail:=0
var recorded:=0

func _initialize()->void:run.call_deferred()

func counters()->Array:
	var residents:=0
	var lamps:=0
	var smoke:=0
	var loaded:=0
	for id in w.roads.VILLAGES:
		var v:=w.progression.sites[id].node.get_node("VillageQuarter") as FortVillages
		loaded+=v.citizens.size()
		for c in v.citizens:
			if c.actor.is_visible_in_tree() and c.actor.can_process():residents+=1
		for light in v.find_children("*","OmniLight3D",true,false):
			if light.visible and eye.position.distance_to(light.global_position)<light.distance_fade_begin+light.distance_fade_length:lamps+=1
		for plume in v.find_children("*","CPUParticles3D",true,false):
			if plume.emitting:smoke+=1
	return [residents,lamps,smoke,loaded]

func view(label:String,at:Vector3,look:Vector3,expected:=-1)->void:
	eye.position=at
	eye.look_at(look)
	p.position=FortGround.on(at,.31)
	p.velocity=Vector3.ZERO
	w.phase_time=w.day_length()*.56
	# Each camera jump has 120 uncounted warm-up frames. Report their peak
	# separately so a costly new town or biome cannot hide behind a median.
	var settled:=Time.get_ticks_usec()
	var entry_peak:=0.
	for i in 120:
		await process_frame
		var tick:=Time.get_ticks_usec()
		entry_peak=maxf(entry_peak,(tick-settled)*.001)
		settled=tick
	var frames:=PackedFloat64Array()
	w.perf.clear()
	w.profiling=true
	var start:=Time.get_ticks_usec()
	var last:=start
	while last-start<SAMPLE_USEC:
		await process_frame
		var now:=Time.get_ticks_usec()
		frames.append(float(now-last)*.001)
		last=now
	w.profiling=false
	var stats:=counters()
	if label=="Bramblewick_rescued" and stats[3]!=1:
		push_error("The baker and courier should only load with their upgrades.")
		fail+=1
	if expected>=0 and stats[0]!=expected:
		push_error("Expected %d active residents at %s, saw %d"%[expected,label,stats[0]])
		fail+=1
	var cpu:=0.
	for t in w.perf.values():cpu+=int(t)*.001
	var count:=frames.size()
	var slow:=0
	for i in count:
		raw.store_line("%s,%d,%.3f"%[label,i,frames[i]])
		if frames[i]>16.667:slow+=1
	frames.sort()
	var row:Array=[39,SEED,w.hearth_level,label,count,frames[count/2],frames[floori(count*.95)],frames[floori(count*.99)],frames[-1],slow,cpu/count,int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),Performance.get_monitor(Performance.MEMORY_STATIC)/1048576.,Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.,int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),w.resource_nodes.size(),stats[0],stats[1],stats[2],stats[3],entry_peak]
	for i in row.size():
		if row[i] is float:row[i]="%.3f"%row[i]
	var line:=",".join(PackedStringArray(row))
	print("SAMPLE ",line)
	csv.store_line(line);csv.flush();recorded+=1
	if "--captures" in OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out+label+".png")

func costs()->void:
	# Keep searches separate from the frame timings. Exercise four party
	# positions and four event types, with 8 deterministic layouts per pair.
	var trail:=w.roads.trails
	var seq:=trail.sequence
	var origin:=p.position
	var times:=PackedFloat64Array()
	var found:=0
	for pos in [Vector3.ZERO,Vector3(-49,0,-8),Vector3(112,0,64),Vector3(0,0,-570)]:
		p.position=FortGround.on(pos,.35)
		for i in 32:
			trail.sequence=i
			var before:=Time.get_ticks_usec()
			var picks:=trail.find_plot(i%4)
			times.append(float(Time.get_ticks_usec()-before)*.001)
			if not picks.is_empty():found+=1
		await process_frame
	trail.sequence=seq;p.position=origin
	times.sort()
	print("PLOTS ",found,"/",times.size()," median_ms=",times[times.size()/2]," p95_ms=",times[int(times.size()*.95)]," max_ms=",times[-1])
	var qt:=Time.get_ticks_usec()
	for i in 500:w.roads.target(6,p.position)
	print("TARGET mean_ms=",(Time.get_ticks_usec()-qt)/500000.)

func run()->void:
	if DisplayServer.get_name()=="headless":
		push_error("This benchmark needs the renderer.")
		quit(1);return
	seed(SEED)
	out=ProjectSettings.globalize_path("res://build/perf39/")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):out=arg.trim_prefix("--out=").trim_suffix("/")+"/"
	DirAccess.make_dir_recursive_absolute(out)
	csv=FileAccess.open(out+"FrameTimes.csv",FileAccess.WRITE)
	csv.store_line("build,seed,tier,view,frames,median_ms,p95_ms,p99_ms,max_ms,over_16_67_ms,world_process_mean_ms,draw_calls,primitives,static_MiB,video_MiB,nodes,resources,active_residents,village_lights_in_range,active_village_emitters,loaded_residents,arrival_peak_ms")
	raw=FileAccess.open(out+"Samples.csv",FileAccess.WRITE)
	raw.store_line("view,frame,frame_ms")
	var main:Node=load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	# Enter the offline path with a known terrain seed before generating geometry.
	main.internet.stop()
	main.multiplayer.multiplayer_peer=OfflineMultiplayerPeer.new()
	main.player_info={1:{"class":0,"name":"Scout","ready":true}}
	main._start_world(SEED)
	w=main.world
	w.add_network_player(1,main.player_info[1])
	w.configure_opening_day()
	w.autosave_enabled=false
	p=w.local_player()
	p.invulnerable=10000.
	p.set_physics_process(false)
	w.roads.trails.next_at=10000.
	eye=Camera3D.new()
	eye.far=2400.;eye.fov=62.
	w.add_child(eye)
	eye.position=Vector3(0,46,74)
	eye.look_at(Vector3.ZERO)
	eye.current=true
	for i in 30:await process_frame
	print("DISPLAY ",root.size," ",RenderingServer.get_video_adapter_name())
	for t in range(2,9):
		var before:=Time.get_ticks_usec()
		w.set_hearth_level(t)
		print("EXPANSION ",t," ms=",(Time.get_ticks_usec()-before)*.001)
		for i in 6:await process_frame
	for id in w.roads.VILLAGES:w.roads.rescue(id)
	w.roads.enroll(6)
	await costs()
	await view("Keep",Vector3(0,46,74),Vector3.ZERO,0)
	var first:Vector3=w.progression.sites[6].node.global_position
	await view("Bramblewick_rescued",first+VIEW,first+AIM,1)
	for id in w.roads.VILLAGES:w.roads.ranks[id]=4
	w.roads.changed()
	for id in w.roads.VILLAGES:
		var point:Vector3=w.progression.sites[id].node.global_position
		await view(w.roads.NAMES[id-6]+"_festival",point+VIEW,point+AIM,3)
	var last:Vector3=w.progression.sites[8].node.global_position
	w.hud.journal.toggle()
	w.hud.journal.choose(8)
	await view("Starfall_journal",last+VIEW,last+AIM,3)
	w.hud.journal.close_panel()
	var trail:=w.roads.trails
	p.position=Vector3(0,0,-570)
	trail.start()
	if not trail.live():
		push_error("The benchmark could not find a clear lantern site.")
		fail+=1
	else:
		var center:Vector3=(trail.current.points[0]+trail.current.points[1]+trail.current.points[2])/3.
		p.position=trail.current.points[0]+Vector3.RIGHT
		trail.interact(1,false)
		await view("Lantern_run",center+Vector3(0,4,15),center+Vector3.UP*1.5,0)
		trail.reset(10000.)
	await view("Bramblewick_return",first+VIEW,first+AIM,3)
	await view("Keep_return",Vector3(0,46,74),Vector3.ZERO,0)
	csv.close();raw.close()
	if recorded!=9:fail+=1
	main.queue_free()
	await create_timer(.6).timeout
	print("ROADS39_PERF ", "PASS" if fail==0 else "FAIL")
	quit(fail)
