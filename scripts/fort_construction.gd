class_name FortConstruction
extends RefCounted
var world:FortWorld
var range_ring:MeshInstance3D
var suggested:=Vector3.INF

# Offer a pair of flanking sites. Reuse the real placement validator, including
# altered terrain, existing buildings and players occupying the suggested tile.
func flank()->Vector3:
	for lane in world.director.announced():
		for depth in [8.5,7.0,6.5,11.5,13.0]:
			for x in [-3.5,3.5,-4.0,4.0,-2.5,2.5]:
				var spot:=Vector3(x,0,depth).rotated(Vector3.UP,lane*PI*.5)
				spot.x=snappedf(spot.x,.5);spot.z=snappedf(spot.z,.5)
				spot.y=world.castle.floor_at(spot)
				if world.build_block_reason("Watchtower",spot,0).is_empty():return spot
	return Vector3.INF

func toggle_guide(p:FortPlayer)->void:
	if not world.local_build_mode or world.build_tab!=0 or world.selected_build!=0:return
	if suggested.is_finite():
		suggested=Vector3.INF
		return
	suggested=flank()
	if not suggested.is_finite():
		world.show_toast("No open flank. Aim to place freely.")
		return
	var delta:=suggested-p.position
	p.look_yaw=atan2(-delta.x,-delta.z)
	p.look_pitch=-.35
	world.toast_time=0

func _init(w:FortWorld)->void:world=w
static func pending(d:Dictionary)->bool:return float(d.get("work_total",0))>0
static func foundation(d:Dictionary)->bool:return pending(d) and d.get("work_kind","")=="build"
static func fraction(d:Dictionary)->float:return clampf(float(d.get("work",0))/maxf(1,float(d.get("work_total",1))),0,1)
static func state(d:Dictionary)->Dictionary:
	var result:Dictionary={}
	for key in ["work","work_total","work_kind","work_cost","work_owner","work_revision","paid"]:
		result[key]=d.get(key,{ } if key in ["work_cost","paid"] else ("" if key=="work_kind" else 0))
	return result
func begin(id:int,owner_id:int,cost:Dictionary,kind:String)->void:
	var d:Dictionary=world.defenses[id]
	d.merge({"work":0.0,"work_total":6.0 if d.kind in ["Barricade","MetalWall"] else 10.0,"work_kind":kind,"work_cost":cost.duplicate(),"work_owner":owner_id,"work_revision":int(d.get("work_revision",0))+1},true)
	if kind=="upgrade":d.work_total=8.0
	else:d.max_hp=float(GameData.RECIPES[d.kind].hp)*.3;d.hp=d.max_hp
	world.broadcast("recv_full",[world.full_state()])
func nearest(p:FortPlayer)->int:
	var nearest_id:=-1;var distance:=4.65
	for id in world.defenses:
		var d:Dictionary=world.defenses[id]
		if pending(d) and p.position.distance_to(d.node.position)<distance:
			nearest_id=id;distance=p.position.distance_to(d.node.position)
	return nearest_id
func work(player_id:int,id:int)->void:
	if not world.defenses.has(id):return
	var d:Dictionary=world.defenses[id];var p:FortPlayer=world.players[player_id]
	if not pending(d) or p.health<=0 or p.mounted_ballista>=0 or p.position.distance_to(d.node.position)>4.65 or not world._allow(player_id,"construction",.65):return
	if d.kind=="Gatehouse" and foundation(d) and world.gates.occupied(d,true):
		world.personal(player_id,"Keep clear of the gatehouse piers and arch while building. Work from beside the entrance.");return
	d.work=minf(d.work_total,d.work+(2.0 if p.role_id==2 else 1.0)*FortBalance.work_multiplier(world.players.size())*world.castle.work_multiplier()*(1.+int(p.boons.get("work",0))*.01));d.work_revision+=1
	visual(d)
	FortStats.award(world,player_id,3)
	world.broadcast("recv_action",[player_id,"construct",d.node.position])
	world.broadcast("recv_fx",[d.node.position+Vector3.UP*.65,Color("#dcc296"),"","construction"])
	if d.work>=d.work_total:
		if not d.has("paid"):d.paid={}
		for resource in d.work_cost:d.paid[resource]=int(d.paid.get(resource,0))+int(d.work_cost[resource])
		var missing:float=d.max_hp-d.hp
		if d.work_kind=="upgrade":d.level+=1
		d.max_hp=float(GameData.RECIPES[d.kind].hp)*(1+.65*(int(d.level)-1));d.hp=maxf(1,d.max_hp-missing)
		d.work_total=0.0;d.work_kind="";d.work_cost={}
		world.broadcast("recv_full",[world.full_state()])
		world.broadcast("recv_fx",[d.node.position+Vector3.UP,Color("#a8dabd"),"READY / "+d.kind,"build"])
