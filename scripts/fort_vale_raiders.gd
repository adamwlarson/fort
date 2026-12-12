extends RefCounted
## The two Vale specialists still use the horde field for ordinary movement and melee.
## Only the host runs an ability. Its windup uses the normal replicated attack timer.
const TAILWIND:=1.42
const SONG:=1.45
const AURA:=6.6
const BOOST_DURATION:=4.0
const WINDUP:=1.08
const RUSH:=12.8
const WIDTH:=1.05
const EMBER:=Color("#ffac58")
const MINT:=Color("#7cffe0")

static func simulate(w:FortWorld,id:int,e:Dictionary,delta:float)->bool:
	if e.has("vale_cast"):
		if e.vale_cast=="rush":return _rush(w,id,e,delta)
		if w.clock<e.vale_at:return true
		if e.vale_cast=="song":
			_release(w,id,e)
			return true
		e.vale_cast="rush"
		e.vale_at=w.clock+.95
		return _rush(w,id,e,delta)
	if e.attack>0.0 or w.clock<float(e.get("vale_next",0.0)):return false
	e.vale_next=w.clock+.26
	var body:CharacterBody3D=e.node
	var pos:=body.position
	# Casting must not eat an in-flight regular swing or turn the caster through a wall.
	if e.has("swing_target") or e.get("act",0)==FortHorde.WALL:return false
	var hart:bool=e.kind=="Briarhart"
	var nearest:=10.0 if hart else 13.0
	var point:=Vector3.INF
	for p in w.players.values():
		if p.health<=0 or absf(p.position.y-pos.y)>1.15:continue
		var distance:=pos.distance_to(p.position)
		if distance<nearest:
			nearest=distance
			point=p.position
	if hart:
		if not point.is_finite() or nearest<4.0 or not FortNavigation.clear(w,pos,point,.46):return false
		var dir:=Vector3(point.x-pos.x,0,point.z-pos.z).normalized()
		body.rotation.y=atan2(dir.x,dir.z)
		e.vale_heading=dir
		e.vale_finish=pos+dir*(nearest+.65)
		e.vale_finish.y=point.y
		e.vale_cast="windup"
		e.vale_at=w.clock+WINDUP
		e.attack=WINDUP+.86
		w.broadcast("recv_fx",[pos,EMBER,str(id),"vale_charge",e.vale_finish])
	else:
		if not point.is_finite() and pos.length()>16.0:return false
		if _chorus(w,pos).is_empty():return false
		if point.is_finite():body.rotation.y=atan2(point.x-pos.x,point.z-pos.z)
		e.vale_cast="song"
		e.vale_at=w.clock+SONG
		e.attack=SONG+.86
		w.broadcast("recv_fx",[pos,MINT,str(id),"vale_song"])
	e.moving=false
	body.velocity=Vector3.ZERO
	return true

static func _chorus(w:FortWorld,origin:Vector3)->Array[int]:
	var result:Array[int]=[]
	for id in w.enemies_near(origin,AURA):
		if not w.enemies.has(id):continue
		var ally:Dictionary=w.enemies[id]
		if ally.kind not in ["Raider","EmberRunner","Shieldguard","Brute","Prowler"]:continue
		if not FortRaidDirector.is_raider(ally) or ally.get("tailwind_until",0.0)>w.clock:continue
		var pos:Vector3=ally.node.position
		if absf(pos.y-origin.y)>2.0 or origin.distance_squared_to(pos)>AURA*AURA:continue
		result.append(int(id))
		if result.size()==5:break
	return result

static func _release(w:FortWorld,id:int,e:Dictionary)->void:
	var pos:Vector3=e.node.position
	var ids:=PackedStringArray([str(id)])
	for who in _chorus(w,pos):
		w.enemies[who].tailwind_until=w.clock+BOOST_DURATION
		ids.append(str(who))
	# One bounded, reliable effect for the entire song. The regular swarm packet stays 17 bytes.
	w.broadcast("recv_fx",[pos,MINT,",".join(ids),"vale_tailwind"])
	_finish(w,e,7.5)

