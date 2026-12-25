class_name FortEquipment
extends RefCounted

# Fort 26 dwarves are textured, skinned characters without a baked-in tool.
# Hand tools hang from a grip node so every weapon model (authored with its haft along +Y
# and its edge toward +X) points forward like a held tool instead of extending the forearm.
# Fort 34 dwarves have a closed right fist and a grip.R bone in the middle of it, oriented
# like hand.R; older rigs without that bone fall back to an offset along the hand.
const GRIP_OFFSET := Vector3(0, 0.085, -0.01)
const LOOPS := ["Idle","Walk","Run","Gather","Build","Aim","March","Air","Ride","Ride_Rush","Downed","Ride_Gather","Ride_Build"]
const ONCE := ["Axe_Swing","Swing_B","Swing_C","Heavy_Swing","Heavy_B","Cast","Shoot","Thrust","Hit","Fall"]
## Fort 57 moves. The game plays older clips where a file lacks one, see FortMoves.playable.
const MOVES_LOOP := ["Charge","Pike_Charge"]
const MOVES_ONCE := ["Heavy_C","Thrust_B","Thrust_C","Sweep","Launch","Smash","Pike_Sweep","Pike_Launch","Pike_Smash","Signature","Pike_Signature","Roll","Backstep"]
static var body_mesh: Mesh
static var axe_mesh: Mesh

static func grip_basis() -> Basis:
	return Basis(Vector3.RIGHT, -2.0) * Basis(Vector3.UP, -PI / 2)

static func prepare(dwarf: Node3D) -> Dictionary:
	var skeleton: Skeleton3D = dwarf.find_children("*", "Skeleton3D", true, false)[0]
	var source: MeshInstance3D = dwarf.find_children("*", "MeshInstance3D", true, false)[0]
	body_mesh = source.mesh
	var hand := BoneAttachment3D.new()
	var fist := skeleton.find_bone("grip.R") >= 0
	hand.name = "WeaponHand"; hand.bone_name = "grip.R" if fist else "hand.R"
	skeleton.add_child(hand)
	var grip := Node3D.new()
	grip.name = "Grip"; grip.position = Vector3.ZERO if fist else GRIP_OFFSET; grip.basis = grip_basis().scaled(Vector3.ONE * 0.82)
	hand.add_child(grip)
	var axe: Node3D = FortArt.asset("weapon_axe")
	axe.name = "GatheringAxe"
	grip.add_child(axe)
	var axe_part: MeshInstance3D = axe.find_children("*", "MeshInstance3D", true, false)[0]
	axe_mesh = axe_part.mesh
	return {"axe": axe, "socket": grip, "hand": hand, "skeleton": skeleton}

static func pose_clips(player: AnimationPlayer) -> void:
	for clip in LOOPS+MOVES_LOOP:
		if player.has_animation(clip): player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	for clip in ONCE+MOVES_ONCE:
		for variant in [clip, "Ride_" + clip]:
			if player.has_animation(variant): player.get_animation(variant).loop_mode = Animation.LOOP_NONE
