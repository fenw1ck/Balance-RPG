extends SceneTree
## Headless check: godot --headless --path game -s tests/views_test.gd
## Blocking the long view (owner, 22 Dec 2026): the sled trail has spurs of rock and spruce from alternate
## walls that stop short of the trail; Ken's yard and the station close behind a backdrop; the trees and
## rocks are the free packs in the shared toon finish.
var fails: Array = []
var scenes := []
var n := 0


func ok(cond: bool, what: String) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	if not cond:
		fails.append(what)


func _initialize():
	for p in ["res://scenes/sled_tutorial.tscn", "res://scenes/ken_yard.tscn", "res://scenes/station.tscn"]:
		var s: Node = load(p).instantiate()
		root.add_child(s)
		scenes.append(s)


func _toon(mmi: MultiMeshInstance3D) -> bool:
	var m := mmi.multimesh.mesh
	return m.get_surface_count() > 0 and m.surface_get_material(0) is ShaderMaterial


func _process(_d):
	n += 1
	if n < 3:
		return false
	var sled: Node = scenes[0]
	var spurs: Array = sled.spurs
	ok(spurs.size() >= 4, "the trail: %d spurs" % spurs.size())
	ok(spurs.all(func(s): return float(s["reach"]) > 8.0), "each spur comes well in from its wall")
	var sides := spurs.map(func(s): return s["side"])
	ok(sides.count(1.0) > 0 and sides.count(-1.0) > 0, "from both walls, in turn")
	var rocks := sled.find_children("Spur", "MultiMeshInstance3D", false, false)
	ok(not rocks.is_empty() and rocks.all(func(r): return _toon(r)), "spurs in the shared toon finish")
	var clear := true
	for sp in spurs:
		for blk in sp["rocks"]:
			var c: Vector3 = blk[0]
			if sled._near_trail(Vector3(c.x, 0, c.z), float(blk[1]) + 2.5):
				clear = false
				print("  near: ", c)
	ok(clear, "no spur rock on the trail (each block, its width and 2.5 m more)")
	for k in [1, 2]:
		var b: Node = scenes[k].get_node_or_null("Backdrop")
		ok(b != null and b.get_child_count() > 0 and b.get_children().all(func(c): return _toon(c)), "%s: a backdrop closes the view" % scenes[k].name)
	print("views: %d failed" % fails.size())
	quit(1 if fails.size() > 0 else 0)
	return true
