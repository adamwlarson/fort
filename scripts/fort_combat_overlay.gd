class_name FortCombatOverlay
extends Control
var world:FortWorld
var reticle_visible:=false
var reticle_position:=Vector2.ZERO
var bar_count:=0
var enemy_bar_count:=0
func _ready()->void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
## Fort 56: the health of whichever boss is in the fight, wide across the top of the screen.
const TITLES:={"Kilnmaw":"KILNMAW, THE OVEN THAT WALKS","Colossus":"THE RUNEFORGED COLOSSUS","Vargan":"VARGAN BLACKTHORN","Emberdrake":"EMBERDRAKE","Frostwyrm":"FROSTWYRM"}
var boss_shown:=""
var boss_trail:=1.
func _boss(p:FortPlayer)->void:
	var best:Dictionary={};var gap:=INF
	for e in world.enemies.values():
		if not TITLES.has(e.kind) or e.hp<=0:continue
		var d:float=p.position.distance_to(e.node.position)
		if d<(70. if e.kind in ["Colossus","Kilnmaw"] else 30.) and d<gap:gap=d;best=e
	if best.is_empty():boss_shown="";return
	var left:=clampf(best.hp/best.max_hp,0,1)
	if boss_shown!=best.kind:boss_shown=best.kind;boss_trail=left
	# The pale part is what the last few blows took off.
	boss_trail=maxf(left,move_toward(boss_trail,left,get_process_delta_time()*.22))
	var wide:=minf(480.,size.x*.38)
	var box:=Rect2((size.x-wide)*.5,BOSS_Y,wide,12)
	var font:=ThemeDB.fallback_font
	var open:=float(best.get("maw_open",-1.))>world.clock
	var title:String="FURNACE OPEN  ·  DOUBLE DAMAGE" if open else TITLES[best.kind]
	var at:=Vector2(box.position.x,box.position.y-7)
	draw_string_outline(font,at,title,HORIZONTAL_ALIGNMENT_CENTER,wide,15,6,Color(.05,.03,.03,.9))
	draw_string(font,at,title,HORIZONTAL_ALIGNMENT_CENTER,wide,15,Color("#ffd97a") if open else Color("#f6e3c4"))
	draw_rect(box.grow(3),Color(.05,.03,.03,.88))
	draw_rect(box.grow(3),Color("#b98a4c"),false,1.5)
	draw_rect(Rect2(box.position,Vector2(wide*boss_trail,12)),Color("#f4d9a8"))
	draw_rect(Rect2(box.position,Vector2(wide*left,12)),Color("#ffb02e") if open else Color("#d8492c"))
	draw_rect(Rect2(box.position,Vector2(wide*left,4)),Color(1,1,1,.20))
	draw_line(box.position+Vector2(wide*.5,0),box.position+Vector2(wide*.5,12),Color(.05,.03,.03,.7),2)
## Under the objective and the notices.
const BOSS_Y:=128.
func _process(_delta:float)->void:queue_redraw()
func _draw()->void:
	reticle_visible=false;bar_count=0;enemy_bar_count=0
	var p:=world.local_player()
	if not p or world.menu_open or p.health<=0 or world.ended:return
	var camera:=p.camera
	for e in world.enemies.values():
		if e.hp<=0 or e.hp>=e.max_hp:continue
		if e.kind==FortKilnmaw.KIND:continue
		var boss:bool=e.kind in ["Colossus","Vargan"] or e.kind in FortEncounters.DRAGONS
		if p.position.distance_to(e.node.position)>(90 if boss else 40):continue
		var point:Vector3=e.label.global_position+Vector3.UP*.18
		if camera.is_position_behind(point):continue
		var screen:=camera.unproject_position(point)
		if not get_viewport_rect().has_point(screen):continue
		if not world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(camera.get_camera_transform().origin,point,1)).is_empty():continue
		var width:=80.0 if boss else 44.0
		var pos:=screen-Vector2(width/2,2)
		draw_rect(Rect2(pos-Vector2(1,1),Vector2(width+2,6)),Color(.04,.025,.025,.9))
		draw_rect(Rect2(pos,Vector2(width,4)),Color("#51332e"))
		draw_rect(Rect2(pos,Vector2(width*clampf(e.hp/e.max_hp,0,1),4)),Color("#e77c65"))
		enemy_bar_count+=1
		if enemy_bar_count>=80:break
	_boss(p)
	for d in world.defenses.values():
		var distance:float=p.position.distance_to(d.node.position)
		if distance>22 or (d.hp>=d.max_hp and distance>6 and not FortConstruction.pending(d)):continue
		var point:Vector3=d.node.position+Vector3.UP*(3.6 if d.kind=="Watchtower" else 2.5)
		if d.kind=="Gatehouse":point=d.node.position+Vector3.UP*(1.8+FortConstruction.fraction(d)*4 if FortConstruction.foundation(d) else 6.6)
		if camera.is_position_behind(point):continue
		var screen:=camera.unproject_position(point)
		if not get_viewport_rect().has_point(screen):continue
		# Terrain/building occlusion keeps bars from showing through walls.
		var obstruction:=world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(camera.get_camera_transform().origin,point,1))
		if not obstruction.is_empty():continue
		var rect:=Rect2(screen-Vector2(28,2),Vector2(56,4))
		draw_rect(Rect2(rect.position-Vector2(2,2),rect.size+Vector2(4,4)),Color(.025,.045,.04,.85))
		draw_rect(Rect2(rect.position,Vector2(56*clampf(d.hp/d.max_hp,0,1),4)),Color("#a8d3a2") if d.hp>d.max_hp*.35 else Color("#de956e"))
		bar_count+=1
		if d.kind=="Gatehouse" and not FortConstruction.foundation(d):
			var gate_color:=Color("#ddae70") if not FortGates.passable(d) else Color("#9ad3b6")
			if d.get("gate_blocked",false):gate_color=Color("#ed937a")
			var glyph:=screen+Vector2(-39,-4)
			draw_rect(Rect2(glyph,Vector2(7,9)),gate_color,false,1.5)
			if not FortGates.passable(d):draw_line(glyph+Vector2(0,5),glyph+Vector2(7,5),gate_color,2)
		if FortConstruction.pending(d):draw_rect(Rect2(rect.position+Vector2(0,7),Vector2(56*FortConstruction.fraction(d),3)),Color("#e4bd78"))
	reticle_visible=not world.local_build_mode and (p.mounted_ballista>=0 or (GameData.ranged(p.weapon) and (p.aiming() or Vector2(p.velocity.x,p.velocity.z).length()<0.3)))
	if not reticle_visible:return
	var solution:=FortAim.solution(world,p,p.shot_direction(),p.mounted_ballista>=0)
	if camera.is_position_behind(solution.point):reticle_visible=false;return
	reticle_position=camera.unproject_position(solution.point)
	if not get_viewport_rect().has_point(reticle_position):reticle_visible=false;return
	var color:=Color("#f0c883") if solution.blocked else (Color("#ee967f") if solution.enemy>=0 else Color("#f4f1df"))
	var point:=reticle_position
	draw_arc(point,5,0,TAU,20,Color(0,0,0,.85),4,true)
	draw_arc(point,5,0,TAU,20,color,1.5,true)
	for axis in [Vector2.RIGHT,Vector2.LEFT,Vector2.UP,Vector2.DOWN]:
		draw_line(point+axis*9,point+axis*15,Color(0,0,0,.8),4,true)
		draw_line(point+axis*9,point+axis*15,color,1.5,true)
