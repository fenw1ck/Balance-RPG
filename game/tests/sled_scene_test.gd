extends SceneTree
## Headless check: godot --headless --path game -s tests/sled_scene_test.gd
## Crystal's dogsledding tutorial loads: eight huskies from the Art-Assets model, each with its coat
## shader and its gaits, on the trail ahead of the sled; Hike! sets the team running along the course.
var s
var n := 0
func _initialize():
	s = load("res://scenes/sled_tutorial.tscn").instantiate()
	root.add_child(s)

func _process(_d):
	n += 1
	if n == 3:   # hook up (instantly here): eight dogs out, the slipped clove hitch off the post, the hook pulled
		s.course.by_hand = false
		for i in 9:
			s.course.command("hookup_next")
		s.course.command("snow_hook")
		s.course.command("hike")
	if n < 30:
		return false
	for i in 100:   # ten seconds of the run
		s.course.step(0.1)
	s._place_all(0.1, true)
	var ok := true
	var dogs: Array = s.dogs
	if dogs.size() != 8:
		ok = false
	var coats := 0
	var gaits := 0
	var harnesses := 0
	var folds := 0
	var extras := 0
	for dg in dogs:
		var pl: AnimationPlayer = dg["player"]
		if pl and pl.has_animation("run") and pl.has_animation("trot") and pl.has_animation("walk"):
			gaits += 1
		if pl and pl.has_animation("crab") and pl.has_animation("tangle") and pl.has_animation("scoop_snow") and pl.has_animation("pose_curl") and pl.has_animation("breathe"):
			extras += 1
		folds += (dg["node"] as Node).find_children("EarFold", "", true, false).size()
		for c in (dg["node"] as Node).find_children("*", "MeshInstance3D", true, false):
			var mi := c as MeshInstance3D
			for k in mi.mesh.get_surface_count():
				var m := mi.get_surface_override_material(k)
				var base := mi.mesh.surface_get_material(k)
				if base and base.resource_name.begins_with("harness") and m != null:
					harnesses += 1
				if m is ShaderMaterial and (m as ShaderMaterial).shader.resource_path.ends_with("dog_coat.gdshader"):
					coats += 1
					break
	var lead: Vector3 = (dogs[-1]["node"] as Node3D).global_position if dogs.size() else Vector3.ZERO
	var sled: Vector3 = s.sled.global_position
	ok = ok and gaits == 8 and coats >= 8 and harnesses == 8 and folds == 2 and extras == 8 and s.course.dist > 1.0 and lead.z < sled.z - 6.0
	print("crystal: %d dogs, %d with walk/trot/run, %d with crab/tangle/scoop/curl/breathe, %d coat surfaces, %d harnesses, %d bent ears; moved %.1f m; leaders %.1f m ahead: %s" % [
		dogs.size(), gaits, extras, coats, harnesses, folds, s.course.dist, sled.z - lead.z, "PASS" if ok else "FAIL"])
	quit(0 if ok else 1)
	return true
