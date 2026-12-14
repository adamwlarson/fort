class_name FortField
extends RefCounted

# Fort 34: one shared map of the ground around the fort, for the whole raid.
#
# The land inside the raid's spawn ring is a grid of one-metre cells. Each cell is open
# ground, something solid (a tree, a rock, the keep) or something raiders can break (a wall,
# a tower, a building piece). The grid is read from the real colliders a little every frame,
# so anything the crew builds or loses shows up without being told.
#
# Two cost fields are flooded over it on a worker thread: the walk to the hearth, and the walk
# to the nearest living dwarf. Breaking through a wall is allowed but expensive, so the raid
# pours through an open gate when there is one and batters the weakest way in when there is
# not. A raider reads one array entry to know where to step; nobody casts rays to find a path.
const FREE:=0
const SOLID:=1
const BREAK:=2
const FAR:=1<<29
const NONE:=255
const BLOCK:=8
const MAX_HALF:=160
## Path cost (ten per metre) past which a dwarf is too far away to be worth hunting.
const LEASH:=900
const OFFSET_X:=[1,-1,0,0,1,1,-1,-1]
const OFFSET_Z:=[0,0,1,-1,1,-1,1,-1]

var world:FortWorld
var half:=0
var size:=0
var kind:=PackedByteArray()
var built:=PackedByteArray()
var floor_y:=PackedFloat32Array()
var open:=PackedByteArray()
## Cell -> the defense id standing there, or -(piece key)-1 for a building piece.
var owner:Dictionary={}
var hearth:=PackedInt32Array()
var hearth_next:=PackedByteArray()
var hunt:=PackedInt32Array()
var hunt_next:=PackedByteArray()
var offsets:=PackedInt32Array()
## True once the whole grid has been read once and the hearth field has been flooded.
var ready:=false
var surveyed:=false
var version:=0
var planned:=-1
var seen_revision:=-1
var hints:=0
var block_order:=PackedInt32Array()
var block_at:=0
var cells:=PackedInt32Array()
var cell_at:=0
var blocked_since:=PackedInt32Array()
## Changes wait a moment before they are read: a freed wall keeps its collider until the frame ends.
var marks:Array=[]
var rescan_at:=-1.0
var task:=-1
var outcome:Dictionary={}
var lock:=Mutex.new()
var hunt_at:=0.0
var last_seeds:=PackedInt32Array()
var hunt_version:=-1
var hunt_tolls:Dictionary={}
var plan_at:=0.0
var plan_ms:=0.0
## The map keeps its own time, fed by the raid loop, so it works when a test holds the world clock still.
var now:=0.0
var scanned:=0
var _ray:PhysicsRayQueryParameters3D
var _probe:PhysicsShapeQueryParameters3D
var _sweep:PhysicsShapeQueryParameters3D
var _sweep_box:BoxShape3D

func _init(owner_world:FortWorld)->void:
	world=owner_world
	_ray=PhysicsRayQueryParameters3D.new();_ray.collision_mask=1
	var box:=BoxShape3D.new();box.size=Vector3(.9,1.1,.9)
	_probe=PhysicsShapeQueryParameters3D.new();_probe.shape=box;_probe.collision_mask=1;_probe.margin=0
	_sweep_box=BoxShape3D.new()
	_sweep=PhysicsShapeQueryParameters3D.new();_sweep.shape=_sweep_box;_sweep.collision_mask=1;_sweep.margin=0

## Half-width in cells: out to where raids appear, so the whole approach is on the map.
func wanted_half()->int:
	var reach:=maxf(52.0,world.build_radius()+15.0)+8.0
	return mini(MAX_HALF,int(ceil(reach/BLOCK))*BLOCK)

