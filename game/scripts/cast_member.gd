class_name CastMember
extends Node3D
## One of Balance's people, built from the approved 2D design (Art-Assets engine/people/cast3d.py:
## Quaternius's CC0 base body reshaped to the design, the face and clothes mapped from the drawing), with the
## cast's animations (Quaternius's CC0 Universal Animation Library, cut to cast_anims.glb). Its
## AnimationPlayer answers the names the scenes use: idle, walk, run, talk, work, interact, kneel, sit.

const ANIMS := "res://assets/people/cast/cast_anims.glb"
const NAMES := {"idle": "Idle", "walk": "Walk", "run": "Jog_Fwd", "talk": "Idle_Talking", "work": "Interact",
	"interact": "Interact", "kneel": "Fixing_Kneeling", "pick_up": "PickUp_Table", "sit": "Sitting_Idle",
	"crouch": "Crouch_Idle", "hit": "Hit_Chest"}
const LOOPED := ["idle", "walk", "run", "talk", "sit", "crouch", "kneel", "work"]
static var _lib: AnimationLibrary

var player: AnimationPlayer


static func make(id: String) -> CastMember:
	var c := CastMember.new()
	c.name = id
	var path := "res://assets/people/cast/%s.glb" % id
	var model: Node3D = load(path).instantiate() if ResourceLoader.exists(path) else Node3D.new()
	c.add_child(model)
	model.rotation.y = PI                # the model faces +Z; Balance's people face -Z (look_at)
	for mi in model.find_children("*", "MeshInstance3D", true, false):   # the kuspuk's trim is in vertex colours
		var mesh: Mesh = (mi as MeshInstance3D).mesh
		for si in mesh.get_surface_count():
			var bm := mesh.surface_get_material(si) as BaseMaterial3D
			if bm and (mesh.surface_get_format(si) & Mesh.ARRAY_FORMAT_COLOR):
				srgb_colours(mesh)
				var m := bm.duplicate() as BaseMaterial3D
				m.vertex_color_use_as_albedo = true
				(mi as MeshInstance3D).set_surface_override_material(si, m)
	c.player = AnimationPlayer.new()
	c.player.name = "AnimationPlayer"
	model.add_child(c.player)            # its root is the model: Armature/Skeleton3D:bone, as in the library
	c.player.add_animation_library("", library())
	c.player.play("idle")
	return c


static func library() -> AnimationLibrary:
	if _lib:
		return _lib
	_lib = AnimationLibrary.new()
	if not ResourceLoader.exists(ANIMS):
		return _lib
	var src: Node = load(ANIMS).instantiate()
	var ap := src.get_node("AnimationPlayer") as AnimationPlayer
	for k in NAMES:
		if ap.has_animation(NAMES[k]):
			var a: Animation = ap.get_animation(NAMES[k]).duplicate()
			a.loop_mode = Animation.LOOP_LINEAR if k in LOOPED else Animation.LOOP_NONE
			_lib.add_animation(k, a)
	src.free()
	return _lib


func act(n: String, speed := 1.0) -> void:
	if player and player.has_animation(n):
		if player.assigned_animation != n:
			player.play(n, 0.25)
		player.speed_scale = speed


## The art's vertex colours (a kuspuk's trim, a headscarf's dots) are written linear, as Blender renders them;
## the compatibility renderer shows vertex colours as they are against sRGB textures, so they came out darker
## than the textures beside them. Converted once per mesh (meshes are shared between people).
static func srgb_colours(mesh: Mesh) -> void:
	var am := mesh as ArrayMesh
	if am == null or am.has_meta("srgb_colours"):
		return
	am.set_meta("srgb_colours", true)
	var surfaces := []
	for si in am.get_surface_count():
		var arr: Array = am.surface_get_arrays(si)
		if arr[Mesh.ARRAY_COLOR] != null:
			var cols: PackedColorArray = arr[Mesh.ARRAY_COLOR]
			for i in cols.size():
				cols[i] = cols[i].linear_to_srgb()
			arr[Mesh.ARRAY_COLOR] = cols
		surfaces.append([arr, am.surface_get_primitive_type(si), am.surface_get_material(si), am.surface_get_name(si), am.surface_get_format(si)])
	am.clear_surfaces()
	for sf in surfaces:
		am.add_surface_from_arrays(sf[1], sf[0], [], {}, sf[4] & ~Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
		am.surface_set_material(am.get_surface_count() - 1, sf[2])
		am.surface_set_name(am.get_surface_count() - 1, sf[3])
