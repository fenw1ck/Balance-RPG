extends SceneTree
## Headless check: godot --headless --path game -s tests/world3d_test.gd
## The main world in 3D, first step (owner, 22 Dec 2026): Good Road's waterfront chunk built from the free
## kits; its houses stand where the 2D chunk puts them and block you; the sea blocks you; the land sides
## close with a backdrop; you walk; Practice opens it.
var fails: Array = []
var w: Node3D
var n := 0


func ok(cond: bool, what: String) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	if not cond:
		fails.append(what)


func _initialize():
	Practice.mode = "world3d:waterfront"
	w = load("res://scenes/world3d.tscn").instantiate()
	root.add_child(w)


func _process(_d):
	n += 1
	if n < 3:
		return false
	var c: ChunkData = w.chunk
	ok(c.piece == "Good Road waterfront", "the waterfront chunk, from the same data as the 2D world")
	var houses := c.things.filter(func(t): return t.kind == "house")
	var ch0: Node = w.built[Vector2i(0, 0)]
	var built := houses.filter(func(t): var nd: Node = ch0.get_node_or_null(NodePath(String(t.name).validate_node_name())); return nd != null and nd.get_node_or_null("Walls") != null)
	ok(built.size() >= 3, "Good Road's own homes and net sheds (GoodRoad3D; %d of %d names found)" % [built.size(), houses.size()])
	var h: Dictionary = houses[2]                    # the grocery, at ground level
	w.pos = Vector3(h.x - 0.5, 0, h.y + 1.5)
	ok(not w.can_walk(Vector3(h.x + 0.5, 0, h.y + 1.5)), "a house blocks you")
	w.pos = Vector3(16.5, 0, 9.5)
	var shore: Vector3 = w.pos
	while w.world.kind(int(shore.x), int(shore.z) - 1) != "sea" and shore.z > 1:
		shore.z -= 1.0
	w.pos = shore
	ok(not w.can_walk(shore + Vector3(0, 0, -1)), "the sea blocks you")
	var woods: Array = w.built[Vector2i(1, 0)].find_children("Forest", "MultiMeshInstance3D", true, false)
	ok(woods.size() > 0, "beside Good Road the land is wooded: the view closes (%d stands)" % woods.size())
	ok((woods[0] as MultiMeshInstance3D).multimesh.mesh.surface_get_material(0) is ShaderMaterial, "the woods wear the shared toon finish")
	ok(w.built[Vector2i(0, 0)].find_children("Forest", "", true, false).is_empty(), "Good Road itself stays open")
	var edge := Node3D.new()
	w.add_child(edge)
	w._edges(edge, Vector2i(w.world.west, 5))
	ok(edge.find_children("Backdrop", "", true, false).size() > 0 and edge.find_children("Hill*", "", true, false).size() > 0, "at the world's edge a wall of rock, spruce and hills")
	edge.queue_free()
	w.pos = Vector3(20.5, 0, 14.5)
	var start: Vector3 = w.pos
	for i in 30:
		w.walk(Vector2(0, 1), 0.05)
	ok(w.pos.distance_to(start) > 2.0, "you walk (%.1f m)" % w.pos.distance_to(start))
	ok(w.street != null and w.street.follow_target == w.me, "Phantom Camera: the street shot follows you")
	w.pos = Vector3(18.5, 0, 5.5)
	w._place(false, 0.1)
	ok(w.on_pier() and w.reveal.priority > w.street.priority, "on the pier the sea shot takes over (the chosen reveal)")
	w.pos = Vector3(20.5, 0, 14.5)
	w._place(false, 0.1)
	ok(w.reveal.priority < w.street.priority, "back in town, the street shot")
	# the people, where the story has them (Quests.where), as figures, and talking
	ok(w.people.has("Lee Starbeard") and w.people.has("Bon Chance"), "Lee and Bon on the waterfront (%s)" % ", ".join(w.people.keys()))
	ok(w.people.has("Ida Knot") and w.people["Ida Knot"].get_parent().name == "Chunk_0_1", "Ida stands inland, by her smithy (the next chunk south)")
	ok(w.people["Lee Starbeard"].find_children("*", "Skeleton3D", true, false).size() > 0, "Lee is a figure from the kit")
	var lee: Node3D = w.people["Lee Starbeard"]
	w.pos = lee.global_position + Vector3(1.2, 0, 0)
	ok(w.nearest_person() == "Lee Starbeard", "beside Lee, the Talk button is for him")
	var said: Array = w.talk_to("Lee Starbeard")
	ok(said.size() > 0 and w.talk.open, "talking to Lee opens the talk box (%s)" % (said[0][1] if said.size() > 0 else ""))
	# the whole world, a chunk at a time: walk down the road and the next chunks are built
	w.pos = Vector3(ChunkData.PATH_X + 0.5, 0, 2 * ChunkData.N + 16.5)
	w.stream()
	w.build_all()
	ok(w.built.has(Vector2i(0, 3)) and not w.built.has(Vector2i(0, 0)), "down the road the chunks follow you (%s)" % w.chunk.piece)
	var listed := false
	for g in Practice.ENTRIES:
		for e in g[1]:
			listed = listed or e[0] == "world3d:waterfront"
	ok(listed, "Practice lists it (and ?practice=world3d:waterfront opens it)")
	print("world3d: %d failed" % fails.size())
	quit(1 if fails.size() > 0 else 0)
	return true