func _resize(new_half:int)->void:
	finish()
	half=new_half;size=half*2
	hunt_version=-1
	var total:=size*size
	kind=PackedByteArray();kind.resize(total)
	built=PackedByteArray();built.resize(total)
	open=PackedByteArray();open.resize(total)
	floor_y=PackedFloat32Array();floor_y.resize(total)
	hearth=PackedInt32Array();hearth_next=PackedByteArray();hunt=PackedInt32Array();hunt_next=PackedByteArray()
	owner={};ready=false;surveyed=false;version=0;planned=-1
	offsets=PackedInt32Array([1,-1,size,-size,size+1,-size+1,size-1,-size-1])
	# Blocks nearest the hearth are read first: that is where the building is.
	var count:=size/BLOCK;var order:Array=[]
	for bz in count:
		for bx in count:order.append(Vector3i(absi(bx*2-count+1)+absi(bz*2-count+1),bx,bz))
	order.sort()
	block_order=PackedInt32Array()
	for item in order:block_order.append(item.y+item.z*count)
	block_at=0;cells=PackedInt32Array();cell_at=0

## Read the whole grid again, a little each frame.
func rescan()->void:
	rescan_at=now+.12

## Something changed near here: read these cells before anything else.
func mark(pos:Vector3,radius:float)->void:
	if not world.multiplayer.is_server():return
	hints+=1
	marks.append([now+.1,Engine.get_process_frames()+1,pos,radius])

func _enqueue(pos:Vector3,radius:float)->void:
	if size==0:return
	var x0:=maxi(1,floori(pos.x-radius)+half);var x1:=mini(size-2,floori(pos.x+radius)+half)
	var z0:=maxi(1,floori(pos.z-radius)+half);var z1:=mini(size-2,floori(pos.z+radius)+half)
	if cell_at>=cells.size():cells=PackedInt32Array();cell_at=0
	for iz in range(z0,z1+1):
		for ix in range(x0,x1+1):cells.append(ix+iz*size)

func index(pos:Vector3)->int:
	var ix:=floori(pos.x)+half;var iz:=floori(pos.z)+half
	if ix<1 or iz<1 or ix>=size-1 or iz>=size-1:return -1
	return ix+iz*size

func centre(i:int)->Vector3:
	return Vector3(i%size-half+.5,floor_y[i],i/size-half+.5)

## True when a raider can walk the straight line from a to b across open ground.
func line(a:Vector3,b:Vector3)->bool:
	var dx:=b.x-a.x;var dz:=b.z-a.z
	var length:=sqrt(dx*dx+dz*dz)
	if length>40.0:return false
	var steps:=int(length/.7)+1
	dx/=steps;dz/=steps
	var x:=a.x;var z:=a.z
	for step in steps:
		x+=dx;z+=dz
		var ix:=floori(x)+half;var iz:=floori(z)+half
		if ix<1 or iz<1 or ix>=size-1 or iz>=size-1:return false
		if open[ix+iz*size]==0:return false
	return true

## The first thing standing on the straight line from a towards b, within reach metres.
## Returns the cell, or -1 when the way is clear.
func first_block(a:Vector3,b:Vector3,reach:float)->int:
	var dx:=b.x-a.x;var dz:=b.z-a.z
	var length:=sqrt(dx*dx+dz*dz)
	if length<.01:return -1
	var steps:=int(minf(length,reach)/.5)+1
	dx=dx/length*.5;dz=dz/length*.5
	var x:=a.x;var z:=a.z
	for step in steps:
		x+=dx;z+=dz
		var ix:=floori(x)+half;var iz:=floori(z)+half
		if ix<1 or iz<1 or ix>=size-1 or iz>=size-1:return -1
		if kind[ix+iz*size]!=FREE:return ix+iz*size
	return -1

## The next cell on the way to the hearth (or to the nearest dwarf), or -1.
func step(i:int,hunting:bool)->int:
	var next:=hunt_next if hunting else hearth_next
	if next.size()!=kind.size():return -1
	var direction:=next[i]
	if direction==NONE:return -1
	return i+offsets[direction]

