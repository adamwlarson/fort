extends SceneTree
var failed:=0
var w:FortWorld
var cam:Camera3D
var p:FortPlayer
var out:=""
var frames:=0
var film:=false
func _initialize()->void:run.call_deferred()
func check(ok:bool,detail:String)->void:
	print(("PASS " if ok else "FAIL ")+detail)
	if not ok:failed+=1
func snap(tag:String,at:Vector3,look:Vector3)->void:
	if DisplayServer.get_name()=="headless":return
	cam.position=at;cam.look_at(look)
	for i in 45:await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out+tag+".png")
	print("SHOT ",tag," draws ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	if not film or not tag.ends_with("side"):return
	var path:=out+"travel/"
	DirAccess.make_dir_recursive_absolute(path)
	for i in 216:
		var alpha:=i/215.
		var delta:=at-look
		cam.position=look+delta.rotated(Vector3.UP,alpha*.51-.255)*(1.03-alpha*.16)+Vector3.UP*(alpha*3.-1.5)
		cam.look_at(look)
		await process_frame
		if i%2==0:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg(path+"frame%04d.jpg"%frames,.964)
			frames+=1

func run()->void:
	var main:Node=load("res://scenes/main.tscn").instantiate()
	root.add_child(main);main._solo()
	w=main.world;p=w.local_player()
	w.autosave_enabled=false;w.expedition.configure(8402);w.encounters.unlock(1)
	w.set_process(false);p.set_physics_process(false)
	w.hud.hide();w.readability.hide();p.hide()
	out=ProjectSettings.globalize_path("res://build/realms/")
	for a in OS.get_cmdline_user_args():
		if a=="--film":film=true
		if a.begins_with("--out="):out=a.trim_prefix("--out=").trim_suffix("/")+"/"
	DirAccess.make_dir_recursive_absolute(out)
	cam=Camera3D.new();cam.far=2200;cam.fov=61;w.add_child(cam);cam.current=true
	var realms:=w.expedition.realms
	for level in range(2,9):
		w.set_hearth_level(level)
		if level<4:continue
		var kind:String=w.expedition.biome(level).rare
		var sites:=realms.shrines.filter(func(s):return s.tier==level)
		check(sites.size()==4,kind+" has four roadside wonders")
		if sites.is_empty():continue
		var ore:int=1000+level*100+5
		var asset:Node3D=w.resource_nodes[ore].node.get_child(0)
		check(asset.find_children("*","MeshInstance3D",true,false).size()==1 and asset.has_node("SolidGeometry"),"unique "+kind+" model and collider")
		w.recv_resource(ore,2,false)
		check(asset.scale.x<.8 and asset.visible,"partial "+kind+" harvest")
		w.recv_resource(ore,0,false)
		check(not asset.get_parent().visible and asset.get_node("SolidGeometry").collision_layer==0,"depleted "+kind)
		w.recv_resource(ore,6,false)
		var here:Vector3=sites[0].node.position
		check(not realms.claim(w,1),"out of reach "+kind+" rejected")
		p.position=here+Vector3(0,0,3.7)
		for i in 28:FortVista.update_light(w,.26,.38)
		check(realms.last_region==kind,"regional weather "+kind)
		print("LAND ",level," ",kind," ",here)
		await snap(kind,here+Vector3(-6.4,5.5,22),here+Vector3.UP*9.)
		if kind in ["spore","cinder"]:
			w.is_night=true
			for i in 40:FortVista.update_light(w,.25,.43)
		var eye:=Vector3(-6.8,4.4,23) if kind in ["resin","cinder"] else Vector3(13.3,5.6,20.)
		await snap(kind+"side",here+eye,here+Vector3.UP*8.8)
		w.is_night=false
		var before:int=w.shared.get(kind,0)
		check(realms.claim(w,1) and not realms.claim(w,1) and w.shared[kind]==before+5,"unique shared reward for "+kind)
		p.position=sites.back().node.position+Vector3(3.5,0,0)
		check(not realms.claim(w,1),"other copies cannot double charge "+kind)
		p.position=Vector3.ZERO
	var data:=w.expedition.state()
	var copy:=FortExpedition.new(w)
	copy.receive(data)
	check(copy.realms.marks.size()==5,"all five designs survive state sync")
	check(FortSave.validate(FortSave.capture(w))=="","seed and bound wonders save cleanly")
	for i in 40:FortVista.update_light(w,.2,.38)
	check(realms.last_region=="","hearth has no outer weather")
	main.queue_free()
	# The dummy audio mixer drains in wall time even with a fixed rendering step.
	var drained:=Time.get_ticks_msec()+400
	while Time.get_ticks_msec()<drained:await process_frame
	print("REALMS38_RESULT ","PASS" if failed==0 else "FAIL")
	quit(0 if failed==0 else 1)
