extends SceneTree
## Fixed-step input playthrough. Only the rendezvous outside the south gate is staged.
## No stat, cooldown, HP or enemy edits. The default dwarf uses the starting axe.
var p:FortPlayer
var w:FortWorld
func _initialize()->void:run.call_deferred()
func steer(goal:Vector3,stop:float)->void:
	var aim:=goal-p.position;aim.y=0.
	if aim.length()>.2:p.look_yaw=atan2(-aim.x,-aim.z)
	if aim.length()>stop:Input.action_press("move_forward")
	else:Input.action_release("move_forward")
func use()->void:
	var ev:=InputEventKey.new();ev.physical_keycode=KEY_E;ev.keycode=KEY_E;ev.pressed=true
	Input.parse_input_event(ev);await physics_frame
	ev=ev.duplicate();ev.pressed=false;Input.parse_input_event(ev)
func run()->void:
	if not "--fort-test" in OS.get_cmdline_user_args():quit(1);return
	FortSave.test_directory=OS.get_user_data_dir()+"/fort51-play-"+str(OS.get_process_id())
	FortGround.home_override=FortGround.HOME;seed(3434)
	var main:Node=load("res://scenes/main.tscn").instantiate()
	root.add_child(main);main._solo()
	w=main.world;w.autosave_enabled=false;w.expedition.configure(3434)
	w.set_hearth_level(2)
	p=w.local_player()
	var l=w.encounters.legion
	var base:Vector3=l.keep().node.position
	for i in 20:await physics_frame
	w.recv_teleport(1,base+Vector3(0.,0.,17.),false)
	var saw:=false;var dodges:=0;var low:=p.health
	for tick in 3600:
		if p.health<=0 or l.held:break
		low=minf(low,p.health)
		if not l.freed:
			steer(base+Vector3(0.,0.,1.5) if p.position.z>base.z+2.75 else base+l.Art.PRISON,1.58)
			if "Free Mira" in w.context_prompt(p):await use()
		elif l.keep().phase=="cleared":
			Input.action_release("attack");steer(l.keep().chest.global_position,1.8)
			if "Raise" in w.context_prompt(p):await use()
		else:
			var target:Dictionary={}
			var best:=INF
			for id in w.encounters.members(202):
				var e:Dictionary=w.enemies[id]
				var cost:float=p.position.distance_to(e.node.position)+(7. if e.kind=="Thornseer" else 0.)
				if cost<best:best=cost;target=e
			if target.is_empty():Input.action_release("move_forward")
			else:
				var at:Vector3=target.node.position
				if target.kind=="Vargan":saw=true
				if target.get("briar_cast","")=="cross":
					var safe:Vector3=at+Vector3(2.05,0,2.05).rotated(Vector3.UP,target.briar_heading)
					steer(safe,.33)
				elif target.get("briar_cast","")=="quake":
					if p.position.distance_to(at)<5.1:
						dodges+=1;steer(p.position+at.direction_to(p.position)*4.,0.)
					else:Input.action_release("move_forward")
				else:steer(at,1.53)
				if p.position.distance_to(at)<2.75:Input.action_press("attack")
				else:Input.action_release("attack")
		if tick%300==0:print("PLAY ",tick/60," s  feet=",p.position-base," hp=",p.health," site=",l.keep().phase," rescued=",l.freed," enemies=",w.encounters.members(202))
		await physics_frame
	Input.action_release("move_forward");Input.action_release("attack")
	var ok:bool=l.freed and l.held and saw and p.health>0 and "Greatmaul" in p.owned_weapons
	print("BLACKTHORN_PLAY_RESULT ","PASS" if ok else "FAIL"," HP floor=",low," HP left=",p.health," dodge frames=",dodges," clock=",w.clock)
	main.queue_free();await process_frame;quit(0 if ok else 1)