func cost(i:int,hunting:bool)->int:
	var field:=hunt if hunting else hearth
	return field[i] if field.size()==kind.size() else FAR

# ------------------------------------------------------------------ reading the world
## Host, every frame: read some of the world, and keep the two fields fresh.
func tick(budget_usec:int,raid:bool,delta:=0.0)->void:
	now+=delta
	if wanted_half()!=half:_resize(wanted_half())
	if world.navigation_revision!=seen_revision:
		# A change nobody pointed at (the castle, the terrain): look at everything again.
		if world.navigation_revision-seen_revision>hints:rescan()
		seen_revision=world.navigation_revision;hints=0
	_collect()
	_skip_terrain()
	if rescan_at>=0.0 and now>=rescan_at:rescan_at=-1.0;block_at=0
	while not marks.is_empty() and now>=float(marks[0][0]) and Engine.get_process_frames()>int(marks[0][1]):
		var item:Array=marks.pop_front();_enqueue(item[2],item[3])
	var deadline:=Time.get_ticks_usec()+(budget_usec if surveyed else maxi(budget_usec,4000))
	var changed:=false;var count:=0
	var space:=world.get_world_3d().direct_space_state
	while true:
		if cell_at<cells.size():
			if _scan_cell(space,cells[cell_at]):changed=true
			cell_at+=1
		elif block_at<block_order.size():
			if _scan_block(space,block_order[block_at]):changed=true
			block_at+=1
			if block_at>=block_order.size():surveyed=true
		else:break
		count+=1
		if count%6==0 and Time.get_ticks_usec()>=deadline:break
	scanned+=count
	if changed:version+=1
	if task>=0 or not surveyed:return
	# Urgent cells are done; a slow background survey need not hold the plan back.
	if version!=planned and cell_at>=cells.size() and now>=plan_at:_launch(false)
	elif raid and ready and now>=hunt_at:_launch(true)

## The land itself is never an obstacle here (heights come from FortGround), and one terrain
## chunk can fill a whole result list, so the queries leave the chunks under the map out.
func _skip_terrain()->void:
	var skip:Array[RID]=[]
	var first:=int((FortGround.HALF-half)/FortGround.CHUNK);var last:=int((FortGround.HALF+half)/FortGround.CHUNK)
	for cz in range(first,last+1):
		for cx in range(first,last+1):
			var at:=cx+cz*FortGround.GRID
			if at<0 or at>=FortGround.nodes.size():continue
			var body:Variant=FortGround.nodes[at].get("body")
			if body!=null and is_instance_valid(body):skip.append((body as StaticBody3D).get_rid())
	if skip.size()==_probe.exclude.size():return
	_probe.exclude=skip;_sweep.exclude=skip;_ray.exclude=skip

func _scan_block(space:PhysicsDirectSpaceState3D,block:int)->bool:
	var count:=size/BLOCK
	var bx:=block%count;var bz:=block/count
	var x0:=bx*BLOCK-half;var z0:=bz*BLOCK-half
	var low:=INF;var high:=-INF
	for sz in 3:
		for sx in 3:
			var h:=FortGround.height(x0+sx*BLOCK*.5,z0+sz*BLOCK*.5)
			low=minf(low,h);high=maxf(high,h)
	_sweep_box.size=Vector3(BLOCK,high-low+1.5,BLOCK)
	_sweep.transform=Transform3D(Basis.IDENTITY,Vector3(x0+BLOCK*.5,(low+high)*.5+.8,z0+BLOCK*.5))
	var busy:=false
	for item in space.intersect_shape(_sweep,8):
		if not (item.collider as Node).has_meta("terrain"):busy=true;break
	var changed:=false
	for cz in BLOCK:
		for cx in BLOCK:
			var ix:=bx*BLOCK+cx;var iz:=bz*BLOCK+cz
			if ix<1 or iz<1 or ix>=size-1 or iz>=size-1:continue
			var i:=ix+iz*size
			if busy:
				if _scan_cell(space,i):changed=true
				continue
			floor_y[i]=FortGround.height(ix-half+.5,iz-half+.5)
			if kind[i]!=FREE or built[i]!=0:changed=true;kind[i]=FREE;built[i]=0;owner.erase(i)
	return changed

