extends SceneTree
var failures:=0
func check(ok:bool,what:String)->void:
	if not ok:failures+=1
	print("PASS " if ok else "FAILED ",what)
func _initialize()->void:
	var stream:=FortSnapshots.new()
	var a:=PackedByteArray([1,2])
	var b:=PackedByteArray([3,4])
	check(stream.collect(1,1,2,b).is_empty() and stream.collect(1,1,2,b).is_empty(),"duplicate fragments are harmless")
	check(stream.collect(1,0,2,a)==PackedByteArray([1,2,3,4]),"reordered fragments applied atomically")
	for i in range(2,64):stream.collect(i,0,2,a)
	check(stream.pending.size()<=3 and stream.collect(64,0,1,b)==b,"newer state skips loss and bounds pending memory")
	check(stream.collect(63,1,2,b).is_empty() and stream.pending.is_empty(),"old fragments cannot rewind world state")
	for rate in [30,60,144]:
		run(rate,0)
		run(rate,1)
		run(rate,2)
	var m:=FortMotion.new()
	m.push(500,Vector3.ZERO,3.1,Vector3.RIGHT,3000)
	m.push(550,Vector3(.05,0,0),-3.1,Vector3.RIGHT,3050)
	check(not m.push(510,Vector3.LEFT,0,Vector3.LEFT,3052),"out-of-order pose rejected")
	for t in range(3000,3100,10):m.sample(t)
	check(absf(m.yaw)>3.,"yaw crosses the short arc")
	m.sample(3500)
	check(m.position.x<=.111 and m.velocity==Vector3.ZERO,"prediction bounded after disconnect")
	m.push(1060,Vector3.RIGHT*9.,.6,Vector3.ZERO,3560)
	check(m.frames.size()==1 and m.position.x==9.,"large discontinuity snaps")
	print("MOTION52_RESULT ","PASS" if failures==0 else "FAIL")
	quit(failures)
func run(rate:int,scenario:int)->void:
	var rng:=RandomNumberGenerator.new()
	rng.seed=782
	var lag:int=[12,55,105][scenario]
	var jitter:int=[0,15,32][scenario]
	var m:=FortMotion.new()
	var queue:Array=[]
	var speed:=7.
	for i in 300:
		var stamp:=roundi(1000.*i/30.)
		if scenario>0 and (i%23==12 or (scenario==2 and i%41==10)):continue
		queue.append([stamp+lag+rng.randi_range(-jitter,jitter),stamp])
	queue.sort_custom(func(a,b):return a[0]<b[0])
	var prev:=0.
	var rms:=0.
	var dur:=0.
	var frames:=0
	var packets:=0
	var last:=0
	for frame in 10*rate:
		var t:=roundi(frame*1000./rate)
		while not queue.is_empty() and queue[0][0]<=t:
			var stamp:int=queue.pop_front()[1]
			if m.push(stamp,Vector3.RIGHT*stamp*speed*.001,0.,Vector3.RIGHT*speed,t):packets+=1
		m.sample(t)
		if t>1000:
			rms+=pow((m.position.x-prev)*1000./(t-last)-speed,2)
			dur+=t-m.position.x*1000./speed-lag
			frames+=1
		last=t;prev=m.position.x
	rms=sqrt(rms/frames);dur/=frames
	print("METRIC render=",rate," lag=",lag," jitter=",jitter," packets=",packets," speed_rms=%.3f playback_ms=%.1f"%[rms,dur])
	check(rms<[.32,.95,1.8][scenario] and dur<175. and m.frames.size()<=18,"bounded playback jitter and delay")