static func _rush(w:FortWorld,id:int,e:Dictionary,delta:float)->bool:
	var body:CharacterBody3D=e.node
	var start:=body.position
	var direction:Vector3=e.vale_heading
	e.grid=false
	e.climbing=false
	e.bumped=false
	w.horde._move(e,body,direction,delta,RUSH)
	var end:=body.position
	var hit:=false
	for p in w.players.values():
		if p.health<=0:continue
		var closest:=Geometry3D.get_closest_point_to_segment(p.position,start,end) if start!=end else end
		if absf(p.position.y-closest.y)>.97:continue
		if Vector2(p.position.x-closest.x,p.position.z-closest.z).length()>WIDTH:continue
		if not FortNavigation.clear(w,end,p.position,.05):continue
		w._set_health(p.peer_id,p.health-29.0*FortBalance.bite(w.wave))
		hit=true
		break
	if hit or e.bumped or w.clock>=e.vale_at or direction.dot(e.vale_finish-end)<=0:
		w.broadcast("recv_fx",[end,EMBER,str(id),"vale_impact" if hit else "vale_miss"])
		if not hit:e.stun=.87
		_finish(w,e,5.8)
		e.attack=.79
	return true

static func interrupt(w:FortWorld,id:int,e:Dictionary)->void:
	w.broadcast("recv_fx",[e.node.position,MINT,str(id),"vale_break"])
	_finish(w,e,5.0)
	e.attack=0.0

static func _finish(w:FortWorld,e:Dictionary,recover:float)->void:
	e.erase("vale_cast")
	e.vale_next=w.clock+recover
	e.think_at=0.0
	e.moving=false
	e.node.velocity=Vector3.ZERO

## The caster owns its particles. The ground indicator keeps its original direction
## even if knockback nudges the body or the target sidesteps.
static func clear_marker(e:Dictionary)->void:
	var marker:Variant=e.get("vale_marker")
	if is_instance_valid(marker):
		marker.hide()
		marker.queue_free()
	e.erase("vale_marker")
	e.erase("vale_alert")

## A joining dwarf receives any active windups once, without adding to the movement packets.
static func sync_warnings(w:FortWorld,warnings:Array)->void:
	for cue in warnings:
		var id:=int(cue[0])
		if not w.enemies.has(id) or w.enemies[id].has("vale_alert"):continue
		fx(w,cue[2],cue[3],str(id),"vale_song" if cue[1]=="song" else "vale_charge",maxf(.06,float(cue[4])))