func _scan_cell(space:PhysicsDirectSpaceState3D,i:int)->bool:
	var x:=i%size-half+.5;var z:=i/size-half+.5
	var ground:=FortGround.height(x,z)
	var surface:=ground;var is_built:=0
	_ray.from=Vector3(x,ground+.8,z);_ray.to=Vector3(x,ground+.06,z)
	var hit:=space.intersect_ray(_ray)
	if not hit.is_empty() and not (hit.collider as Node).has_meta("terrain"):surface=hit.position.y;is_built=1
	_probe.transform=Transform3D(Basis.IDENTITY,Vector3(x,surface+.95,z))
	var found:=FREE;var who:=0
	for item in space.intersect_shape(_probe,6):
		var collider:Node=item.collider
		if collider.has_meta("terrain"):continue
		var id:=FortSiege.obstacle_id(collider)
		if id>=0 and world.defenses.has(id):
			var d:Dictionary=world.defenses[id]
			if FortGates.passable(d):
				# Only the passage of an open gate is a way through; its towers are not.
				var local:Vector3=(d.node as Node3D).global_transform.affine_inverse()*Vector3(x,surface,z)
				if absf(local.x)<1.2:continue
				found=SOLID;break
			if found==FREE:found=BREAK;who=id
			continue
		var piece:=FortPieces.piece_of(collider)
		if piece>=0 and world.pieces.pieces.has(piece):
			if found==FREE:found=BREAK;who=-piece-1
			continue
		found=SOLID;break
	var changed:bool=kind[i]!=found or built[i]!=is_built or absf(floor_y[i]-surface)>.08
	if found==BREAK:
		if int(owner.get(i,0))!=who:changed=true
		owner[i]=who
	elif owner.has(i):owner.erase(i)
	kind[i]=found;built[i]=is_built;floor_y[i]=surface
	if found!=FREE or is_built==1:
		# Ground beside something built is walked with real collisions until the next plan.
		if changed:blocked_since.append(i)
		_close(i)
	return changed

func _close(i:int)->void:
	open[i]=0
	for k in 8:open[i+offsets[k]]=0

# ------------------------------------------------------------------ planning
## How costly it is to break through a cell, in tenths of a metre of detour.
func toll(who:int)->int:
	var hp:=300.0
	if who>=0:
		if not world.defenses.has(who):return 0
		hp=float(world.defenses[who].hp)
	elif world.pieces.pieces.has(-who-1):hp=float(world.pieces.pieces[-who-1].hp)
	return clampi(int(220.0+hp*.35),220,1500)

func _seeds_near(point:Vector3,reach:int)->PackedInt32Array:
	var seeds:=PackedInt32Array()
	var cx:=floori(point.x)+half;var cz:=floori(point.z)+half
	for ring in range(0,reach+1):
		for iz in range(cz-ring,cz+ring+1):
			for ix in range(cx-ring,cx+ring+1):
				if maxi(absi(ix-cx),absi(iz-cz))!=ring:continue
				if ix<1 or iz<1 or ix>=size-1 or iz>=size-1:continue
				if kind[ix+iz*size]!=SOLID:seeds.append(ix+iz*size)
		if not seeds.is_empty():return seeds
	return seeds

