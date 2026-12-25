extends Node
## Buildcade's native API owns room membership and the WebSocket tunnel.
## Fort's ENet transport only talks to the local end of that tunnel.
signal room_lost
signal room_members_changed

const OFFLINE := "For co-op, sign in to Buildcade and relaunch Fort from your library. Solo and local saves are available."
const LOST := "Buildcade room disconnected. Keep the launcher open and rejoin using a fresh code."
const LOOPBACK := "127.0.0.1"
var edition := false
var player: Dictionary = {}
var player_name := ""
var launch_role := ""
var _launch_port := 0
var _base := ""
var _token := ""

var role := ""
var port := 0
var code := ""
var _room_id := ""
var members: Dictionary = {}
var room_capacity := 0
var _checking := false
var _check_at := 0
var _misses := 0
var _opening := false
var _closing := false
var _cancelled := false

func _ready() -> void:
	# The manifest still identifies a signed-out launch with no session variables.
	for prefix in ["BUILDCADE_", "GAMEDROP_"]:
		if OS.has_environment(prefix+"URL") or OS.has_environment(prefix+"TOKEN") or OS.has_environment(prefix+"ROLE"):
			edition = true
			_base = OS.get_environment(prefix+"URL")
			_token = OS.get_environment(prefix+"TOKEN")
			player_name = OS.get_environment(prefix+"PLAYER").strip_edges().left(18)
			launch_role = OS.get_environment(prefix+"ROLE")
			_launch_port = OS.get_environment(prefix+"PORT").to_int()
			break
	var dir := install_folder(OS.get_executable_path())
	edition = edition or FileAccess.file_exists(dir.path_join("buildcade.json")) or FileAccess.file_exists(dir.path_join("gamedrop.json"))
	if connected():_identify()

## The folder the package was unpacked into. On a Mac the program sits inside Fort.app, and the
## manifest has to stay outside it or the app's signature breaks.
static func install_folder(program: String) -> String:
	var dir := program.get_base_dir()
	return dir.trim_suffix("/Contents/MacOS").get_base_dir() if dir.ends_with(".app/Contents/MacOS") else dir

func connected() -> bool:
	var prefix := "http://127.0.0.1:"
	if _token.is_empty() or not _base.begins_with(prefix) or not _base.ends_with("/v1/"):return false
	var value := _base.trim_prefix(prefix).trim_suffix("/v1/")
	return value == str(value.to_int()) and value.to_int()>=1 and value.to_int()<=65535

func _post(method: String, body := {}) -> Dictionary:
	if not connected():return {"error":OFFLINE}
	var http := HTTPRequest.new()
	http.timeout = 20.0
	http.max_redirects = 0
	add_child(http)
	var headers := PackedStringArray(["Authorization: Bearer "+_token, "Content-Type: application/json"])
	var err := http.request(_base+method,headers,HTTPClient.METHOD_POST,JSON.stringify(body))
	if err != OK:
		http.queue_free()
		return {"error":OFFLINE}
	var reply: Array = await http.request_completed
	http.queue_free()
	if reply[0] != HTTPRequest.RESULT_SUCCESS or reply[1] in [401,403]:
		return {"error":OFFLINE}
	var result: Variant = JSON.parse_string(reply[3].get_string_from_utf8())
	if result is Dictionary and (reply[1]==200 or result.has("error")):return result
	return {"error":LOST}

func _identify() -> void:
	var result := await _post("me")
	if result.get("player") is Dictionary:player = result.player

func busy() -> bool:
	return _opening or _closing

