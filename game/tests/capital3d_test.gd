extends SceneTree
## Headless check: godot --headless --path game -s tests/capital3d_test.gd
## The Capital in 3D from the owner's notes (scripts/chunk_data.gd capital(), scripts/capital3d.gd): a hill city
## in four tiers inside concentric walls up to the castle; main streets with steps at each wall, narrow lanes
## round each tier; whitewashed houses with bright doors, iron-barred windows and iron balconies; the main
## square with its arcade market, fountain and Carrie Drop; Ella Gant's mask shop; the museum and university;
## people dressed for a party.
var fails: Array = []
var w: Node3D
var n := 0


func ok(cond: bool, what: String) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	if not cond:
		fails.append(what)


func _initialize():
	var c := ChunkData.town("Capital", 3, [Vector2i(0, -1), Vector2i(-1, 0)])
	var levels := {}
	for row in c.levels:
		for l in row:
			levels[l] = true
	ok(levels.size() == 4, "four tiers up the hill (%d levels)" % levels.size())
	var kinds := {}
	for t in c.things:
		kinds[t.kind] = kinds.get(t.kind, 0) + 1
	ok(kinds.get("house", 0) >= 30, "tall houses packed between the streets (%d)" % kinds.get("house", 0))
	ok(kinds.get("wall", 0) >= 40, "walls round each tier (%d stretches)" % kinds.get("wall", 0))
	ok(c.stairs.size() >= 3, "steps where the streets climb through the walls (%d)" % c.stairs.size())
	var lanes := 0
	for row in c.tiles:
		lanes += row.count("lane")
	ok(lanes > 60, "narrow lanes round the tiers (%d tiles)" % lanes)
	Practice.mode = "world3d:town:Capital"
	w = load("res://scenes/world3d.tscn").instantiate()
	root.add_child(w)


func _process(_d) -> bool:
	n += 1
	if n < 3:
		return false
	var cc: Vector2i = w.world.towns["Capital"]
	var ch: Node = w.built.get(cc)
	ok(ch != null and ch.get_node_or_null("CapitalTown") != null, "the Capital's extras are built in 3D")
	var home: Node = null
	for k in ch.get_children():
		if String(k.name).begins_with("Capital home"):
			home = k
			break
	ok(home != null and home.get_node_or_null("Walls") != null, "a Capital home")
	var irons := 0
	if home:
		for m in home.get_children():
			if m is MeshInstance3D and (m.mesh is CylinderMesh) and m.mesh.top_radius < 0.02:
				irons += 1
	ok(irons >= 10, "iron bars and balcony railings on it (%d rods)" % irons)
	ok(ch.get_node_or_null("Ella Gant's mask shop".validate_node_name()) != null, "Ella Gant's mask shop")
	ok(ch.get_node_or_null("the museum and university".validate_node_name()) != null, "the museum and university")
	ok(ch.get_node_or_null("the castle".validate_node_name()) != null, "the castle at the top")
	ok(ch.get_node_or_null("the arcade market".validate_node_name()) != null, "the arcade market on the main square")
	ok(ch.get_node_or_null("the fountain in the main square".validate_node_name()) != null, "the fountain")
	var castle: Node3D = ch.get_node_or_null("the castle".validate_node_name())
	if castle:                                        # stand behind the castle: it steps aside, towers and all
		var cp := castle.global_position
		w.pos = cp + Vector3(0, 0, -6)
		var cam: Camera3D = w.get_viewport().get_camera_3d()
		if cam:
			cam.global_position = cp + Vector3(0, 12, 14)
			w._unblock()
			ok(not castle.visible, "the castle steps aside when it stands between the camera and you")
			w.pos = cp + Vector3(0, 0, 30)
			cam.global_position = w.pos + Vector3(0, 12, 14)
			w._unblock()
			ok(castle.visible, "and stands again once you're clear")
	var carrie: Node = w.people.get("Carrie Drop")
	ok(carrie != null and carrie.find_child("CapitalKit", true, false) != null, "Carrie Drop dressed for a party")
	print("capital3d: %d failed" % fails.size())
	quit(1 if fails.size() > 0 else 0)
	return true
