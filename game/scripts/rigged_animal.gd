class_name RiggedAnimal
extends Node3D
## A rigged animal from the art engine (Art-Assets engine/animals/ungulate.py --rig): the alpaca and the moose
## share one rig; their actions are idle, walk, graze, the alpaca's scamper, and the moose's lie_down (onto its
## wrists first, then the hind end) and lying. The moose walks with a rolling, high-stepping gait. Faces -Z.

const MODELS := {"alpaca": "res://assets/packs/alpaca.glb", "moose": "res://assets/animals/moose.glb",
	"wolf": "res://assets/packs/wolf.glb", "fox": "res://assets/packs/fox.glb", "deer": "res://assets/packs/deer.glb",
	"stag": "res://assets/packs/stag.glb",
	# the S Arctic's birds, built and rigged in the art engine (Art-Assets engine/animals/bird.py, 23 Dec 2026):
	# standing (idle, walk; peck for the flyers) and flying (glide, flap)
	"penguin": "res://assets/animals/gentoo_penguin.glb", "albatross": "res://assets/animals/wandering_albatross.glb",
	"albatross_standing": "res://assets/animals/wandering_albatross_standing.glb",
	"skua": "res://assets/animals/brown_skua.glb", "skua_flying": "res://assets/animals/brown_skua_flying.glb",
	# the guanaco on the ungulate skeleton (idle, walk, graze) and two S Arctic insects at life size
	# (Art-Assets engine/animals/creature.py: idle, walk), 23 Dec 2026
	"guanaco": "res://assets/animals/guanaco.glb", "longhorn_beetle": "res://assets/animals/longhorn_beetle.glb",
	"flightless_midge": "res://assets/animals/flightless_midge.glb",
	# the rest of the S Arctic's approved animals, rigged (owner, 23 Dec 2026): the huemul (idle, walk, graze),
	# Darwin's fox (the dog rig: walk, trot, run, breathe), the Weddell seal (idle, the galumph), the Magellanic
	# woodpecker on a snag (idle, hop, peck), the springtail, krill and copepod (idle, walk or swim), and the
	# diatom chain (no moving parts)
	"huemul": "res://assets/animals/huemul.glb", "darwins_fox": "res://assets/animals/darwins_fox.glb",
	"seal": "res://assets/animals/weddell_seal.glb", "woodpecker": "res://assets/animals/magellanic_woodpecker.glb",
	"springtail": "res://assets/animals/springtail.glb", "krill": "res://assets/animals/krill.glb",
	"copepod": "res://assets/animals/copepod.glb", "diatom": "res://assets/animals/diatom.glb"}
## Free pack animals (Quaternius Ultimate Animated Animals, CC0; owner, 22 Dec 2026: hand-built gives way to free
## packs, our sled dogs and the moose stay ours). Their clips by our action names:
const PACK_ACTIONS := {"idle": "Idle", "walk": "Walk", "graze": "Eating", "scamper": "Gallop", "run": "Gallop",
	"attack": "Attack", "death": "Death", "jump": "Gallop_Jump"}
var pack := false
var player: AnimationPlayer
var current := ""


static func make(kind: String) -> RiggedAnimal:
	var a := RiggedAnimal.new()
	a.name = kind.capitalize()
	var m: Node3D = load(MODELS[kind]).instantiate()
	a.add_child(m)
	a.pack = (MODELS[kind] as String).begins_with("res://assets/packs/")
	if a.pack:
		PackLook.apply(m, "arctic", 0.0)      # the shared toon finish, their own colours
	for mi in ([] if a.pack else m.find_children("*", "MeshInstance3D", true, false)):   # the coat is painted in vertex colours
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
			if n != "lie_down" and n != "Death":             # lying down happens once; then "lying" loops
				a.player.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	return a


## Play an action (blending from the last); speed scales it.
func act(action: String, speed := 1.0, blend := 0.25) -> void:
	if pack:
		action = PACK_ACTIONS.get(action, action)
	if player == null or not player.has_animation(action):
		return
	if action != current or not player.is_playing():
		player.play(action, blend, speed)
		current = action
	else:
		player.speed_scale = speed


## Whether it can do an action (by our name).
func can(action: String) -> bool:
	return player != null and player.has_animation(PACK_ACTIONS.get(action, action) if pack else action)


## Step the animation without frames (tests and cut scenes stepped by hand).
func step(dt: float) -> void:
	if player and player.is_playing():
		player.advance(dt)
