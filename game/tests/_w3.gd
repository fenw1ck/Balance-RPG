extends SceneTree
var n := 0
var s
var spots := [["waterfront", Vector3(20.5, 0, 14.5)], ["inland", Vector3(12.5, 0, 32 + 16.5)], ["road", Vector3(22.5, 0, 32 * 3 + 12.5)], ["road2", Vector3(22.5, 0, 32 * 6 + 20.5)]]
var k := 0
func _initialize():
	root.size = Vector2i(1280, 720)
	Practice.mode = "world3d:waterfront"
	s = load("res://scenes/world3d.tscn").instantiate()
	root.add_child(s)
func _process(_d) -> bool:
	n += 1
	if n == 2:
		s.pos = spots[k][1]
		s.pos.y = s.ground_at(s.pos)
		s.stream()
		s.build_all()
	if n == 60:
		root.get_texture().get_image().save_png("/tmp/shots/w3_%s.png" % spots[k][0])
		k += 1
		n = 0
		if k >= spots.size():
			quit(0)
	return false