func open_room(action: String, invite := "") -> String:
	if not connected():return OFFLINE
	if busy() or not role.is_empty():return "Finishing the last connection. Try again in a moment."
	_opening = true
	_cancelled = false
	var result: Dictionary
	var expected := "host" if action=="create" else "guest"
	# Rooms & friends / Quick Play already acquired the bridge before launching.
	if action=="launch":
		expected = launch_role
		launch_role = ""
		result = await _post("presence",{"status":"Preparing an expedition"})
		result.role = expected
		result.port = _launch_port
	elif action=="create":
		result = await _post("create",{"private":true,"capacity":GameData.MAX_PLAYERS})
	else:
		result = await _post("join",{"code":invite})
	_opening = false
	var room: Variant = result.get("room")
	var local_port := int(result.get("port",0))
	var valid:bool = expected in ["host","guest"] and result.get("role")==expected and local_port>=1024 and local_port<=65535
	if valid and room is Dictionary and room.get("id") is String and not room.id.is_empty():
		valid = (int(room.get("slot",-1))==0 and not str(room.get("code","")).is_empty()) if expected=="host" else int(room.get("slot",-1))>0
	else:valid = false
	if _cancelled or not valid or result.has("error"):
		# Even a timed-out create may have acquired a room. Serialize leave
		# before allowing another attempt to use this play session.
		_release()
		if result.get("error")==OFFLINE:return OFFLINE
		if str(result.get("error","")).contains("Room is full"):return "That room is full. Ask the host for a spot or start a new room."
		if action=="join":return "No matching room. Check the code and make sure both players have the same Fort update."
		return "Could not open the Buildcade room. Check the launcher connection and try again."
	role = expected
	port = local_port
	code = room.get("code","")
	_room_id = room.id
	_update_members(room)
	_check_at = Time.get_ticks_msec()+12000
	_misses = 0
	return ""

func _update_members(room: Dictionary) -> void:
	if role!="host" or room.get("id")!=_room_id:return
	var ids := {}
	for member in room.get("players",[]):
		ids[int(member.id)] = true
	var capacity := int(room.get("capacity",GameData.MAX_PLAYERS))
	if members!=ids or room_capacity!=capacity:
		members = ids
		room_capacity = capacity
		room_members_changed.emit()

func friends() -> Dictionary:
	if role!="host":return {"error":LOST}
	var id := _room_id
	var result := await _post("friends")
	if id!=_room_id:return {"error":LOST}
	if result.has("error") or not result.get("friends") is Array:
		return {"error":"Can’t load friends. Check Buildcade, then refresh or share the code."}
	# Names in the Fort roster are editable. Use Buildcade account IDs to
	# distinguish a friend who has joined from one with a pending invitation.
	var current := await _post("rooms")
	var room:Variant = current.get("room")
	if id!=_room_id or not room is Dictionary or room.get("id")!=id:
		return {"error":"Can’t check this room. Keep Buildcade open and refresh."}
	_update_members(room)
	return result

func invite_friend(player_id: int) -> String:
	if role!="host" or player_id<=0:return LOST
	if members.has(player_id):return "This friend is already in the room."
	if members.size()>=room_capacity:return "This room is full."
	var id := _room_id
	var result := await _post("invite",{"player":player_id,"roomId":id})
	if id!=_room_id:return LOST
	var room:Variant = result.get("room")
	if result.has("error") or not room is Dictionary or room.get("id")!=id:
		var reason := str(result.get("error","")).to_lower()
		if "already in" in reason:return "This friend is already in the room."
		if "full" in reason:return "This room is full."
		if "limit" in reason:return "Invite limit reached. Share the room code instead."
		if "follow" in reason or "friend" in reason:return "Add each other as friends in Buildcade first."
		return "Invite not confirmed. Refresh the list or share the room code."
	_update_members(room)
	return ""

func leave() -> void:
	if _opening:
		_cancelled = true
	elif not role.is_empty():
		role = ""
		port = 0
		code = ""
		_room_id = ""
		members.clear()
		room_capacity = 0
		_release()

func _release() -> void:
	_closing = true
	await _post("leave")
	_closing = false

func _process(_delta: float) -> void:
	if _room_id.is_empty() or _checking or Time.get_ticks_msec()<_check_at:return
	_check_at = Time.get_ticks_msec()+12000
	_checking = true
	var id := _room_id
	var status := await _post("rooms")
	_checking = false
	if id!=_room_id:return
	if status.has("error"):
		_misses+=1
		if _misses<2:return
	_misses = 0
	var room: Variant = status.get("room")
	if not room is Dictionary or room.get("id")!=id:room_lost.emit()
	else:_update_members(room)

func unlock(achievement: String) -> Dictionary:
	return await _post("unlock",{"name":achievement})

## `counted` leaves out the nights a crew only won on another try, against a smaller raid.
func phase(night: bool, wave: int, counted := -1) -> void:
	if not connected():return
	_post("presence",{"status":("Night " if night else "Dawn ")+str(wave)})
	if not night and wave>0:
		unlock("First dawn")
		var score:=wave if counted<0 else counted
		if score>0:_post("score",{"name":"Nights survived","score":score})
