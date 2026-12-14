extends Node3D
## Street life is cosmetic. The host stores the residents, beds and income,
## and each peer animates its own walkers without network traffic.
const B:=preload("res://scripts/fort_kingdom_book.gd")
const TRADER:=14
var king
var folk:Dictionary={}
var clock:=0.
var stamp:={}

func nearby(p:FortPlayer)->int:
	var best:=-1
	var reach:=2.72
	for id in folk:
		var distance:=p.position.distance_to(folk[id].body.position)
		if distance<reach:best=id;reach=distance
	return best

func refresh()->void:
	var wanted:Array=king.s.people.keys()
	if king.has(3) and not king.w.is_night:wanted.append(TRADER)
	for id in folk.keys():
		var site:Dictionary=king.s.plots[king.index(3,true) if id==TRADER else king.s.people[id]] if id in wanted else {}
		if not wanted.has(id) or stamp.get(id)!=site.get("cell"):
			folk[id].body.queue_free();folk.erase(id)
	for id in wanted:
		if folk.has(id):continue
		var body:=FortArt.dwarf((id+3)%8)
		if not body:continue
		var home:int=king.index(3,true) if id==TRADER else king.s.people[id]
		stamp[id]=king.s.plots[home].cell
		var job:int=3 if id==TRADER else B.SHOP[id]
		var place:Dictionary=king.s.plots[king.index(job,true) if job>=10 else home]
		body.position=door(place,id)
		body.rotation.y=PI+place.face*PI*.5
		add_child(body)
		var title:String="Silk caravan" if id==TRADER else B.NAMES[id]
		var tag:=Visuals.label_3d(title,Color("ffd687") if id==TRADER else Color("ffefd1"),2.16)
		tag.visibility_range_end=9.6;tag.pixel_size=.0067;body.add_child(tag)
		var anim:=FortPlayer.find_animation(body)
		if anim:FortEquipment.pose_clips(anim);anim.play("Idle")
		var tool:Node3D
		if id in [0,2,4,5,7,9,11,12]:
			var kit:=FortEquipment.prepare(body);kit.axe.hide()
			tool=FortArt.asset("weapon_hammer")
			if tool:kit.socket.add_child(tool);tool.hide()
		folk[id]={"body":body,"tool":tool,"clip":anim,"site":place,"mode":"","path":[],"delay":0.,"job":job}
		if id==TRADER:
			var horse:=FortArt.asset("horse")
			if horse:
				body.add_child(horse);horse.position=Vector3(-2.1,.0,-.44);horse.rotation.y=-1.08
				var rig:=FortPlayer.find_animation(horse)
				if rig and rig.has_animation("Idle"):rig.play("Idle")

func door(site:Dictionary,id:int)->Vector3:
	return B.at(site)+Vector3(1.2+1.31*(id%4),.05,5.46+.83*((id/4)%2)).rotated(Vector3.UP,site.face*PI*.5)

func route(id:int,actor:Dictionary)->void:
	var job:int=actor.job
	var origin:Dictionary=actor.site
	var dest:Dictionary=king.s.plots[king.index(job,true)]
	var hour:float=1.-king.w.phase_time/king.w.day_length()
	var mode:="work"
	if job<10 and id!=TRADER:
		if king.w.is_night or hour>.91:
			dest=king.s.plots[king.s.people[id]];mode="home"
		elif fposmod(hour+.067*id,1.)>.77:
			dest=king.s.plots[king.index(0,true)];mode="gallery"
		elif id in [0,5,12]:
			for site in king.s.plots:
				if site.step<3 and site.k<10:dest=site;break
	var target:=door(dest,id)
	if mode=="gallery":
		target=B.at(dest)+Vector3(.73*(id%3-1),.17,.82*(id%5)-1.93).rotated(Vector3.UP,dest.face*PI*.5)
	elif mode=="work" and id!=TRADER:
		var shift:=floori(king.time()/11.+id)
		var q:=Vector3(1.91*(shift%5-2),.05,4.79+.57*(id%3))
		if job in [2,10]:q=Vector3((id%3-1)*1.22,.06,2.41+shift%2*.78)
		if id in [0,5,12] and dest.step<3:q=Vector3(-3.62+1.51*(id%3),.05,5.02)
		target=B.at(dest)+q.rotated(Vector3.UP,dest.face*PI*.5)
	var steps:=[]
	if actor.mode=="gallery":steps.append(B.at(origin)+Vector3(0,.05,6.14).rotated(Vector3.UP,origin.face*PI*.5))
	if origin!=dest:
		# The streets follow the boundaries of the 20 m lots.
		var a:=B.at(origin)+Vector3(0,.05,9.54).rotated(Vector3.UP,origin.face*PI*.5)
		var b:=B.at(dest)+Vector3(0,.05,9.54).rotated(Vector3.UP,dest.face*PI*.5)
		var corner:=B.at(origin)+Vector3(9.54,.05,9.54).rotated(Vector3.UP,origin.face*PI*.5)
		var end:=B.at(dest)+Vector3(9.54,.05,9.54).rotated(Vector3.UP,dest.face*PI*.5)
		steps.append_array([a,corner,Vector3(end.x,a.y,corner.z),end,b])
	if mode=="gallery":steps.append(B.at(dest)+Vector3(0,.16,6.14).rotated(Vector3.UP,dest.face*PI*.5))
	steps.append(target)
	actor.site=dest;actor.mode=mode;actor.path=steps

func animate(dt:float)->void:
	if folk.is_empty():return
	var p:FortPlayer=king.w.local_player()
	if not p:return
	clock+=dt
	if clock<.033:return
	var elapsed:=clock;clock=0.
	for id in folk:
		var actor:Dictionary=folk[id]
		var body:Node3D=actor.body
		var anim:AnimationPlayer=actor.clip
		var close:=p.position.distance_squared_to(body.position)<92.*92.
		if king.w.is_night and actor.mode!="home" and actor.job<10:actor.path.clear();actor.delay=0.
		if anim:anim.active=close
		if actor.path.is_empty():
			actor.delay-=elapsed
			if actor.delay<=0.:route(id,actor)
			continue
		var d:Vector3=actor.path.front()-body.position
		var speed:float=1.8+.142*(id%5)
		if d.length()<.09:
			actor.path.pop_front()
			if actor.path.is_empty():
				actor.delay=4.6+id%4
				var working:bool=actor.mode=="work" and actor.tool!=null and (actor.job in [2,10] or actor.site.step<3)
				if actor.tool:actor.tool.visible=working
				if anim:anim.play("Build" if working and anim.has_animation("Build") else "Idle",.16)
				body.rotation.y=PI+actor.site.face*PI*.5
		else:
			if actor.tool:actor.tool.hide()
			body.position=body.position.move_toward(actor.path.front(),speed*elapsed)
			body.rotation.y=lerp_angle(body.rotation.y,atan2(d.x,d.z),1.-exp(-9.*elapsed))
			if anim and anim.current_animation!="Walk":
				anim.play("Walk",.16,speed*anim.get_animation("Walk").length/2.56)
