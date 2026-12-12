extends SceneTree
## Render the real opening, then a deliberately staged mixed group at the north gate.
var main:Node
var w:FortWorld
var p:FortPlayer
func _initialize()->void:run.call_deferred()

func shot(tag:String,frames:=12)->void:
	for i in frames:await process_frame
	await RenderingServer.frame_post_draw
	var path:=ProjectSettings.globalize_path("res://build/kiln/")
	DirAccess.make_dir_recursive_absolute(path)
	root.get_texture().get_image().save_png(path+"review_"+tag+".png")
	print("SHOT ",tag)

func run()->void:
	seed(8402)
	main=load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await shot("menu")
	if "--all-roles" in OS.get_cmdline_user_args():
		for i in 8:
			main._on_class_selected(i)
			await shot("hero%d"%i,4)
			main.preview_dwarf.rotation.y=PI
			await shot("rear%d"%i,4)
		main._on_class_selected(0)
	main._solo()
	w=main.world
	w.autosave_enabled=false
	if w.pieces.pieces.is_empty():w.pieces.starter()
	w.expedition.configure(8402)
	w.encounters.unlock(1)
	p=w.local_player()
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	await shot("day",64)
	w._advance_phase()
	w.phase_time=49
	w.set_process(false)
	p.set_physics_process(false)
	p.position=Vector3(1.57,.60,2.18)
	p.camera_pivot.rotation=Vector3(-.145,0,0)
	for i in 42:w._update_lighting(.22)
	await shot("night",30)
	var group:=[
		["Raider",.12,-5.85],["Raider",2.2,-6.3],["Raider",3.55,-8.15],
		["Raider",-1.3,-8.56],["Raider",1.88,-9.31],["Brute",.27,-11.08],
		["EmberRunner",4.64,1.22],["Sapper",4.74,-5.0]]
	for i in group.size():
		var row:Array=group[i]
		var pos:=Vector3(row[1],.61 if row[2]>-10 else .38,row[2])
		var id:=5601+i
		w.recv_enemy(id,row[0],pos,100.)
		var enemy:Dictionary=w.enemies[id]
		enemy.node.rotation.y=atan2(-pos.x,-pos.z)
		enemy.anim.play("Walk")
		enemy.anim.advance(.083+i*.029)
	for i in group.size():w.enemies[5601+i].moving=true
	w._animate_enemies(.016)
	w.hud.hide();w.readability.hide()
	await shot("gate")
	for f in 36:
		for i in group.size():
			var e:Dictionary=w.enemies[5601+i]
			if f==0:e.anim.play("Attack")
			e.anim.advance(1./60.)
		if f in [11,20]:await shot("impact"+str(f),1)
	w.hud.show();w.readability.show()
	w.fort_health=0
	w.recv_end(false)
	await shot("lost")
	main.queue_free()
	await create_timer(.55).timeout
	quit()
