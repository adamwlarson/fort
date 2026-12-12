class_name FortHearthGrowth
extends RefCounted

const STOCKPILE:=Vector3(4.6,FortCastle.BASE,-.94)
const FORGE:=Vector3(-4.6,FortCastle.BASE,-1.22)
static func workshop(w:FortWorld)->Vector3:return FORGE if w.hearth_level<2 else Vector3(-8.2,FortCastle.BASE,-3)
static func apply(w:FortWorld)->void:
	var keep:=w.find_child("Hearthhold",true,false) as Node3D
	if not keep:return
	var rank:=w.hearth_level
	var fire:=keep.get_node_or_null("Campfire") as Node3D
	if fire:fire.scale=Vector3(1+.10*(rank-1),1+.07*(rank-1),1+.10*(rank-1))
	var bed:=keep.get_node_or_null("HearthFireCollision") as Node3D
	if bed:bed.scale=Vector3(1+.10*(rank-1),1,1+.10*(rank-1))
	var shop:=keep.get_node_or_null("Workshop") as Node3D
	if shop:shop.position=workshop(w)-keep.position;shop.rotation.y=PI/2 if rank>=2 else 0.0
	for prop in w.get_tree().get_nodes_in_group("starter_dressing"):
		prop.visible=rank<2
		for body in prop.find_children("*","StaticBody3D",true,false):body.collision_layer=1 if rank<2 else 0
	var old:=keep.get_node_or_null("HearthGrowth")
	if old:keep.remove_child(old);old.queue_free()
	var detail:=Node3D.new();detail.name="HearthGrowth";keep.add_child(detail)
	FortCastleArt.Crown.growth(detail,rank)
static func flight_height(w:FortWorld,pos:Vector3,goal:Vector3)->float:
	var height:=maxf(FortGround.height(pos.x,pos.z)+4.8,goal.y+3)
	for r in w.castle.rooms.values():
		if not r.complete:continue
		var center:=FortCastle.position(r)
		# Climb before reaching a facade, including diagonals and upper storeys.
		if absf(pos.x-center.x)<16 and absf(pos.z-center.z)<16:height=maxf(height,center.y+6)
	return height
static func sky_open(w:FortWorld,pos:Vector3)->bool:
	for r in w.castle.rooms.values():
		var center:=FortCastle.position(r)
		if r.complete and center.y>pos.y+1 and absf(center.x-pos.x)<10 and absf(center.z-pos.z)<10:return false
	return not (w.pieces and w.pieces.covered(pos))
