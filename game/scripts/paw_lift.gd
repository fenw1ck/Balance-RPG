class_name PawLift
extends SkeletonModifier3D
## A dog lifts the caught leg so the musher can turn the rope round it (owner, 16 Dec 2026): the upper
## bone swings forward and the lower bone folds, eased in and out. leg: "fore" or "hind"; lift 0..1.

var leg := "fore"
var want := 0.0
var lift := 0.0
var wiggle := 0.0              # a twitch each time the rope is turned


func _process_modification_with_delta(delta: float) -> void:
	lift = move_toward(lift, want, delta * 3.0)
	wiggle = maxf(0.0, wiggle - delta * 2.5)
	if lift <= 0.001:
		return
	var sk := get_skeleton()
	if sk == null:
		return
	var upper := sk.find_bone("upperarm.L" if leg == "fore" else "thigh.L")
	var lower := sk.find_bone("forearm.L" if leg == "fore" else "shin.L")
	var paw := sk.find_bone("fpaw.L" if leg == "fore" else "hpaw.L")
	var k := lift * (1.0 + 0.15 * sin(wiggle * 30.0) * wiggle)
	if upper >= 0:
		sk.set_bone_pose_rotation(upper, sk.get_bone_pose_rotation(upper) * Quaternion(Vector3.RIGHT, deg_to_rad(-38.0 if leg == "fore" else 30.0) * k))
	if lower >= 0:
		sk.set_bone_pose_rotation(lower, sk.get_bone_pose_rotation(lower) * Quaternion(Vector3.RIGHT, deg_to_rad(70.0 if leg == "fore" else -55.0) * k))
	if paw >= 0:
		sk.set_bone_pose_rotation(paw, sk.get_bone_pose_rotation(paw) * Quaternion(Vector3.RIGHT, deg_to_rad(-40.0) * k))
