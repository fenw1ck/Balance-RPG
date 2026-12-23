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
	var built := houses.filter(func(t): var nd: Node = w.get_node_or_null(NodePath(String(t.name).validate_node_name())); return nd is MeshInstance3D and (nd as MeshInstance3D).mesh != null)
	ok(built.size() >= 3, "houses from the KayKit kit (%d of %d names found)" % [built.size(), houses.size()])
	var h: Dictionary = houses[0]
	ok(not w.can_walk(Vector3(h.x + 1.5, 0, h.y + 1.5)), "a house blocks you")
	ok(not w.can_walk(Vector3(16.5, 0, 1.5)), "the sea blocks you")
	ok(w.get_node_or_null("Backdrop") != null and w.get_node("Backdrop").get_child_count() > 0, "the land sides close with rock and spruce")
	ok(w.find_children("Hill*", "MeshInstance3D", false, false).size() >= 5, "hills behind")
	var mi := w.get_node("Backdrop").get_child(0) as MultiMeshInstance3D
	ok(mi and mi.multimesh.mesh.surface_get_material(0) is ShaderMaterial, "the backdrop wears the shared toon finish")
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
	ok(not w.people.has("Ida Knot"), "Ida is inland, not here")
	ok(w.people["Lee Starbeard"].find_children("*", "Skeleton3D", true, false).size() > 0, "Lee is a figure from the kit")
	var lee: Node3D = w.people["Lee Starbeard"]
	w.pos = lee.position + Vector3(1.2, 0, 0)
	ok(w.nearest_person() == "Lee Starbeard", "beside Lee, the Talk button is for him")
	var said: Array = w.talk_to("Lee Starbeard")
	ok(said.size() > 0 and w.talk.open, "talking to Lee opens the talk box (%s)" % (said[0][1] if said.size() > 0 else ""))
	var listed := false
	for g in Practice.ENTRIES:
		for e in g[1]:
			listed = listed or e[0] == "world3d:waterfront"
	ok(listed, "Practice lists it (and ?practice=world3d:waterfront opens it)")
	print("world3d: %d failed" % fails.size())
	quit(1 if fails.size() > 0 else 0)
	return true
