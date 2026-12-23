extends SceneTree
## Headless check: godot --headless --path game -s tests/ruby3d_test.gd
## Ruby in 3D from the owner's notes (22 Dec 2026; scripts/ruby3d.gd): the cone's rim (gravel flank outside, stone
## inside), taller levels so the lanes are steep, homes cut into the rock on three heights, glowing lava tubes
## (three open, three boarded), stalagmites, the mine's head, bioluminescence; Philip in Ruby's work clothes.
var fails: Array = []
var w: Node3D
var n := 0


func ok(cond: bool, what: String) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	if not cond:
		fails.append(what)


func _initialize():
	Practice.mode = "world3d:town:Ruby"
	w = load("res://scenes/world3d.tscn").instantiate()
	root.add_child(w)


func _process(_d) -> bool:
	n += 1
	if n < 3:
		return false
	var c: Vector2i = w.world.towns["Ruby"]
	var ch: Node = w.built.get(c)
	ok(ch != null and ch.get_node_or_null("RubyCone") != null, "Ruby's cone is built in 3D")
	var cone: Node = ch.get_node("RubyCone")
	ok(cone.get_node("Rim").get_child_count() > 50, "the rim stands round the top ledge")
	ok(cone.get_node_or_null("GravelFlank") != null, "gravel on the cone's flank outside")
	var gx := c.x * ChunkData.N
	var gy := c.y * ChunkData.N
	ok(is_equal_approx(w.level_scale(gx + 16, gy + 16), Ruby3D.SCALE) and is_equal_approx(w.level_scale(gx - 5, gy), 1.0), "Ruby's levels are taller in 3D, only in Ruby")
	var cd: ChunkData = w.world.get_chunk(c)
	var tops := {}
	for t in cd.things:
		if t.kind == "house" and t.has("face"):
			tops[int(t.level)] = w.height(gx + t.x, gy + t.y)
	ok(tops.size() == 3 and tops.get(3, 0.0) > 5.0, "homes on three heights, the top ledge over 5 m up (%s)" % str(tops))
	var homes := 0
	for k in ch.get_children():
		if String(k.name).begins_with("Ruby home"):
			homes += 1
	ok(homes >= 6, "homes cut into the rock faces (%d)" % homes)
	var open := ch.find_children("*open to everyone*", "", false, false)
	var boarded := ch.find_children("*boarded*", "", false, false)
	ok(open.size() == 3 and boarded.size() == 3, "three lava tubes open, three boarded")
	ok(ch.find_child("the old mine", false, false) != null and ch.find_child("the old mine", false, false).get_node_or_null("MineHead") == null or ch.find_children("MineHead", "", true, false).size() == 1, "the mine's head stands over the shaft")
	ok(ch.find_children("Glow*", "", true, false).size() >= 10, "bioluminescence in the rock")
	ok(ch.find_children("stalagmite*", "", false, false).size() >= 8, "stalagmites make little sections")
	var ph: Node = w.people.get("Philip Tank")
	ok(ph != null and ph.find_child("RubyKit", true, false) != null, "Philip wears Ruby's work clothes")
	print("ruby3d: %d failed" % fails.size())
	quit(1 if fails.size() > 0 else 0)
	return true
