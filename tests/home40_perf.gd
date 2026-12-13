extends SceneTree
## Godot --disable-vsync --resolution 1280x720 --script res://tests/home40_perf.gd
## -- --fort-test [--out=absolute/path] [--captures] [--quick]
## Offline player fixtures exercise the renderer and simulation, not transport.
## The staged floor stays in the control scene. Camera cuts are timed separately.
const SEED:=3434
const ROWS:=16
const COLS:=20
const WARMUP:=90
const CENTER:=Vector3(0,5.6,-64)
const NEAR:=Vector3(2.,4.6,9.)
const FAR:=Vector3(2.,31.,140.)
const FOCUS:=Vector3(0,1.1,0)
const Art:=preload("res://scripts/fort_home_art.gd")
const Sites:=preload("res://scripts/fort_home_sites.gd")
var w:FortWorld
var eye:Camera3D
var out:="res://build/perf40/"
var csv:FileAccess
var raw:FileAccess
var duration:=3000000
var errors:=0
var fires:Array[Node3D]=[]
var preview:SubViewport

func _initialize()->void:run.call_deferred()

func check(ok:bool,why:String)->void:
	if not ok:
		errors+=1
		push_error(why)

func floor_key(index:int)->int:
	return FortPieces.key(FortPieces.DECK,index%COLS-COLS/2,index/COLS-ROWS/2-16,1)

func tavern()->void:
	# Keep the same floor and sight lines for this typical pub fit-out.
	for row in Sites.layout("Tavern"):
		var fid:=w.home.next_id
		w.home.next_id+=1
		var at:=CENTER+Vector3(row[1],0.,row[2])
		var item:={"kind":row[0],"pos":at,"slot":0,"style":0,"yaw":row[3]*PI*.5,"name":"Tester","stash":{}}
		w.home.install(fid,item)
		if row[0]=="Fireplace":fires.append(item.node.get_node("Design/Hearth"))
	await view("Tavern_fittings",NEAR,Sites.layout("Tavern").size())
	fires.clear()
	for fid in w.home.items.keys():w.home.erase(fid)
	w.home.next_id=1

func fixtures()->void:
	# Install the same support, collision and presentation objects as a save
	# restore. Space them one per tile. Every design gets all three finishes.
	var start:=Time.get_ticks_usec()
	var kinds:=Art.DIMENSIONS.keys()
	for i in ROWS*COLS:
		var tile:=floor_key(i)
		var at:=FortPieces.place(tile)
		var fid:=i+1
		var kind:String=kinds[i%kinds.size()]
		# Deliberately extreme light density in front of the near camera.
		if absf(at.x)<=14. and absf(at.z-CENTER.z)<=14.:kind="Fireplace"
		var item:={"kind":kind,"pos":at,"slot":i%8,"style":(i/kinds.size())%3,"yaw":0.,"name":"Tester","stash":{}}
		w.home.install(fid,item)
		if kind=="Fireplace":
			fires.append(item.node.get_node("Design/Hearth"))
		elif kind=="Planter":
			w.home.life.crops[fid]={"kind":item.style,"done":0.,"watered":true}
		elif kind=="Stable" and w.home.life.families.size()<3:
			var pet:=w.home.life.families.size()
			w.home.life.families[pet]={"fid":fid,"count":3,"done":0.,"bond":2}
	w.home.next_id=ROWS*COLS+1
	w.home.life.art.dirty=true
	print("STAGE furniture=",w.home.items.size()," fireplaces=",fires.size()," ms=",float(Time.get_ticks_usec()-start)*.001)
	check(w.home.valid(w.home.state(true)),"Invalid save fixture")

