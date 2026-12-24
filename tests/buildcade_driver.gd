extends SceneTree
## Launched against a packaged Fort.exe by tests/run_buildcade.ps1.
var game:Node
var exchange:String
var save
var is_host:bool
var sdk
var invited:=OS.get_environment("FORT_TEST_INVITED")=="1"

func _initialize()->void:
	run.call_deferred()

func until(condition:Callable,seconds:=35.0)->bool:
	var end:=Time.get_ticks_msec()+int(seconds*1000)
	while Time.get_ticks_msec()<end:
		if condition.call():return true
		await create_timer(.08).timeout
	return false

func fail(why:String)->void:
	printerr("FORT MENU FAIL ",why)
	quit(1)

func finish(mode:String)->void:
	print("FORT MENU PASS ",mode)
	game.multiplayer.multiplayer_peer.close()
	game.multiplayer.multiplayer_peer=OfflineMultiplayerPeer.new()
	game.queue_free()
	await create_timer(.25).timeout
	quit()

func visible_text(node:Node)->String:
	if node is CanvasItem and not node.visible:return ""
	var s:String=node.text if node is Label or node is Button or node is LineEdit else ""
	for child in node.get_children():s+=" "+visible_text(child)
	return s

func clear_of_ip()->bool:
	var page:=visible_text(game.menu)
	for part in ["127.0.0.1","UDP","router","UPnP","IP:","COPY IP","Network settings"]:
		if part in page:return false
	return not is_instance_valid(game.address_edit) and not is_instance_valid(game.internet_toggle)

func check_invites(container:Control,expected:String)->bool:
	var opener:=container.find_child("InviteFriends",true,false) as Button
	if not opener or not opener.is_visible_in_tree():return false
	opener.pressed.emit()
	var panel=game.invites
	if not await until(func():return panel.visible and not panel.loading,8.):return false
	await process_frame
	if not root.get_visible_rect().encloses(panel.panel.get_global_rect()):return false
	if expected=="empty":
		if not panel.actions.is_empty() or not "No friends" in panel.message.text:return false
	else:
		if panel.actions.size()!=1 or not "GuestTester" in visible_text(panel.rows):return false
		var action:Button=panel.actions.values()[0]
		if action.text!=expected:return false
		if expected=="Invite":
			if container==game.lobby:
				action.pressed.emit()
				if not await until(func():return not action.disabled and "friends in Buildcade" in panel.message.text,5.):return false
				print("FORT INVITE PASS rejection and retry")
			action.pressed.emit()
			if not action.disabled:return false
			if not await until(func():return action.text=="Invited",8.):return false
			if not action.disabled or not "Invite sent" in panel.message.text:return false
			print("FORT INVITE PASS ", "lobby" if container==game.lobby else "expedition")
		elif not action.disabled:return false
	var escape:=InputEventKey.new()
	escape.keycode=KEY_ESCAPE
	escape.pressed=true
	Input.parse_input_event(escape)
	await process_frame
	await process_frame
	return not panel.visible and container.is_visible_in_tree()

