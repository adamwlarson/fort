extends SkeletonModifier3D
## Runs after the normal locomotion clips. The modifier only touches bones for
## the current pose. Removing it hands the exact rig back to locomotion.
const Props:=preload("res://scripts/fort_revelry_props.gd")
var mood:=""
var elapsed:=0.
var beat:=0.
var hit:=0.
var note:=0
var chair:=false
var hips:=.45
var held:MeshInstance3D
var music:MeshInstance3D
var skeleton:Skeleton3D
var bone:Dictionary={}
var rest:Array[Transform3D]=[]
var hand_offset:Dictionary={}

func attach(p:FortPlayer,kind:String,seated:bool)->void:
	mood=kind
	chair=seated
	skeleton=p.equipment.skeleton
	for i in skeleton.get_bone_count():
		bone[skeleton.get_bone_name(i)]=i
		rest.append(skeleton.get_bone_global_rest(i))
	hips=rest[bone.pelvis].origin.y
	for suffix in [".L",".R"]:
		var hand:Transform3D=rest[bone["hand"+suffix]]
		var center:Vector3=hand.origin+hand.basis.y*.088
		hand_offset[suffix]=center-rest[bone["forearm"+suffix]].origin
	if mood in ["lute","drum","bell","toast"]:
		held=Props.make(mood)
		skeleton.add_child(held)
		if mood!="toast":
			music=Props.make("note")
			music.visible=false
			skeleton.add_child(music)
	skeleton.add_child(self)
	p.equipment.hand.visible=false
	if is_instance_valid(p.backpack_visual):p.backpack_visual.visible=false
	if is_instance_valid(p.armor_visual):p.armor_visual.visible=false

func detach(p:FortPlayer)->void:
	active=false
	if is_instance_valid(held):held.queue_free()
	if is_instance_valid(music):music.queue_free()
	if is_instance_valid(p):
		p.dwarf_visual.transform=Transform3D.IDENTITY
		p.equipment.hand.visible=true
		if is_instance_valid(p.backpack_visual):p.backpack_visual.visible=true
		if is_instance_valid(p.armor_visual):p.armor_visual.visible=true
		if p.nameplate:p.nameplate.position=Vector3.UP*1.95
		if p.camera_pivot and mood in ["sit","rest"]:
			p.camera_pivot.position.x=0.
			p.camera_pivot.position.z=0.
	queue_free()

func anchor(p:FortPlayer,item:Dictionary)->void:
	if mood not in ["sit","rest"]:return
	var pose:=Transform3D.IDENTITY
	if chair or mood=="rest":
		var base:=Transform3D(Basis(Vector3.UP,item.yaw),item.pos-p.position)
		if mood=="rest":
			pose=base*Transform3D(Basis(Vector3.RIGHT,-PI/2),Vector3(0,1.13,.43))
		else:
			# The short shins need to clear the lip of the cushion.
			pose=base*Transform3D(Basis.IDENTITY,Vector3(0,.68-hips,.285))
		p.dwarf_visual.transform=p.visual_root.transform.affine_inverse()*pose
		if p.camera_pivot:
			# Keep the seat in view without moving the authoritative capsule
			# inside furniture or bypassing collision on the way back out.
			var pan:=smoothstep(0.,.37,elapsed)
			p.camera_pivot.position.x=pose.origin.x*pan
			p.camera_pivot.position.z=pose.origin.z*pan
	else:p.dwarf_visual.position.y=.155-hips
	if p.nameplate:p.nameplate.position=pose.origin+Vector3.UP*(.73 if mood=="rest" else 1.92)

func _lean(key:String,x:float,y:float=0.,z:float=0.)->void:
	var index:int=bone[key]
	var basis:Basis=rest[index].basis
	var bend:=basis.inverse()*Basis.from_euler(Vector3(x,y,z))*basis
	skeleton.set_bone_pose_rotation(index,(skeleton.get_bone_rest(index).basis*bend).get_rotation_quaternion())

# Two-link arm solve. Reach is clamped per dwarf. Aim the centre of the closed
# fist at a moving string, drum skin or handle with the elbow out to the side.
func _reach(suffix:String,target:Vector3)->void:
	var shoulder:int=bone["upper_arm"+suffix]
	var elbow:int=bone["forearm"+suffix]
	var origin:=skeleton.get_bone_global_pose(shoulder).origin
	var from:Vector3=rest[elbow].origin-rest[shoulder].origin
	var distal:Vector3=hand_offset[suffix]
	var a:=from.length()
	var b:=distal.length()
	var length:=clampf(origin.distance_to(target),absf(a-b)+.015,a+b-.003)
	var axis:=origin.direction_to(target)
	var pole:=Vector3(1. if suffix==".R" else -1.,-.94,-.51).slide(axis).normalized()
	var along:=(a*a+length*length-b*b)/(2.*length)
	var upper:=axis*along+pole*sqrt(maxf(0.,a*a-along*along))
	var lower:=axis*length-upper
	var up:=Basis(Quaternion(from.normalized(),upper.normalized()))*rest[shoulder].basis
	var low:=Basis(Quaternion(distal.normalized(),lower.normalized()))
	var parent:=skeleton.get_bone_global_pose(skeleton.get_bone_parent(shoulder)).basis
	skeleton.set_bone_pose_rotation(shoulder,(parent.inverse()*up).orthonormalized().get_rotation_quaternion())
	skeleton.set_bone_pose_rotation(elbow,(up.inverse()*low*rest[elbow].basis).orthonormalized().get_rotation_quaternion())
	var hand:int=bone["hand"+suffix]
	skeleton.set_bone_pose_rotation(hand,skeleton.get_bone_rest(hand).basis.get_rotation_quaternion())

