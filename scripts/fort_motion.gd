class_name FortMotion
extends RefCounted
## Sender time drives playback. A burst of packets never becomes several
## movement steps in a single rendered frame. Times are in milliseconds.
const INTERVAL:=1000.0/30.
const BASE_DELAY:=66.
const MAX_DELAY:=140.
const COAST:=60.
const RECORD:=44
var frames:Array[Dictionary]=[]
var position:=Vector3.ZERO
var yaw:=0.
var velocity:=Vector3.ZERO
var latest:=-1
var arrived:=-1
var cursor:=0.
var delay:=BASE_DELAY
var jitter:=0.
var last_draw:=-1
var correction:=Vector3.ZERO
var coasted:=false

func reset()->void:
	frames.clear()
	latest=-1;arrived=-1;last_draw=-1
	delay=BASE_DELAY;jitter=0.
	correction=Vector3.ZERO;coasted=false

func push(stamp:int,at:Vector3,angle:float,motion:Vector3,now:int)->bool:
	if stamp<=latest or stamp<0:return false
	var gap:=stamp-latest
	var first:=frames.is_empty() or gap>420 or now-arrived>500 or at.distance_squared_to(frames.back().pos)>25.
	if first:
		reset()
		position=at;yaw=angle;velocity=motion
		cursor=stamp-BASE_DELAY
		last_draw=now
	else:
		# Differences cancel the clocks' unknown offset. Absorb jitter quickly
		# and give the extra delay back slowly after the connection settles.
		var variation:=minf(120.,absf(float(now-arrived-gap)))
		jitter=lerpf(jitter,variation,.16 if variation>jitter else .042)
		delay=clampf(BASE_DELAY+1.45*jitter,BASE_DELAY,MAX_DELAY)
	latest=stamp;arrived=now
	frames.append({"t":stamp,"pos":at,"yaw":angle,"v":motion})
	if frames.size()>18:frames.pop_front()
	return true

func sample(now:int)->void:
	if frames.is_empty():return
	var dt:=clampf(float(now-last_draw),0.,200.)
	last_draw=now
	# Only adjust the playback rate, never jump the clock to a packet arrival.
	var lead:=float(latest)+clampf(float(now-arrived),0.,INTERVAL*2.)-cursor
	var error:=lead-delay
	cursor+=dt*clampf(1.+(error-dt)*.0025,.90,1.10)
	cursor=clampf(cursor,latest-200.,latest+COAST)
	while frames.size()>1 and frames[1].t<=cursor:frames.pop_front()
	var a:=frames[0]
	var point:Vector3=a.pos
	velocity=a.v;yaw=a.yaw
	var predicting:=cursor>latest
	if frames.size()>1:
		var b:=frames[1]
		var f:=clampf((cursor-a.t)/float(b.t-a.t),0.,1.)
		point=point.lerp(b.pos,f)
		velocity=velocity.lerp(b.v,f)
		yaw=lerp_angle(yaw,b.yaw,f)
	elif predicting:
		# Brief losses coast for at most 60 ms, then stand still. In
		# particular, never send a disconnected rider across the map.
		point+=velocity.limit_length(35.)*((cursor-latest)*.001)
		if now-arrived>delay+COAST:velocity=Vector3.ZERO
	if coasted and not predicting:
		correction=(position+velocity*dt*.001-point).limit_length(.55)
	coasted=predicting
	correction*=exp(-dt*.035)
	position=point+correction

## One unreliable packet for the whole party. The game clock and save system
## never depend on the individual sender timestamps.
static func pack(players:Dictionary,now:int)->PackedByteArray:
	var bytes:=PackedByteArray()
	bytes.resize(players.size()*RECORD)
	var i:=0
	for id in players:
		var p:FortPlayer=players[id]
		bytes.encode_u32(i,id)
		bytes.encode_u32(i+4,p.warp)
		bytes.encode_s64(i+8,now if id==1 else maxi(0,p.motion.latest))
		bytes.encode_float(i+16,p.position.x);bytes.encode_float(i+20,p.position.y);bytes.encode_float(i+24,p.position.z)
		bytes.encode_float(i+28,p.visual_root.rotation.y)
		bytes.encode_float(i+32,p.velocity.x);bytes.encode_float(i+36,p.velocity.y);bytes.encode_float(i+40,p.velocity.z)
		i+=RECORD
	return bytes

static func receive(players:Dictionary,bytes:PackedByteArray,now:int)->void:
	if bytes.size()%RECORD!=0 or bytes.size()>GameData.MAX_PLAYERS*RECORD:return
	for i in range(0,bytes.size(),RECORD):
		var p:FortPlayer=players.get(bytes.decode_u32(i))
		if not p or p.is_local_player() or bytes.decode_u32(i+4)!=p.warp:continue
		var pos:=Vector3(bytes.decode_float(i+16),bytes.decode_float(i+20),bytes.decode_float(i+24))
		var v:=Vector3(bytes.decode_float(i+32),bytes.decode_float(i+36),bytes.decode_float(i+40))
		p.remote_pose(bytes.decode_s64(i+8),pos,bytes.decode_float(i+28),v,now)
