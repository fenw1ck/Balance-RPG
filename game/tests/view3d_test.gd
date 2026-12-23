extends SceneTree
## Headless check: godot --headless --path game -s tests/view3d_test.gd
## The main game played in 3D (owner, 22 Dec 2026: "let's finish the 3D transfer"): one world, two views.
## The 3D view shows the same world as the game's rules; you move by the game's rules and the view follows;
## the 2D drawing is hidden; the Settings choice turns it off and on.
var fails: Array = []
var m: Node2D
var n := 0
var start := Vector2.ZERO


func ok(cond: bool, what: String) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	if not cond:
		fails.append(what)


func _initialize():
	m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)


func _process(_d) -> bool:
	n += 1
	if n == 3:
		m.set_view_3d(true)
		ok(m.view3d != null and m.view3d.embedded and m.view3d.world == m.world, "the 3D view shares the game's world")
		ok(not m.grounds.visible and not m.things_layer.visible, "the 2D drawing is hidden")
		start = m.player.pos
	if n > 3 and n < 40:
		m.player.step(Vector2(1, 0), 0.05)       # walking right on the screen is east on the map in 3D
		m.view3d.follow(m.player.pos, Vector2(1, 0), true, 0.05)
	if n == 40:
		ok(m.player.pos.x > start.x + 1.0, "you walk by the game's rules (%.1f tiles east)" % (m.player.pos.x - start.x))
		ok(absf(m.view3d.pos.x - m.player.pos.x) < 0.01 and absf(m.view3d.pos.z - m.player.pos.y) < 0.01, "the 3D view follows you")
		ok(m.view3d.built.has(Vector2i(0, 0)), "the waterfront is built in 3D around you")
		m.view3d.set_hour(0.5)
		var night: float = m.view3d.sun.light_energy
		m.view3d.set_hour(13.0)
		ok(night < m.view3d.sun.light_energy * 0.5, "the game's clock darkens the 3D night")
		m.set_view_3d(false)
		ok(m.view3d == null and m.grounds.visible, "Settings can turn the 2D view back on")
		print("view3d: %d failed" % fails.size())
		quit(1 if fails.size() > 0 else 0)
		return true
	return false
