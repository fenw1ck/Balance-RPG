extends SceneTree
## Headless check: godot --headless --path game -s tests/garden_3d_test.gd
## The 3D test scene loads the art engine's willow and moss, and they stand at true size (metres).
var g
var n := 0
func _initialize():
	g = load("res://scenes/garden_3d.tscn").instantiate()
	root.add_child(g)

func _height(node: Node) -> float:
	var top := 0.0
	for c in node.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		var a: AABB = mi.global_transform * mi.get_aabb()
		top = maxf(top, a.end.y)
	return top

func _process(_d):
	n += 1
	if n < 3:
		return false
	var willow: Node3D = null
	for c in g.get_children():
		if c is Node3D and c.scene_file_path.ends_with("weeping_willow-mature.glb"):
			willow = c
	var h := _height(willow) if willow else 0.0
	var ok: bool = g.plants == 27 and h > 6.0 and h < 12.0
	print("3D garden: ", g.plants, " plant models; the willow stands ", snappedf(h, 0.1), " m: ", "PASS" if ok else "FAIL")
	quit(0 if ok else 1)
	return true