static func fx(w:FortWorld,pos:Vector3,end:Vector3,message:String,kind:String,remaining:=-1.0)->void:
	var ids:=message.split(",")
	var e:Dictionary=w.enemies.get(int(ids[0]),{})
	if e.is_empty():return
	clear_marker(e)
	if kind=="vale_charge" or kind=="vale_song":e.vale_alert=kind
	if DisplayServer.get_name()=="headless":return
	var p:=w.local_player()
	if p and p.position.distance_squared_to(pos)>52.0*52.0:return
	if kind=="vale_charge" or kind=="vale_song":
		var charging:=kind=="vale_charge"
		var marker:=MeshInstance3D.new()
		marker.name="BriarhartPath" if charging else "GloamwingSong"
		w.add_child(marker)
		e.vale_marker=marker
		var geometry:=ImmediateMesh.new()
		var paint:=StandardMaterial3D.new()
		paint.vertex_color_use_as_albedo=true
		paint.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		paint.cull_mode=BaseMaterial3D.CULL_DISABLED
		marker.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		geometry.surface_begin(Mesh.PRIMITIVE_TRIANGLES,paint)
		marker.position=pos+Vector3.UP*(.255 if charging else .38)
		if charging:
			_lane(geometry,pos,end)
			w.sound.play_at("animal_stag",pos,-2.5,.83)
		else:
			_halo(geometry)
			w.sound.play_at("wings",pos,-4.0,.76)
		geometry.surface_end()
		marker.mesh=geometry
		var time:=remaining if remaining>0.0 else (WINDUP if charging else SONG)
		var tween:=marker.create_tween().set_parallel()
		if not charging:
			tween.tween_property(marker,"rotation:y",PI*.7,time)
			tween.tween_property(marker,"position:y",pos.y+.53,time)
		tween.tween_property(paint,"albedo_color:a",.48,time*.5)
		tween.chain().tween_property(paint,"albedo_color:a",1.0,time*.5)
		if not charging:tween.tween_property(marker,"scale",Vector3.ONE*.02,.18)
		else:tween.tween_interval(.8)
		tween.chain().tween_callback(marker.queue_free)
		return
	if kind=="vale_tailwind":
		w.sound.play_at("arc",pos,-7.0,1.42)
		w._ring(pos,MINT,AURA,.52)
		for i in range(1,ids.size()):
			var who:=int(ids[i])
			if not w.enemies.has(who):continue
			var body:Node3D=w.enemies[who].node
			var motes:=FortParticles.emitter("Tailwind",11,.52,FortParticles.quad(Vector2(.234,.253)))
			motes.gravity=Vector3(0,1.32,0)
			motes.initial_velocity_min=.16
			motes.initial_velocity_max=.84
			motes.position.y=.76
			motes.emission_shape=CPUParticles3D.EMISSION_SHAPE_SPHERE
			motes.emission_sphere_radius=.35
			motes.scale_amount_curve=FortParticles.curve([.8,1.32,.04])
			motes.color_ramp=FortParticles.ramp([Color("#edffdb"),MINT,Color(.2,.59,.8,0)])
			motes.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			body.add_child(motes)
			motes.emitting=true
			var timer:=motes.create_tween()
			timer.tween_interval(BOOST_DURATION-.52)
			timer.tween_property(motes,"emitting",false,0)
			timer.tween_interval(.56)
			timer.tween_callback(motes.queue_free)
	elif kind=="vale_break":
		w.sound.play_at("crystal",pos,-4.5,1.28)
		w._ring(pos,MINT,.87,.28)
	else:
		w.sound.play_at("slam",pos,-7.0,1.24)
		w._ring(pos,EMBER,1.15,.27)

static func _quad(mesh:ImmediateMesh,a:Vector3,b:Vector3,c:Vector3,d:Vector3,tint:Color)->void:
	mesh.surface_set_color(tint)
	for v in [a,b,c,a,c,d]:mesh.surface_add_vertex(v)

static func _lane(mesh:ImmediateMesh,origin:Vector3,finish:Vector3)->void:
	var path:=finish-origin
	path.y=0
	var dir:=path.normalized()
	var across:=dir.cross(Vector3.UP)
	var length:=path.length()
	var n:=ceili(length)
	var last:=Vector3.ZERO
	for j in range(1,n+1):
		var point:=dir*(length*j/n)
		var xz:=origin+point
		point.y=maxf((finish.y-origin.y)*float(j)/n,FortGround.height(xz.x,xz.z)-origin.y)
		var v:=across*WIDTH
		_quad(mesh,last-v,point-v,point+v,last+v,Color("#ef5a3245"))
		for side in [-1.0,1.0]:
			var rim:Vector3=v*side
			_quad(mesh,last+rim,point+rim,point+rim*.917,last+rim*.917,Color("#ff8034dc"))
			if j%2==1 or j==n:
				var tip:=point+Vector3.UP*.018
				var corner:Vector3=tip+rim*.47-dir*.366
				_quad(mesh,corner,tip,tip-dir*.166,corner-dir*.166,Color("#ffe9a8fb"))
		last=point

static func _halo(mesh:ImmediateMesh)->void:
	# Twelve petals turning around the singer rather than a full-screen color wash.
	for i in 60:
		var a:=Vector3(cos(i*TAU/60),0,sin(i*TAU/60))
		var b:=Vector3(cos((i+1)*TAU/60),0,sin((i+1)*TAU/60))
		_quad(mesh,a*1.23,b*1.23,b*1.31,a*1.31,MINT)
		var start:=1.52+.28*cos(i*TAU/5)
		var finish:=1.52+.28*cos((i+1)*TAU/5)
		_quad(mesh,a*1.24,b*1.24,b*finish,a*start,Color("#55eae881"))
		if i%5==0:
			var tangent:=a.cross(Vector3.UP)*.095
			var mid:=a*1.945
			_quad(mesh,mid-tangent,mid+a*.19,mid+tangent,mid-a*.14,Color("#fff1b0"))
