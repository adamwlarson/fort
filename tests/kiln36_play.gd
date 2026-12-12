extends SceneTree
var w:FortWorld
var p:FortPlayer
var main:Node
# Run the exported game with isolated user data, --fixed-fps 60 and this external script.
# Pass --output=<absolute path> after --. The movie frames are sampled at 30 fps.
var folder:String
var movie_frame:=0
func _initialize():run.call_deferred()
func snap(k:String):
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(folder+"shipped_"+k+".png")
	print("SHOT ",k," t ",w.clock," ",p.position)
func face(pos:Vector3):
	var aim:=pos-p.position
	p.look_yaw=atan2(-aim.x,-aim.z)
func walk(pos:Vector3,reach:float):
	Input.action_press("move_forward")
	for i in 235:
		if p.position.distance_to(pos)<reach:break
		face(pos)
		if i==123:Input.action_press("jump")
		if i==125:Input.action_release("jump")
		await process_frame
	Input.action_release("move_forward")
	await create_timer(.18).timeout
func run():
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--output="):folder=arg.trim_prefix("--output=").path_join("")
	if not folder.is_absolute_path():
		push_error("Pass --output=<absolute directory>")
		quit(2)
		return
	folder=folder.trim_suffix("/")+"/"
	DirAccess.make_dir_recursive_absolute(folder+"movie")
	seed(8402)
	main=load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await create_timer(.7).timeout
	main._solo()
	w=main.world;w.autosave_enabled=false;w.expedition.configure(8402);w.encounters.unlock(1)
	print("STARTER ",w.pieces.pieces.size()," BUILD ",GameData.VERSION)
	assert(w.pieces.pieces.size()==12)
	p=w.local_player()
	await create_timer(1.0).timeout
	await snap("opening")
	for i in 2:
		w.toggle_build_mode()
		w.construction.toggle_guide(p)
		var spot:=w.construction.suggested
		await create_timer(.4).timeout
		print("GUIDE ",i," ",spot)
		await snap("guide"+str(i))
		if not spot.is_finite():break
		await walk(spot,4.45)
		await snap("place"+str(i))
		w.place_build()
		w.toggle_build_mode()
		Input.action_press("interact")
		for m in 950:
			if w.defenses.size()<=i or not FortConstruction.pending(w.defenses[i+1]):break
			if m%55==0:print("WORKING ",w.clock," ",w.defenses[i+1].work," ",p.interact_timer," ",w.cooldowns)
			await process_frame
		Input.action_release("interact")
		print("WORK ",i," ",w.defenses.size()," ",w.construction.nearest(p)," ",w.shared.wood)
		await snap("built"+str(i))
	await walk(Vector3(2.35,.6,-2.38),.45)
	await walk(Vector3(1.65,.6,1.98),.40)
	p.look_yaw=0
	p.look_pitch=-.14;w.request_action("ready")
	await create_timer(3.55).timeout
	await snap("start")
	Input.action_press("repair")
	Input.action_press("attack")
	var ticks:=0
	while w.is_night and not w.ended and ticks<5400:
		ticks+=1
		if ticks%6==0:
			var near:=w._nearest_enemy(p.position,8)
			if near>=0 and p.health>0:
				face(w.enemies[near].node.position)
				var crowd:=0
				for e in w.enemies.values():
					if e.get("camp",-1)==-1 and e.node.position.length()<6:crowd+=1
				if p.ability_cooldown<=0 and crowd>=4:w.player_ability(p)
		if ticks%180==0:print("PLAY ",ticks," ",p.position," hp ",p.health," kills ",w.director.metrics.killed," atk ",p.attack_cooldown)
		await process_frame
		if ticks%2==0 and ((ticks>=1220 and ticks<1580) or (ticks>=3170 and ticks<3890) or (ticks>=4100 and ticks<4460)):
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg(folder+"movie/frame%04d.jpg"%[movie_frame],.964)
			movie_frame+=1
		if ticks in [950,1280,1600,2080,2600,2950,3350,3500,4100,4430,4900]:await snap("hold"+str(ticks))
	Input.action_release("attack");Input.action_release("repair")
	await create_timer(.7).timeout
	await snap("finish")
	print("GAME_OVER ",w.wave," ",w.ended," ",w.fort_health," ",w.director.report())
	main.queue_free()
	await process_frame;await process_frame
	var clock:=Time.get_ticks_msec()
	while Time.get_ticks_msec()-clock<500:await process_frame
	quit()