func run()->void:
	var dir:=OS.get_environment("BUILDCADE_TEST_SAVES")
	if dir.is_empty():return fail("isolated save folder required")
	save=load("res://scripts/fort_save.gd")
	save.test_directory=dir
	game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	sdk=root.get_node("Buildcade")
	if not sdk.edition or not clear_of_ip():return fail("title shows direct networking")
	if not sdk.connected():
		if not game.connection_buttons.get_child(0).disabled or not "sign in" in game.status_label.text:
			return fail("offline guidance")
		game._solo()
		game.world.shared.wood+=54
		if not game.world.save_expedition("slot1"):return fail("offline save")
		var original:int=game.world.expedition.seed_value
		var stock:int=game.world.shared.wood
		game._leave_game()
		await process_frame;await process_frame
		game.save_menu.open_panel(false)
		game.save_menu.choose("slot1")
		# Since Fort 54 a solo load goes through the same loading curtain a crew gets.
		if not await until(func():return is_instance_valid(game.world) and not is_instance_valid(game.entry)):return fail("offline load timed out")
		if game.world.expedition.seed_value!=original or game.world.shared.wood!=stock or not game.multiplayer.multiplayer_peer is OfflineMultiplayerPeer:
			return fail("offline restore")
		await finish("offline");return
	exchange=OS.get_environment("FORT_ROOM_TEST_DIR")
	if exchange.is_empty():return fail("code exchange directory required")
	is_host=OS.get_environment("FORT_ROOM_TEST_PLAYER")=="host"
	if not await until(func():return not sdk.player.is_empty()):return fail("identity")
	if not invited or is_host:
		if not sdk.role.is_empty() or not game.room_code.visible:return fail("unexpected preselected room")
	if is_host:
		# Cancel before the create response. Its late success must not open a lobby.
		game.connection_buttons.get_child(0).pressed.emit()
		game.cancel_connection.pressed.emit()
		if not await until(func():return not game.returning_to_menu and not sdk.busy()):return fail("cancel")
		if game.lobby_active or not sdk.role.is_empty():return fail("stale room")
		game.connection_buttons.get_child(0).pressed.emit()
		if not await until(func():return game.lobby_active):return fail("host: "+game.status_label.text)
		if sdk.code.length()!=10 or not sdk.code in visible_text(game.lobby) or not "COPY CODE" in visible_text(game.lobby):
			return fail("room code and copy button")
		if invited:
			if not await until(func():return FileAccess.file_exists(exchange+"/mutual")):return fail("mutual friends")
			if not await check_invites(game.lobby,"Invite"):return fail("lobby invite")
		else:
			if not await check_invites(game.lobby,"empty"):return fail("empty friend list")
			var code:=FileAccess.open(exchange+"/invite",FileAccess.WRITE)
			code.store_string(sdk.code)
			code.close()
	elif invited:
		if not await until(func():return game.lobby_active and sdk.role=="guest"):return fail("preset room")
		if game.lobby.find_child("InviteFriends",true,false):return fail("guest invitation controls")
		print("FORT INVITE PASS guest launched straight into the private lobby")
	else:
		var join_button:Button=game.connection_buttons.get_child(1)
		if join_button.text!="PASTE & JOIN":return fail("missing paste shortcut")
		game.read_clipboard=func():return "unrelated clipboard contents"
		join_button.pressed.emit()
		if game.connecting or not game.room_code.text.is_empty():return fail("unrelated clipboard exposed")
		game.room_code.text="127.0.0.1"
		game.room_code.text_changed.emit(game.room_code.text)
		if join_button.text!="JOIN ROOM":return fail("missing typed join")
		join_button.pressed.emit()
		if game.connecting or not "code" in game.status_label.text:return fail("accepted address")
		game.room_code.text="0000000000"
		game.room_code.text_submitted.emit(game.room_code.text)
		if not await until(func():return not game.connecting and not sdk.busy()):return fail("bad code")
		if not "code" in game.status_label.text:return fail("invalid code guidance")
		if not await until(func():return FileAccess.file_exists(exchange+"/invite")):return fail("invite")
		game.room_code.clear()
		if join_button.text!="PASTE & JOIN":return fail("paste shortcut after clearing")
		var code:=FileAccess.get_file_as_string(exchange+"/invite").to_lower()
		game.read_clipboard=func():return " "+code.left(5)+"-"+code.right(5)+"\n"
		join_button.pressed.emit()
	if not await until(func():return game.player_info.size()==2):return fail("lobby: "+game.status_label.text)
	if not clear_of_ip() or not "Buildcade" in visible_text(game.lobby):return fail("lobby guidance")
	if not is_host:
		game.lobby_action.pressed.emit()
		if not await until(func():return is_instance_valid(game.world) and game.world.players.size()==2):return fail("guest world")
		var world=game.world
		world.local_player().set_physics_process(false)
		if not game.last_entry_steps.has("Syncing with the host"):return fail("missing staged sync")
		if not await until(func():return game.crew_ping()>0,8.):return fail("relay ping")
		print("FORT RELAY PING PASS ",game.crew_ping()," ms  arrival ",game.last_entry_ms," ms")
		var ack:=FileAccess.open(exchange+"/joined",FileAccess.WRITE)
		ack.store_string(str(game.world.expedition.seed_value))
		ack.close()
		if not await until(func():return "Free Mira" in world.context_prompt(world.local_player())):return fail("guest rescue prompt")
		world.player_interact(world.local_player())
		if not await until(func():return world.encounters.legion.freed and "Raise" in world.context_prompt(world.local_player())):return fail("guest chest prompt")
		world.player_interact(world.local_player())
		if not await until(func():return world.encounters.legion.held and "Greatmaul" in world.local_player().owned_weapons):return fail("guest faction reward")
		world.request_action("ready")
		print("FORT RELAY BRIARWATCH PASS guest")
		if not await until(func():return not is_instance_valid(game.world) and not game.returning_to_menu and not sdk.busy()):return fail("host departure")
		if not "Buildcade" in game.status_label.text or not clear_of_ip():return fail("lost room guidance")
		await finish("guest");return
	if not await until(func():return game._crew_ready()):return fail("crew ready")
	game.lobby_action.pressed.emit()
	if not await until(func():return game.ready_peers.size()==1 and FileAccess.file_exists(exchange+"/joined")):return fail("host world")
	var original:int=game.world.expedition.seed_value
	if str(original)!=FileAccess.get_file_as_string(exchange+"/joined"):return fail("world mismatch")
	print("FORT SHARED WORLD ",original)
	if invited:
		game.world.toggle_pause()
		if not await check_invites(game.world.hud.menu,"In room"):return fail("friend already in room")
		game.world.toggle_pause()
	# Drive two guest interactions across the actual relay. The host stages
	# combat here so this test depends only on delivery and save continuity.
	var w=game.world
	w.set_process(false)
	w.local_player().set_physics_process(false)
	w.set_hearth_level(2)
	var legion=w.encounters.legion
	var site=legion.keep()
	w.encounters.activate(202)
	w.broadcast("recv_full",[w.full_state()])
	for id in w.players:w.broadcast("recv_teleport",[id,site.node.position+Vector3(-2.51,0,1.35)])
	if not await until(func():return legion.freed):return fail("host rescue request")
	for phase in 2:
		for id in w.encounters.members(202):w._damage_enemy(id,9999.)
		w.clock+=1.;w.encounters.next_check=0.;w.encounters.tick()
	if not legion.stormed or site.phase!="cleared":return fail("host fortress clear")
	w.ready_votes.clear()
	w.broadcast("recv_full",[w.full_state()])
	for id in w.players:w.broadcast("recv_teleport",[id,site.chest.global_position])
	if not await until(func():return legion.held and w.ready_votes.size()==1):return fail("host claim request")
	if not game.world.save_expedition("slot1"):return fail("host save")
	var digest:=FileAccess.get_sha256(save.path("slot1"))
	game._leave_game()
	if not await until(func():return not game.returning_to_menu and not sdk.busy()):return fail("leave")
	game.save_menu.open_panel(false)
	game.save_menu.choose("slot1")
	if not await until(func():return game.lobby_active):return fail("resume room")
	if game.pending_save.is_empty() or sdk.role!="host":return fail("resume state")
	game.lobby_action.pressed.emit()
	if not await until(func():return is_instance_valid(game.world)):return fail("host resume entry")
	if game.world.expedition.seed_value!=original or FileAccess.get_sha256(save.path("slot1"))!=digest:
		return fail("changed save or world")
	if not game.world.encounters.legion.held or "Greatmaul" not in game.world.local_player().owned_weapons:
		return fail("missing fortress on resume")
	print("FORT RELAY BRIARWATCH PASS host restore")
	var invite_button:Button=game.world.hud.menu.find_child("CopyRoomCode",true,false)
	if not invite_button or not sdk.code in invite_button.text:return fail("late join code")
	if invited:
		game.world.toggle_pause()
		if not await check_invites(game.world.hud.menu,"Invite"):return fail("in-game invite")
		game.world.toggle_pause()
	print("FORT RESTORE PASS ",original)
	# Lose the relay while the host still has unsaved state.
	await sdk._post("leave")
	sdk._check_at=0
	if not await until(func():return sdk.role.is_empty() and not sdk.busy()):return fail("relay loss")
	if not is_instance_valid(game.world) or invite_button.visible or not game.world.save_expedition("slot2"):
		return fail("cannot save after disconnect")
	if game.world.hud.menu.find_child("InviteFriends",true,false).visible:return fail("invite after disconnect")
	print("FORT DISCONNECT SAVE PASS")
	game._leave_game()
	if not await until(func():return not game.returning_to_menu and not sdk.busy()):return fail("close")
	await finish("host")