func _launch(hunting:bool)->void:
	var seeds:=PackedInt32Array()
	if hunting:
		hunt_at=now+.35
		for p in world.players.values():
			if p.health<=0:continue
			var at:Vector3=p.position
			# A dwarf upstairs is reached by the staircase; the hunt leads to the foot of it.
			if FortHorde.storey(at.y)>0:
				var stair:Array=world.horde._staircase(Vector3(at.x,FortCastle.BASE,at.z),at)
				if not stair.is_empty():at=stair[0]-Vector3(0,0,signf(stair[1].z-stair[0].z)*1.4)
			seeds.append_array(_seeds_near(at,3))
		if seeds.is_empty():
			hunt=PackedInt32Array();hunt_next=PackedByteArray();hunt_version=-1;return
	else:
		# Every open cell within reach of the hearth is a place to strike it from.
		for iz in range(half-4,half+4):
			for ix in range(half-4,half+4):
				var i:=ix+iz*size
				if kind[i]==FREE and Vector2(ix-half+.5,iz-half+.5).length()<2.3:seeds.append(i)
		if seeds.is_empty():seeds=_seeds_near(Vector3.ZERO,6)
		planned=version;plan_at=now+.25;blocked_since=PackedInt32Array()
	var tolls:Dictionary={}
	for i in owner:tolls[i]=toll(int(owner[i]))
	if hunting:
		# A stationary crew needs the same flow field until a target, path
		# or wall cost changes. Never reuse a result from another grid.
		if hunt_version==version and seeds==last_seeds and hunt_tolls==tolls and not hunt.is_empty():return
		last_seeds=seeds;hunt_version=version;hunt_tolls=tolls
	var job:={"hunting":hunting,"size":size,"kind":kind.duplicate(),"built":built.duplicate(),"floor":floor_y.duplicate(),"tolls":tolls,"seeds":seeds,"limit":LEASH+100 if hunting else FAR,"version":version}
	task=WorkerThreadPool.add_task(_work.bind(job),false,"Fort raid paths")

func _work(job:Dictionary)->void:
	var started:=Time.get_ticks_usec()
	var result:=flood(job)
	result["ms"]=(Time.get_ticks_usec()-started)/1000.0
	lock.lock();outcome=result;lock.unlock()

func _collect()->void:
	if task<0 or not WorkerThreadPool.is_task_completed(task):return
	_wait()

## Wait for any plan in flight and drop it. Called before the world goes away.
func finish()->void:
	hunt_version=-1
	if task>=0:WorkerThreadPool.wait_for_task_completion(task);task=-1
	lock.lock();outcome={};lock.unlock()

func _apply(result:Dictionary)->void:
	if result.is_empty() or int(result.size)!=size:return
	plan_ms=float(result.ms)
	if result.hunting:hunt=result.cost;hunt_next=result.next
	else:
		hearth=result.cost;hearth_next=result.next;open=result.open;ready=true
		for i in blocked_since:_close(i)

func _wait()->void:
	if task<0:return
	WorkerThreadPool.wait_for_task_completion(task);task=-1
	lock.lock();var result:=outcome;outcome={};lock.unlock()
	_apply(result)

## Tests and loading: read everything and plan both fields now, without waiting on frames.
func settle()->void:
	if wanted_half()!=half:_resize(wanted_half())
	_wait()
	seen_revision=world.navigation_revision;hints=0
	for item in marks:_enqueue(item[2],item[3])
	marks=[];rescan_at=-1.0
	if not surveyed:block_at=0
	tick(1<<40,false)
	_wait()
	_launch(false);_wait()
	_launch(true);_wait()

