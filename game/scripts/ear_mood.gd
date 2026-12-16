class_name EarMood
extends SkeletonModifier3D
## The ears on top of whatever the body is doing (owner, 16 Dec 2026): pricked forward and focused on the
## approach to a distraction or when the team waits to go, laid back when upset or hurt, one ear
## twitching when unsure. The poses are the glb's own ear actions (ears_focused, ears_back, ear_twitch),
## blended in and out so the ears move rather than snap.

const BONES := ["ear.L", "ear.R", "ear_tip.L", "ear_tip.R"]
const FADE := 6.0              # blend per second

var player: AnimationPlayer
var want := ""                 # "", "ears_focused", "ears_back" or "ear_twitch"
var current := ""
var weight := 0.0
var _t := 0.0
var _tracks := {}              # animation -> {bone index: track index}


func _anim_tracks(sk: Skeleton3D, anim: String) -> Dictionary:
	if _tracks.has(anim):
		return _tracks[anim]
	var out := {}
	if player != null and player.has_animation(anim):
		var a := player.get_animation(anim)
		for k in a.get_track_count():
			if a.track_get_type(k) != Animation.TYPE_ROTATION_3D:
				continue
			var bone := a.track_get_path(k).get_concatenated_subnames()
			if bone in BONES:
				out[sk.find_bone(bone)] = k
	_tracks[anim] = out
	return out


func _process_modification_with_delta(delta: float) -> void:
	var sk := get_skeleton()
	if sk == null or player == null:
		return
	if want != current:               # ease the old pose out, then the new one in
		weight = move_toward(weight, 0.0, delta * FADE)
		if weight <= 0.0:
			current = want
			_t = 0.0
	elif current != "":
		weight = move_toward(weight, 1.0, delta * FADE)
	if current == "" or weight <= 0.0:
		return
	_t += delta
	var a := player.get_animation(current)
	var at := fmod(_t, maxf(a.length, 0.001))
	var tr := _anim_tracks(sk, current)
	for b in tr:
		var q: Quaternion = a.rotation_track_interpolate(tr[b], at)
		var rest := sk.get_bone_rest(b).basis.get_rotation_quaternion()
		var d := (rest.inverse() * q).normalized()
		sk.set_bone_pose_rotation(b, sk.get_bone_pose_rotation(b) * Quaternion.IDENTITY.slerp(d, weight))
