class_name EarFold
extends SkeletonModifier3D
## Folds one ear tip over, on top of whatever the dog's animation is doing: a bent ear as part of that
## dog's look (owner, 15 Dec 2026). The same bone carries the ear expressions in the glb.

@export var bone_name := "ear_tip.L"
@export var fold_degrees := -75.0


func _process_modification_with_delta(_delta: float) -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	var b := sk.find_bone(bone_name)
	if b < 0:
		return
	sk.set_bone_pose_rotation(b, sk.get_bone_pose_rotation(b) * Quaternion(Vector3.RIGHT, deg_to_rad(fold_degrees)))
