extends SceneTree
## Where the frame goes in the 3D scenes (G0 for Crystal and the north; not part of CI): draw calls, objects,
## primitives, script and physics time, and the frame time on this machine, for each scene at a few spots.
## xvfb-run -a godot --path game --rendering-driver opengl3 --resolution 1280x720 -s tests/frame_probe_3d.gd
const SCENES := ["res://scenes/sled_tutorial.tscn", "res://scenes/ken_yard.tscn", "res://scenes/station.tscn", "res://scenes/vista.tscn"]
var k := -1
var s: Node
var f := 0
var acc := {}


func _initialize():
	root.size = Vector2i(1280, 720)
	_next()


func _next() -> void:
	if s:
		s.queue_free()
	k += 1
	f = 0
	acc = {"ms": 0.0, "proc": 0.0, "phys": 0.0, "n": 0}
	if k >= SCENES.size():
		quit(0)
		return
	if not ResourceLoader.exists(SCENES[k]):
		_next()
		return
	s = load(SCENES[k]).instantiate()
	root.add_child(s)


func _process(dt):
	if k >= SCENES.size():
		return true
	f += 1
	if f > 30 and f <= 90:
		acc.ms += dt * 1000.0
		acc.proc += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		acc.phys += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
		acc.n += 1
	if f == 90:
		var rs := RenderingServer
		print("%s: frame %.1f ms (%.0f fps here), scripts %.1f ms, physics %.1f ms, draw calls %d, objects %d, primitives %d, nodes %d" % [
			SCENES[k].get_file(), acc.ms / acc.n, 1000.0 * acc.n / acc.ms, acc.proc / acc.n, acc.phys / acc.n,
			rs.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			rs.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME),
			rs.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
			Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])
		_next()
	return false