func cpu_costs()->void:
	# These are microbenchmarks outside frame samples. The support sweep
	# normally runs once a second. Interaction probes are cached for 100 ms.
	var p:=w.local_player()
	for task in ["idle","support","nearby","copy_and_pack","plan_overlap"]:
		var runs:=64 if task!="idle" else 500
		var size:=0
		var start:=Time.get_ticks_usec()
		for i in runs:
			match task:
				"idle":w.home.tick(0.)
				"support":
					w.home.support_check=0.
					w.home.tick(0.)
				"nearby":w.home.nearby(p,true)
				"copy_and_pack":size=var_to_bytes(w.home.state(true)).size()
				"plan_overlap":
					for part in w.home.sites.design("Tavern",Vector3(0,.6,-28),0):
						w.home.sites.blocks_piece(part.kind,part.k,part.t)
		print("HOME_CPU ",task," mean_ms=",float(Time.get_ticks_usec()-start)*.001/runs," bytes=",size)

func move_party(center:Vector3)->void:
	for id in w.players:
		var p:FortPlayer=w.players[id]
		p.position=center+Vector3(((id-1)%4)*1.22-1.84,.07,1.4+((id-1)/4)*1.04)
		p.target_position=p.position
		p.velocity=Vector3.ZERO

func report(row:Array)->String:
	for i in row.size():
		if row[i] is float:row[i]="%.3f"%row[i]
	return ",".join(PackedStringArray(row))

func view(label:String,offset:Vector3,expected:int,book:=false)->void:
	eye.position=CENTER+offset
	eye.look_at(CENTER+FOCUS)
	w.phase_time=w.day_length()*.6
	var last:=Time.get_ticks_usec()
	var peak:=0.
	for i in WARMUP:
		await process_frame
		var now:=Time.get_ticks_usec()
		peak=maxf(peak,(now-last)*.001)
		last=now
	check(w.home.items.size()==expected,"Lost furniture at "+label)
	check(w.players.size()==8,"Lost a player")
	check(w.hud.house.open==book and w.hud.house.display.is_processing()==book,"Catalogue visibility mismatch at "+label)
	if not book:check(preview.render_target_update_mode==SubViewport.UPDATE_DISABLED,"Hidden preview still rendering")
	var active:=0
	for fire in fires:
		var light:=fire.get_node("RoomLight") as OmniLight3D
		if light.is_visible_in_tree() and eye.position.distance_to(light.global_position)<light.distance_fade_begin+light.distance_fade_length:active+=1
	if not fires.is_empty() and offset==FAR:
		check(active==0,"A far light is still active")
		for family in w.home.life.families.values():
			var pen:=w.home.items[family.fid].node.get_node("Harvest") as Node3D
			check(pen and not pen.is_visible_in_tree() and not pen.can_process(),"A far pen is still active")
	if label=="Furnished_near":check(active>0 and active<=24,"Local fireplace light budget exceeded")
	var frames:=PackedFloat64Array()
	var render_cpu:=0.
	var gpu:=0.
	var gpu_samples:=0
	var draws:=0.
	var tris:=0.
	var updates:=0
	var shown:=w.hud.house.display.camera.position
	var rid:=root.get_viewport_rid()
	var preview_rid:=preview.get_viewport_rid()
	w.perf.clear()
	w.profiling=true
	var start:=Time.get_ticks_usec()
	last=start
	while last-start<duration:
		await process_frame
		var now:=Time.get_ticks_usec()
		frames.append((now-last)*.001)
		last=now
		draws+=Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		tris+=Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
		render_cpu+=RenderingServer.viewport_get_measured_render_time_cpu(rid)
		var gpu_ms:=RenderingServer.viewport_get_measured_render_time_gpu(rid)
		# SubViewport timers keep the previous result between UPDATE_ONCE
		# requests. Only charge preview draws on actual camera updates.
		if not w.hud.house.display.camera.position.is_equal_approx(shown):
			shown=w.hud.house.display.camera.position
			updates+=1
			render_cpu+=RenderingServer.viewport_get_measured_render_time_cpu(preview_rid)
			gpu_ms+=RenderingServer.viewport_get_measured_render_time_gpu(preview_rid)
		if gpu_ms>0.:
			gpu+=gpu_ms
			gpu_samples+=1
	w.profiling=false
	var cadence:=updates*1000000./(last-start)
	check(cadence>0. and cadence<=33. if book else updates==0,"Unexpected preview cadence at "+label)
	var cpu:=0.
	for t in w.perf.values():cpu+=float(t)*.001
	var count:=frames.size()
	var slow:=0
	for i in count:
		if frames[i]>16.667:slow+=1
		raw.store_line("%s,%d,%.3f"%[label,i,frames[i]])
	frames.sort()
	# Empty cells mean the graphics backend did not expose timer queries.
	var row:=report([40,SEED,label,w.players.size(),expected,active,count,frames[count/2],frames[floori(count*.95)],frames[floori(count*.99)],frames[-1],slow,cpu/count,render_cpu/count if render_cpu>0. else "",gpu/gpu_samples if gpu_samples>0 else "",roundi(draws/count),roundi(tris/count),Performance.get_monitor(Performance.MEMORY_STATIC)/1048576.,Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.,int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),peak,cadence])
	print("SAMPLE ",row)
	csv.store_line(row);csv.flush()
	if "--captures" in OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out+label+".png")

