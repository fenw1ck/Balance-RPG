class_name RiggedAnimal
extends Node3D
## A rigged animal from the art engine (Art-Assets engine/animals/ungulate.py --rig): the alpaca and the moose
## share one rig; their actions are idle, walk, graze, the alpaca's scamper, and the moose's lie_down (onto its
## wrists first, then the hind end) and lying. The moose walks with a rolling, high-stepping gait. Faces -Z.

const MODELS := {"alpaca": "res://assets/animals/alpaca.glb", "moose": "res://assets/animals/moose.glb"}
var player: AnimationPlayer
var current := ""


static func make(kind: String) -> RiggedAnimal:
	var a := RiggedAnimal.new()
	a.name = kind.capitalize()
	var m: Node3D = load(MODELS[kind]).instantiate()
	a.add_child(m)
	for mi in m.find_children("*", "MeshInstance3D", true, false):   # the coat is painted in vertex colours
		var mesh: Mesh = (mi as MeshInstance3D).mesh
		for si in mesh.get_surface_count():
			var bm := mesh.surface_get_material(si) as BaseMaterial3D
			if bm and not bm.vertex_color_use_as_albedo and (mesh.surface_get_format(si) & Mesh.ARRAY_FORMAT_COLOR):
				var mat := bm.duplicate() as BaseMaterial3D
				mat.vertex_color_use_as_albedo = true
				(mi as MeshInstance3D).set_surface_override_material(si, mat)
	var aps := m.find_children("*", "AnimationPlayer", true, false)
	if not aps.is_empty():
		a.player = aps[0]
		for n in a.player.get_animation_list():
			if n != "lie_down":             # lying down happens once; then "lying" loops
				a.player.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	return a


## Play an action (blending from the last); speed scales it.
func act(action: String, speed := 1.0, blend := 0.25) -> void:
	if player == null or not player.has_animation(action):
		return
	if action != current or not player.is_playing():
		player.play(action, blend, speed)
		current = action
	else:
		player.speed_scale = speed


## Step the animation without frames (tests and cut scenes stepped by hand).
func step(dt: float) -> void:
	if player and player.is_playing():
		player.advance(dt)
