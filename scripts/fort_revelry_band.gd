extends RefCounted
## Three voices in D major. A shared beat index lets a second or third dwarf
## enter on the next eighth note without restarting the tune for anyone.
const NAMES:=["Rowan lute","Hide drum","Sun bell"]
const SCALE:=[0,2,4,5,7,9,11,12]
const STEP:=.25
const SILENT:=-1
const REEL:=[
	[0,2,4,5,4,-1,2,1,  2,-1,1,0,1,2,1,-1,
	 0,2,4,5,7,-1,6,5,  4,2,1,2,0,-1,0,-1,
	 5,-1,4,5,7,-1,5,4, 3,-1,2,3,4,5,4,-1,
	 2,4,5,4,2,-1,1,2,  3,2,1,-1,0,-1,-1,-1],
	[0,-1,5,-1,2,6,5,-1, 0,-1,5,6,2,-1,6,-1],
	[7,-1,-1,-1,4,-1,-1,-1,  5,-1,-1,-1,4,-1,-1,-1,
	 7,-1,-1,-1,5,-1,-1,-1,  4,-1,-1,-1,7,-1,-1,-1,
	 3,-1,-1,-1,5,-1,-1,-1,  7,-1,-1,-1,6,-1,-1,-1,
	 7,-1,-1,-1,5,-1,-1,-1,  4,-1,-1,-1,7,-1,-1,-1]
]
static var tones:Dictionary={}
static var task:=-1

# Generate the three short PCM buffers once while the rest of the world loads.
# The first keystroke must not pay the cost of synthesizing a full sample.
static func warm(w:FortWorld)->void:
	if DisplayServer.get_name()=="headless" or not w.is_inside_tree():return
	if task>=0 or tones.size()==NAMES.size():return
	task=WorkerThreadPool.add_task(_make_bank,false,"Tavern instruments")
	w.tree_exiting.connect(_finish,CONNECT_ONE_SHOT)

static func _make_bank()->void:
	for voice in NAMES.size():_make_tone(voice)

static func _finish()->void:
	if task<0:return
	WorkerThreadPool.wait_for_task_completion(task)
	task=-1

static func synth(voice:int)->AudioStreamWAV:
	_finish()
	return _make_tone(voice)

static func _make_tone(voice:int)->AudioStreamWAV:
	if tones.has(voice):return tones[voice]
	var rate:=22050
	var duration:float=[1.3,.54,1.65][voice]
	var count:=roundi(rate*duration)
	var data:=PackedByteArray()
	data.resize(count*2)
	var noise:=RandomNumberGenerator.new()
	noise.seed=9040
	for i in count:
		var t:=float(i)/rate
		var x:=t*TAU*293.6648
		var s:=0.
		match voice:
			0:
				var body:=sin(x)*.4+sin(x*1.003)*.23
				var overtones:=sin(x*2.)*.22+sin(x*3.01)*.12+sin(x*4.02)*.07
				s=body*exp(-3.7*t)+overtones*exp(-7.8*t)+noise.randf_range(-.13,.13)*exp(-113.*t)
			1:
				var pitch:=TAU*(98.*t+1.42*(1.-exp(-40.*t)))
				s=(sin(pitch)*.77+sin(pitch*1.58)*.22)*exp(-12.*t)+noise.randf_range(-.24,.24)*exp(-43.*t)
			2:
				s=(sin(x*2.)*.45+sin(x*2.012)*.19)*exp(-2.9*t)
				s+=(sin(x*4.02)*.17+sin(x*5.4)*.1+sin(x*8.34)*.08)*exp(-6.*t)
		var envelope:=smoothstep(0.,.003,t)*smoothstep(0.,.07,duration-t)
		data.encode_s16(i*2,roundi(clampf(s,-1.,1.)*envelope*30000.))
	var stream:=AudioStreamWAV.new()
	stream.format=AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate=rate
	stream.data=data
	tones[voice]=stream
	return stream

static func play(w:FortWorld,p:FortPlayer,voice:int,note:int)->void:
	if not w.sound or not w.sound.enabled or w.sound.silent:return
	var listener:=w.local_player()
	if not listener or p.position.distance_squared_to(listener.position)>38.*38.:return
	var part:=p.get_node_or_null("TavernVoice") as Node3D
	if not part:
		part=Node3D.new()
		part.name="TavernVoice"
		p.add_child(part)
		part.position.y=.9
	var next:=int(part.get_meta("next",0))
	var sound:AudioStreamPlayer3D
	if next>=part.get_child_count():
		sound=AudioStreamPlayer3D.new()
		sound.bus="SFX"
		sound.unit_size=8.
		sound.max_distance=38.
		part.add_child(sound)
	else:sound=part.get_child(next)
	part.set_meta("next",(next+1)%6)
	sound.stream=synth(voice)
	sound.volume_db=[-9.,-8.,-14.][voice]
	sound.pitch_scale=pow(2.,float(SCALE[note])/12.)
	sound.play()