## Worker thread: flood walking costs outward from the seeds. Touches nothing but its job.
static func flood(job:Dictionary)->Dictionary:
	var n:int=job.size;var total:=n*n
	var cells_kind:PackedByteArray=job.kind;var cells_built:PackedByteArray=job.built;var heights:PackedFloat32Array=job.floor
	var tolls:Dictionary=job.tolls;var limit:int=job.limit
	# A solid rim means no neighbour is ever off the grid.
	for i in n:
		cells_kind[i]=SOLID;cells_kind[total-1-i]=SOLID;cells_kind[i*n]=SOLID;cells_kind[i*n+n-1]=SOLID
	var cost_map:=PackedInt32Array();cost_map.resize(total);cost_map.fill(FAR)
	var next:=PackedByteArray();next.resize(total);next.fill(NONE)
	var around:=PackedInt32Array([1,-1,n,-n,n+1,-n+1,n-1,-n-1])
	var side_a:=PackedInt32Array([0,0,0,0,1,1,-1,-1])
	var side_b:=PackedInt32Array([0,0,0,0,n,-n,n,-n])
	var back:=PackedByteArray([1,0,3,2,7,6,5,4])
	const RING:=2048
	var ring:Array=[];ring.resize(RING)
	for i in RING:ring[i]=PackedInt32Array()
	var first:PackedInt32Array=ring[0]
	for s in job.seeds:
		if cost_map[s]!=0:cost_map[s]=0;first.append(s)
	ring[0]=first
	var pending:=first.size();var at:=0
	while pending>0 and at<=limit:
		var slot:=at%RING
		var bucket:PackedInt32Array=ring[slot]
		if bucket.is_empty():at+=1;continue
		ring[slot]=PackedInt32Array()
		pending-=bucket.size()
		for c in bucket:
			if cost_map[c]!=at:continue
			var kc:=cells_kind[c]
			# Leaving a wall cell towards the goal means the wall was broken first.
			var base:=at+int(tolls.get(c,220)) if kc==BREAK else at
			var fc:=heights[c];var bc:=cells_built[c]
			for k in 8:
				var cell:=c+around[k]
				var kn:=cells_kind[cell]
				if kn==SOLID:continue
				if k>=4 and (kn!=FREE or kc!=FREE or cells_kind[c+side_a[k]]!=FREE or cells_kind[c+side_b[k]]!=FREE):continue
				var rise:=heights[cell]-fc
				# A built ledge needs a step; bare hillside can be far steeper.
				if bc==1 or cells_built[cell]==1:
					if rise>.45 or rise<-.45:continue
				elif rise>1.15 or rise<-1.15:continue
				var value:=base+(10 if k<4 else 14)
				if value<cost_map[cell]:
					cost_map[cell]=value;next[cell]=back[k]
					var target:PackedInt32Array=ring[value%RING];target.append(cell);ring[value%RING]=target
					pending+=1
		at+=1
	var result:={"hunting":job.hunting,"size":n,"cost":cost_map,"next":next,"version":job.version}
	if not job.hunting:
		# Cells with nothing built in or beside them can be walked without the physics engine.
		var clear:=PackedByteArray();clear.resize(total)
		for z in range(1,n-1):
			var row:=z*n
			for x in range(1,n-1):
				var c:=row+x
				if cells_kind[c]!=FREE or cells_built[c]!=0:continue
				var good:=1
				for k in 8:
					var cell:=c+around[k]
					if cells_kind[cell]!=FREE or cells_built[cell]!=0:good=0;break
				clear[c]=good
		result["open"]=clear
	return result

## A picture of the map for review: open ground, solid, breakable, and the hearth field.
func image()->Image:
	var picture:=Image.create(size,size,false,Image.FORMAT_RGB8)
	for i in size*size:
		var color:=Color(.16,.2,.16)
		if hearth.size()==kind.size() and hearth[i]<FAR:
			var shade:=fmod(hearth[i]/200.0,1.0)
			color=Color(.18+shade*.25,.3+shade*.3,.2)
		if open.size()==kind.size() and open[i]==0 and kind[i]==FREE:color=color.lerp(Color(.2,.3,.7),.45)
		if built[i]==1:color=color.lerp(Color(.9,.8,.3),.5)
		if kind[i]==SOLID:color=Color(.08,.08,.08)
		elif kind[i]==BREAK:color=Color(.95,.3,.2)
		picture.set_pixel(i%size,i/size,color)
	return picture
