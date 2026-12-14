extends SceneTree
## Compare the prepared samples with a fresh synchronous bake. No gameplay
## nodes or collision may appear in the next band until the ward opens.
var failures:=0
func _initialize()->void:run.call_deferred()

func check(value:bool,message:String)->void:
	if not value:failures+=1
	print("PASS " if value else "FAIL ",message)

func run()->void:
	var main:Node=load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main.internet.stop()
	main.multiplayer.multiplayer_peer=OfflineMultiplayerPeer.new()
	main.player_info={1:{"class":0,"name":"Scout","ready":true}}
	main._start_world(3434)
	var w:FortWorld=main.world
	w.autosave_enabled=false
	w.add_network_player(1,main.player_info[1])
	w.configure_opening_day()
	w.pieces.starter()
	w.set_process(false)
	var frontier:FortFrontier=w.frontier
	frontier.set_process(false)
	w.clock=2.
	w.is_night=true
	frontier._process(.01)
	check(FortGround.planning_level==0 and frontier.prepared_level==0,"no staging in a raid")
	w.is_night=false
	for level in [2,3,4]:
		var old_resources:=w.resource_nodes.size()
		var old_radius:=FortGround.fine_radius
		var old_bodies:=w.find_children("*","StaticBody3D",true,false).size()
		for i in 800:
			frontier._process(.016)
			if frontier.prepared_level==level:break
		check(frontier.prepared_level==level and w.hearth_level==level-1,"tier %d prepared behind closed ward"%level)
		check(old_bodies==w.find_children("*","StaticBody3D",true,false).size() and old_resources==w.resource_nodes.size() and old_radius==FortGround.fine_radius,"no early bodies, resources or fine terrain")
		if not FortGround.headless and level<=3:
			check(frontier.waiting_grove and not frontier.waiting_grove.is_visible_in_tree(),"landmarks still hidden")
		var staged:=FortGround.prepared.duplicate()
		var next_radius:=w.frontier_radius()+(90. if level==3 else 80.)+34.
		var same:=true
		# The initial rendered terrain already covers the whole second ward.
		for ci in FortGround.fine.size():
			var expected:bool=FortGround.fine[ci].is_empty() and FortGround._inside(ci,next_radius)
			same=same and staged.has(ci)==expected
		for ci in staged:
			var samples:=FortGround._sample(ci,FortGround.FINE,FortGround.FN)
			same=same and samples[0]==staged[ci].samples[0] and samples[1]==staged[ci].samples[1]
		check(same,"all %d chunks match synchronous heights and weights"%staged.size())
		w.set_hearth_level(level)
		for ci in staged:
			same=same and FortGround.fine[ci]==staged[ci].core and FortGround.nodes[ci].body.get_child(0).shape.map_data==staged[ci].core
		check(same and FortGround.prepared.is_empty(),"render and physics share activated samples")
		if not FortGround.headless and level<=3:
			var grove:=frontier.get_node("OuterMarchTier%d"%level) as Node3D
			check(grove.is_visible_in_tree() and grove.has_node("LivingGroundcover") and grove.has_node(frontier.Wilds.TITLES[(level-2)*2]),"grass and landmarks appear on activation")
		for i in 72:
			if not w.resource_nodes.has(1000+level*100+i):failures+=1
		if level==3:
			# The incoming eastern arc originally landed under the quarry shelf.
			var lane_ok:=true
			var count:=0
			var positions:Dictionary={}
			for degree in range(78,97):
				var id:=w.next_enemy_id
				if not w._spawn_enemy("Raider",deg_to_rad(degree)):
					lane_ok=false;break
				var at:Vector3=w.enemies[id].node.position
				lane_ok=lane_ok and not FortRustscar.on_terrace(at) and FortSiegeIndicators.sector(at)==1 and absf(Vector2(at.x,at.z).length()-130.)<.01
				positions[at]=true
				count+=1
				w.recv_enemy_dead(id)
			check(lane_ok and count==19 and positions.size()>7,"quarry arrivals remain spread on the advertised lane and radius")
		await process_frame
	# Simulate an immediate second unlock or a join with only a partial cache.
	for i in 11:frontier._process(.016)
	w.set_hearth_level(6)
	check(frontier.built_level==6 and FortGround.prepared.is_empty() and w.resource_nodes.has(1671),"partial work and skipped levels finish immediately")
	main.queue_free()
	for i in 3:await process_frame
	print("EXPANSION41_RESULT ","PASS" if not failures else "FAIL")
	quit(1 if failures else 0)
