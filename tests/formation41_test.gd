extends SceneTree
## Turn the camera through a live formation. Off-screen puppets must remain
## drawable, including shadows, and the activation must be reversible.
var failures:=0
var w:FortWorld
var camera:Camera3D
const SIZE:=64
const FIRST:=998100

func _initialize()->void:run.call_deferred()

func check(ok:bool,message:String)->void:
	if not ok:failures+=1
	print("PASS " if ok else "FAIL ",message)

func advance(frames:int)->void:
	for frame in frames:
		await process_frame
		w.clock+=.025
		w._animate_enemies(.025)
		w.crowd.draw()
		var drawn:=0
		for i in SIZE:
			var e:Dictionary=w.enemies[FIRST+i]
			if e.batch_actor.surface.is_visible_in_tree():drawn+=1
		drawn+=w.crowd.groups.Raider.mesh.visible_instance_count
		if drawn!=SIZE:
			check(false,"missing or duplicate model on frame %d"%frame)
			return

func run()->void:
	if DisplayServer.get_name()=="headless":
		printerr("Run the camera test with rendering enabled")
		quit(1);return
	var main:Node=load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main.internet.stop()
	main.multiplayer.multiplayer_peer=OfflineMultiplayerPeer.new()
	main.player_info={1:{"class":0,"name":"Scout","ready":true}}
	main._start_world(3434)
	w=main.world
	w.autosave_enabled=false
	w.add_network_player(1,main.player_info[1])
	w.set_process(false)
	w.local_player().set_physics_process(false)
	camera=Camera3D.new()
	w.add_child(camera)
	camera.position=Vector3(0,4,0)
	camera.current=true
	for i in SIZE:
		var pos:=Vector3((i%8)-3.5,0,-25.-i/8)
		w.recv_enemy(FIRST+i,"Raider",pos,99.)
		w.enemies[FIRST+i].moving=true
	await advance(24)
	var group:MultiMesh=w.crowd.groups.Raider.mesh
	check(group.visible_instance_count==SIZE,"all walkers share one mesh in front of the camera")
	camera.rotation.y=PI
	await advance(22)
	check(group.visible_instance_count==0,"no shared uploads needed behind the camera")
	camera.rotation.y=0.
	await advance(24)
	check(group.visible_instance_count==SIZE,"turning back restores the full formation")
	w.enemies[FIRST].attack=1.2
	await advance(2)
	check(group.visible_instance_count==SIZE-1 and w.enemies[FIRST].anim.current_animation=="Attack","windup returns to its individual rig")
	w.recv_enemy_hit(FIRST+1,89.,10.)
	await advance(1)
	check(group.visible_instance_count==SIZE-2 and w.enemies[FIRST+1].batch_actor.surface.visible,"hit reaction uses the individual mesh")
	camera.position.z=-25.
	await advance(1)
	check(group.visible_instance_count==0,"close camera sees every individual rig")
	main.queue_free()
	for i in 4:await process_frame
	print("FORMATION41_RESULT ","PASS" if not failures else "FAIL")
	quit(failures)