func _process_modification()->void:
	var t:=elapsed
	var wave:=sin(TAU*beat)
	var bounce:=sin(2.*TAU*beat)
	var tilt:=sin(3.*t)
	var left:=Vector3(-.36,.55,.17)
	var right:=Vector3(.36,.55,.17)
	match mood:
		"dance","step":
			var high:=mood=="dance"
			var spring:=absf(wave)
			var root:int=bone.root
			skeleton.set_bone_pose_position(root,Vector3(wave*.065,spring*.08-.03,0))
			_lean("pelvis",.065,.21*wave,.05*bounce)
			_lean("chest",-.13,-.4*wave,.09*wave)
			_lean("head",.13+.11*bounce,-.22*wave,-.14*wave)
			for side in [-1.,1.]:
				var foot:=".L" if side<0 else ".R"
				var lift:=maxf(0.,float(side)*wave)
				_lean("thigh"+foot,-.15-lift*(1.18 if high else .6),.09*side,.22*lift*side)
				_lean("shin"+foot,.25+lift*(.59-.47*bounce if high else .91))
				_lean("foot"+foot,-.12-lift*.11)
			if high:
				left=Vector3(-.5+.11*wave,1.17-.19*wave,.28+.13*wave)
				right=Vector3(.5+.11*wave,1.17+.19*wave,.28-.13*wave)
			else:
				left=Vector3(-.31,.95+.19*wave,.32-.12*wave)
				right=Vector3(.31,.95-.19*wave,.32+.12*wave)
		"wave":
			_lean("head",.07*tilt,.19,.12)
			right=Vector3(.39+.21*sin(t*11.),1.34+.046*cos(t*22.),.16)
		"cheer":
			_lean("head",-.26+.12*cos(12.*t))
			_lean("spine",-.08)
			left=Vector3(-.44,1.28+.12*sin(10.*t),.14)
			right=Vector3(.44,1.28+.12*sin(10.*t),.14)
		"bow":
			var bend:=smoothstep(.05,.64,t)*smoothstep(.03,.68,2.55-t)
			_lean("spine",.75*bend)
			_lean("neck",.26*bend)
			right=Vector3(.09,.8-.29*bend,.32+.24*bend)
			left=Vector3(-.42,.62,-.15)
		"sit":
			_lean("spine",(-.08 if chair else .09)+.02*tilt)
			_lean("head",.06+.04*tilt,.12*sin(t*.91))
			for foot in [".L",".R"]:
				_lean("thigh"+foot,-1.44 if chair else -1.87)
				_lean("shin"+foot,1.22 if chair else .71)
				_lean("foot"+foot,-.23 if chair else .16)
			left=Vector3(-.27,hips+.14,.29)
			right=Vector3(.27,hips+.14,.29)
		"rest":
			_lean("spine",.025*tilt)
			_lean("head",.16,.25)
			left=Vector3(-.147,.69+.012*tilt,.29)
			right=Vector3(.107,.63+.012*tilt,.305)
		"toast":
			var lift:=smoothstep(.08,.57,t)*smoothstep(.04,.65,3.-t)
			_lean("head",-.16*lift,.24*lift)
			right=Vector3(.49,.66+.61*lift,.31)
			held.position=right
			held.rotation.z=-.17*lift
		"lute":
			held.position=Vector3(.115,.68+.016*wave,.345)
			held.rotation.z=-.42+.035*wave
			left=held.transform*Vector3(-.46+.016*note,-.054,-.03)
			right=held.transform*Vector3(.054,.052-hit*.137,.091)
			_lean("head",.21+.1*hit,-.25,.09*wave)
		"drum":
			held.position=Vector3(0,.505,.36)
			held.rotation.x=.26
			left=Vector3(-.14,.85-.135*(hit if note%2==0 else 0.),.32)
			right=Vector3(.14,.85-.135*(hit if note%2!=0 else 0.),.32)
			_lean("head",.19+.14*hit)
		"bell":
			right=Vector3(.49,.98+.21*hit,.28)
			held.position=right
			held.rotation.z=.19-.69*hit
			_lean("head",.07*wave,.27,.12*hit)
	if music:
		music.visible=hit>0.
		music.position=Vector3(.52-.18*hit,1.79-.51*hit,.22)
		music.rotation=Vector3(.06,-.21,-.27+.41*hit)
		music.scale=Vector3.ONE*smoothstep(0.,.29,hit)
	_reach(".L",left)
	_reach(".R",right)
