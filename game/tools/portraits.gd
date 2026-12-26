extends SceneTree
## Proposed pictures of the Characters sheet's people (tools/character_looks.py makes their looks): for each, a
## full-length picture from the front, a close-up of the face and a full-length side profile, written to the folder in the PORTRAITS_OUT
## environment variable. PORTRAITS_NAMES: names separated by "|" (default: everyone).
##   xvfb-run -a godot --path game --rendering-driver opengl3 -s tools/portraits.gd

var names: Array = []
var i := -1
var f := 0
var fig: Node3D
var cam: Camera3D
var out := "/tmp/portraits"
var stage: Node3D
var turn := 0.0


func _initialize():
	root.size = Vector2i(600, 900)
	out = OS.get_environment("PORTRAITS_OUT") if OS.get_environment("PORTRAITS_OUT") != "" else out
	DirAccess.make_dir_recursive_absolute(out)
	var want := OS.get_environment("PORTRAITS_NAMES")
	names = want.split("|") if want != "" else TownDress.people().keys()
	stage = Node3D.new()
	root.add_child(stage)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("e9e4da")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 0.55
	var we := WorldEnvironment.new()
	we.environment = env
	stage.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 150, 0)
	sun.light_energy = 1.2
	stage.add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-15, -140, 0)
	fill.light_energy = 0.45
	stage.add_child(fill)
	cam = Camera3D.new()
	cam.fov = 28
	stage.add_child(cam)
	_next()


func _next() -> void:
	if fig:
		fig.queue_free()
	i += 1
	f = 0
	if i >= names.size():
		quit(0)
		return
	fig = TownDress.figure(String(names[i]))
	stage.add_child(fig)


func _process(_d) -> bool:
	if i >= names.size():
		return false
	f += 1
	if f == 2:                                               # square to the way the body faces (the idle turns a little)
		turn = Vector3(0, 0, -1).signed_angle_to(_facing(), Vector3.UP)
		cam.position = Vector3(0, 0.98, 0) + Vector3(0, 0, -4.3).rotated(Vector3.UP, turn)
		cam.look_at(Vector3(0, 0.95, 0))
	if f == 5:
		root.get_texture().get_image().save_png("%s/%s_full.png" % [out, String(names[i]).validate_filename()])
		cam.position = Vector3(0, 1.68, 0) + Vector3(-0.35, 0, -1.05).rotated(Vector3.UP, turn)
		cam.look_at(Vector3(0, 1.6, 0))
	if f == 8:
		root.get_texture().get_image().save_png("%s/%s_face.png" % [out, String(names[i]).validate_filename()])
		# the side profile, full length (owner, 26 Dec 2026), square to the way the face looks (the idle turns a little)
		cam.position = Vector3(0, 0.98, 0) + Vector3(4.3, 0, 0).rotated(Vector3.UP, turn)
		cam.look_at(Vector3(0, 0.95, 0))
	if f == 11:
		root.get_texture().get_image().save_png("%s/%s_profile.png" % [out, String(names[i]).validate_filename()])
		if OS.get_environment("PORTRAITS_EXTRA") == "":
			_next()
			return false
		cam.position = Vector3(0.55, 0.45, -1.7)                 # checks: the feet, the back, the side
		cam.look_at(Vector3(0, 0.08, 0))
	if f == 14:
		root.get_texture().get_image().save_png("%s/%s_feet.png" % [out, String(names[i]).validate_filename()])
		cam.position = Vector3(0.6, 1.75, 1.6)
		cam.look_at(Vector3(0, 1.35, 0))
	if f == 17:
		root.get_texture().get_image().save_png("%s/%s_back.png" % [out, String(names[i]).validate_filename()])
		cam.position = Vector3(-1.9, 1.45, -0.3)
		cam.look_at(Vector3(0, 1.3, 0))
	if f == 20:
		root.get_texture().get_image().save_png("%s/%s_side.png" % [out, String(names[i]).validate_filename()])
		_next()
	return false


## Which way the body faces, flat: the idle's turn of the hips (and chest) from the bind pose.
func _facing() -> Vector3:
	var skel := fig.find_child("Skeleton3D", true, false) as Skeleton3D
	if skel == null:
		return Vector3(0, 0, -1)
	var acc := Vector3.ZERO
	for b in skel.get_bone_count():
		var n := skel.get_bone_name(b).to_lower()
		if n in ["pelvis", "spine_01", "spine_02", "spine_03"]:
			var delta := skel.get_bone_global_pose(b).basis * skel.get_bone_global_rest(b).basis.inverse()
			acc += skel.global_transform.basis * (delta * Vector3(0, 0, 1))
	var d := Vector3(acc.x, 0, acc.z)
	return d.normalized() if d.length() > 0.01 else Vector3(0, 0, -1)