func run()->void:
	if DisplayServer.get_name()=="headless":
		push_error("Use the windowed Compatibility renderer for this benchmark")
		quit(1);return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):out=arg.trim_prefix("--out=").trim_suffix("/")+"/"
		if arg=="--quick":duration=500000
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	csv=FileAccess.open(out+"FrameTimes.csv",FileAccess.WRITE)
	csv.store_line("build,seed,view,players,fittings,lights_in_range,frames,median_ms,p95_ms,p99_ms,max_ms,over_16_67_ms,world_process_mean_ms,render_cpu_mean_ms,render_gpu_mean_ms,draw_calls,primitives,static_MiB,video_MiB,nodes,arrival_peak_ms,preview_updates_per_s")
	raw=FileAccess.open(out+"Samples.csv",FileAccess.WRITE)
	raw.store_line("view,frame,frame_ms")
	seed(SEED)
	var main:Node=load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main.internet.stop()
	main.multiplayer.multiplayer_peer=OfflineMultiplayerPeer.new()
	for id in range(1,9):main.player_info[id]={"class":id-1,"name":"Dwarf "+str(id),"ready":true}
	main._start_world(SEED)
	w=main.world
	w.autosave_enabled=false
	for id in main.player_info:
		w.add_network_player(id,main.player_info[id])
		w.players[id].invulnerable=10000.
		w.players[id].set_physics_process(false)
	w.configure_opening_day()
	w.roads.trails.next_at=10000.
	w.set_hearth_level(3)
	eye=Camera3D.new()
	eye.far=2400.;eye.fov=62.
	w.add_child(eye)
	eye.current=true
	preview=w.hud.house.display.view
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	RenderingServer.viewport_set_measure_render_time(preview.get_viewport_rid(),true)
	for i in ROWS*COLS:w.pieces.recv_piece(floor_key(i),"WoodFloor",0,300.)
	move_party(CENTER)
	print("DISPLAY ",root.size," ",RenderingServer.get_video_adapter_name())
	await view("Empty_near",NEAR,0)
	await tavern()
	await view("Empty_far",FAR,0)
	fixtures()
	var limit:=ROWS*COLS
	await view("Furnished_far",FAR,limit)
	await view("Furnished_balcony",Vector3(6,19,26),limit)
	await view("Furnished_near",NEAR,limit)
	cpu_costs()
	for fire in fires:fire.hide()
	await view("No_flames_or_lights",NEAR,limit)
	for fire in fires:fire.show()
	for id in w.players:w.home.social.action(id,0,"dance",0)
	await view("Eight_dancing",NEAR,limit)
	check(w.home.social.poses.size()==8,"Dancing poses did not hold")
	w.hud.house.show_page("book",0)
	w.hud.house.collection(1)
	await view("Tavern_catalogue",NEAR,limit,true)
	w.hud.house.close_panel()
	await view("Catalogue_closed",NEAR,limit)
	csv.close();raw.close()
	main.queue_free()
	await create_timer(.55).timeout
	print("HOME40_PERF ", "PASS" if errors==0 else "FAIL")
	quit(errors)
