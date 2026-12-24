class_name FortStance
extends SkeletonModifier3D
## Fort 54: a swing, a shot or a hammer blow is a whole-body clip, so working on the move used to
## stop the feet while the dwarf slid along. This lays the stride back under the action: the legs
## and hips come from the walk, turned toward the way they travel, and everything from the spine up
## keeps the authored action. It costs nothing while no action is playing.
const PARTS:=["pelvis","thigh.L","shin.L","foot.L","thigh.R","shin.R","foot.R"]
## How far the hips turn to follow a sidestep. The feet cover the rest by crossing.
const TURN:=1.18
static var tracks:Dictionary={}
var bones:PackedInt32Array=[]
var root_bone:=-1
var spine_bone:=-1
var clip:Animation
var row:Array=[]
var weight:=0.
var phase:=0.
var yaw:=0.
var backward:=false

static func attach(skeleton:Skeleton3D)->FortStance:
	var layer:=FortStance.new()
	layer.name="Stance"
	for part in PARTS:
		var bone:=skeleton.find_bone(part)
		if bone<0:
			layer.free();return null
		layer.bones.append(bone)
	layer.root_bone=skeleton.find_bone("root")
	layer.spine_bone=skeleton.find_bone("spine")
	layer.active=false
	skeleton.add_child(layer)
	return layer

## Track numbers for the lower body, looked up once per clip.
static func lower(source:Animation)->Array:
	if tracks.has(source):return tracks[source]
	var found:=[]
	for part in PARTS:
		var hit:=-1
		for i in source.get_track_count():
			if source.track_get_type(i)==Animation.TYPE_ROTATION_3D and str(source.track_get_path(i)).ends_with(":"+part):hit=i
		found.append(hit)
	var lift:=-1
	for i in source.get_track_count():
		if source.track_get_type(i)==Animation.TYPE_POSITION_3D and str(source.track_get_path(i)).ends_with(":root"):lift=i
	found.append(lift)
	tracks[source]=found
	return found

## `travel` is the velocity as the dwarf sees it: +Z ahead, +X to the left hand.
func drive(player:AnimationPlayer,gait:String,travel:Vector3,cycles:float,walking:bool,delta:float)->void:
	weight=move_toward(weight,1. if walking else 0.,delta*(9. if walking else 8.))
	if weight<=0.:
		active=false;yaw=0.;return
	if not active:
		active=true;yaw=0.
	if walking:
		if player.has_animation(gait):
			clip=player.get_animation(gait);row=lower(clip)
		var angle:=atan2(travel.x,travel.z)
		# Past a quarter turn it reads better to step backward than to twist the hips round.
		backward=absf(angle)>(1.42 if backward else 1.75)
		if backward:angle=wrapf(angle+PI,-PI,PI)
		yaw=lerp_angle(yaw,clampf(angle,-TURN,TURN),1.-exp(-13.*delta))
		phase=fposmod(phase+(-cycles if backward else cycles)*delta,1.)

func _process_modification_with_delta(_delta:float)->void:
	var skeleton:=get_skeleton()
	if not skeleton or not clip or weight<=0.:return
	var w:=smoothstep(0.,1.,weight)
	var at:=phase*clip.length
	var base:=skeleton.get_bone_global_pose(root_bone).basis.get_rotation_quaternion()
	var hips:=skeleton.get_bone_pose_rotation(bones[0])
	var torso:=base*hips*skeleton.get_bone_pose_rotation(spine_bone)
	if row[7]>=0:
		skeleton.set_bone_pose_position(root_bone,skeleton.get_bone_pose_position(root_bone).lerp(clip.position_track_interpolate(row[7],at),w))
	for i in range(1,PARTS.size()):
		if row[i]<0:continue
		skeleton.set_bone_pose_rotation(bones[i],skeleton.get_bone_pose_rotation(bones[i]).slerp(clip.rotation_track_interpolate(row[i],at),w))
	var step:=hips.slerp(clip.rotation_track_interpolate(row[0],at),w) if row[0]>=0 else hips
	step=base.inverse()*Quaternion(Vector3.UP,yaw*w)*base*step
	skeleton.set_bone_pose_rotation(bones[0],step)
	# The chest stays where the action put it, whatever the hips are doing.
	skeleton.set_bone_pose_rotation(spine_bone,(base*step).inverse()*torso)
