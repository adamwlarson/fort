extends SceneTree
# Close-up sheets of how tools sit in the dwarf's hand through each working clip, on foot and riding.
# Each sheet: three moments of the clip across; front-quarter view, hand close-up, then from above
# and behind (so a rider's swing can be checked against the pony).
const CELL:=Vector2i(640,360)
var w:FortWorld
var camera:Camera3D
func _initialize()->void:run.call_deferred()
func grab()->Image:
	await create_timer(.1).timeout;await RenderingServer.frame_post_draw
	var image:=root.get_texture().get_image();image.resize(CELL.x,CELL.y,Image.INTERPOLATE_LANCZOS);image.convert(Image.FORMAT_RGBA8);return image
func sheet(name:String,p:FortPlayer,weapon:String,action:String,ride:bool)->void:
	var result:=Image.create(CELL.x*3,CELL.y*3,false,Image.FORMAT_RGBA8)
	p.set_travel_mode(1 if ride else 0);p.equip_weapon(weapon);p.action_time=0
	var at:=p.position+Vector3(0,(.65 if ride else 0.0),0)
	for column in 3:
		p.set_physics_process(true);await create_timer(.25).timeout
		if action!="":p.play_action(action)
		await physics_frame;await physics_frame
		p.set_physics_process(false)
		var player:=p.animation_player
		player.seek(player.current_animation_length*[.02,.25,.47][column],true);player.pause()
		for row in 3:
			var skeleton:Skeleton3D=p.equipment.skeleton
			var hand:Vector3=(skeleton.global_transform*skeleton.get_bone_global_pose(skeleton.find_bone("hand.R"))).origin
			if row==0:camera.fov=30;camera.position=at+Vector3(-2.0,1.3,2.6);camera.look_at(at+Vector3(0,.95,.2))
			elif row==1:camera.fov=24;camera.position=hand+Vector3(-1.1,.25,.75);camera.look_at(hand)
			else:camera.fov=30;camera.position=at+Vector3(-.6,4.2,-2.2);camera.look_at(at+Vector3(0,.8,.3))
			result.blit_rect(await grab(),Rect2i(Vector2i.ZERO,CELL),Vector2i(column*CELL.x,row*CELL.y))
		player.play()
	result.save_png(ProjectSettings.globalize_path("res://build/grip33_%s.png"%name))
func run()->void:
	var main:Node=load("res://scenes/main.tscn").instantiate();root.add_child(main);main.port_edit.value=24863;main._host();main._start_match()
	w=main.world;w.set_process(false);w.hud.visible=false
	for label in w.find_children("*","Label3D",true,false):label.visible=false
	var classes:=[1]
	var only:=""
	for arg in OS.get_cmdline_user_args():
		if arg=="--all-classes":classes=[1,2,3,4]
		if arg=="--alt-classes":classes=[5,6,7,8]
		if arg.begins_with("--only="):only=arg.trim_prefix("--only=")
	camera=Camera3D.new();w.add_child(camera);camera.fov=30;camera.current=true
	for class_id in classes:
		var id:=1
		if class_id!=w.local_player().class_id:id=100+class_id;w.recv_player(id,{"name":"Hero","class":class_id})
		var p:FortPlayer=w.players[id]
		for q in w.players.values():q.visible=q==p
		p.position=FortGround.on(Vector3(-24,0,22),0.0);p.target_position=p.position;p.visual_root.rotation.y=0;p.target_yaw=0;p.nameplate.visible=false;p.velocity=Vector3.ZERO
		p.owned_weapons=PackedStringArray(["Axe","Hammer"])
		var tag:="c%d_"%class_id
		if only=="" or only=="idle":await sheet(tag+"idle",p,"Axe","",false)
		if only=="" or only=="gather":await sheet(tag+"gather",p,"Axe","gather",false)
		if only=="" or only=="build":await sheet(tag+"build",p,"Axe","construct",false)
		if only=="" or only=="swing":await sheet(tag+"swing",p,"Axe","attack",false)
		if only=="" or only=="ride":await sheet(tag+"ride",p,"Axe","",true)
		if only=="" or only=="ride_gather":await sheet(tag+"ride_gather",p,"Axe","gather",true)
		if only=="" or only=="ride_build":await sheet(tag+"ride_build",p,"Axe","construct",true)
		if only=="" or only=="ride_swing":await sheet(tag+"ride_swing",p,"Axe","attack",true)
	main.queue_free();await process_frame;print("GRIP33_REVIEW_CAPTURED");quit()