func refund(d:Dictionary)->Dictionary:
	var result:Dictionary={}
	for resource in d.get("work_cost",{}):result[resource]=floori(int(d.work_cost[resource])*(1-fraction(d)))
	return result
func salvage_refund(d:Dictionary)->Dictionary:
	var result:Dictionary={}
	for resource in d.get("paid",{}):result[resource]=floori(int(d.paid[resource])*.5*clampf(d.hp/d.max_hp,0,1))
	return result
func salvage(player_id:int,id:int,revision:int)->void:
	if not world.defenses.has(id):return
	var d:Dictionary=world.defenses[id];var p:FortPlayer=world.players[player_id]
	if world.is_night or pending(d) or d.temporary or int(d.get("work_revision",0))!=revision or p.health<=0 or p.position.distance_to(d.node.position)>4:return
	for ally in world.players.values():
		if ally.mounted_ballista==id:world.personal(player_id,"Dismount the ballista before salvaging it.");return
	if world._nearest_enemy(d.node.position,12)>=0:world.personal(player_id,"Clear nearby enemies before salvaging.");return
	var returned:=salvage_refund(d)
	for resource in returned:world.shared[resource]+=int(returned[resource])
	world.broadcast("recv_remove_defense",[id,true]);world.broadcast("recv_full",[world.full_state()])
	world.personal(player_id,"Building salvaged. Returned "+GameData.supplies_text(returned,true))
func cancel(player_id:int,id:int,revision:int)->void:
	if not world.defenses.has(id):return
	var d:Dictionary=world.defenses[id];var p:FortPlayer=world.players[player_id]
	if not pending(d) or int(d.work_revision)!=revision or p.position.distance_to(d.node.position)>4 or player_id not in [1,int(d.work_owner)]:return
	var returned:=refund(d)
	for resource in returned:world.shared[resource]=int(world.shared.get(resource,0))+returned[resource]
	if foundation(d):world.broadcast("recv_remove_defense",[id,true])
	else:d.work_total=0.0;d.work_kind="";d.work_cost={};d.work_revision+=1
	world.broadcast("recv_full",[world.full_state()])
	world.personal(player_id,"Project cancelled. Returned "+GameData.supplies_text(returned,true))
func visual(d:Dictionary)->void:
	var stage:=-1 if not pending(d) else (3 if not foundation(d) else mini(2,int(fraction(d)*3)))
	if int(d.get("work_visual_stage",-2))==stage:return
	d.work_visual_stage=stage
	var previous:Node=d.node.get_node_or_null("Worksite")
	if previous:d.node.remove_child(previous);previous.queue_free()
	for child in d.node.get_children():
		if child is Node3D and child.name!="Status":child.visible=not foundation(d)
	for shape in d.node.find_children("*","CollisionShape3D",true,false):shape.set_deferred("disabled",foundation(d))
	if d.kind=="Gatehouse":
		FortGates.pose(d)
		if stage>=0 and stage<3:
			var gate_site:=FortArt.asset("gatehouse_work_%d"%stage);gate_site.name="Worksite";d.node.add_child(gate_site)
		return
	if stage<0:return
	var site:=Node3D.new();site.name="Worksite";d.node.add_child(site)
	var width:=FortPlacement.wall_width(d.kind) if FortPlacement.is_wall(d.kind) else 2.4
	FortCastleArt.Crown.put(site,"course",Vector3.ZERO,0,Vector3(width/4.4,.32,1.76))
	if foundation(d):FortArt.box_collider(site,Vector3(width,.8,.7),Vector3(0,.4,0))
	if stage>=1:
		for side in [-1.,1.]:
			FortCastleArt.Crown.put(site,"hoarding",Vector3(0,0,side*.82),0,Vector3(width/5.84,.6+.135*stage,.52))
	if stage==2:
		var partial:=FortArt.make_defense(d.kind,false);partial.scale.y=.55;site.add_child(partial)
	if stage==0:
		for x in [-1,1]:
			FortCastleArt.Crown.put(site,"pier",Vector3(x*width*.44,0,.51),0,Vector3.ONE*.45)
	FortCastleArt.Crown.reveal(site)
func draw_range()->void:
	if not is_instance_valid(range_ring):
		var mesh:=TorusMesh.new();mesh.inner_radius=.998;mesh.outer_radius=1.002;mesh.rings=160;mesh.ring_segments=4
		range_ring=Visuals.mesh_node(mesh,Color("#d9c388"));world.add_child(range_ring);range_ring.position.y=.07
		(range_ring.material_override as StandardMaterial3D).shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	range_ring.visible=world.local_build_mode and not world.menu_open
	range_ring.scale=Vector3(world.build_radius(),.12,world.build_radius())
