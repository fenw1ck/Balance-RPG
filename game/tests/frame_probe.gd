extends SceneTree
## Frame time at the three test spots (the waterfront, Bud's farm, the Capital gate), standing and then
## walking east and west, against the 60 fps target (docs: "Using Godot and Blender's own tools", G0).
## It needs a renderer, so run it with a window (or xvfb-run) and vsync off:
##   godot --path game --disable-vsync -s tests/frame_probe.gd
## On a software renderer the numbers are lower than on a real GPU; compare runs on the same machine.
var m
var n := 0
var spot := 0
var phase := 0   # 0 settle, 1 stand, 2 walk
var acc := {}
var t_last := 0
var spots := []
var loads := 0
var last_loaded = null
func _initialize():
	m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)
func _go(p: Vector2):
	m.player.pos = p
	m.player._place()
	m._load_around(true)
	m._on_moved()
func _reset():
	acc = {"frames": 0, "us": 0, "proc": 0.0, "draws": 0, "worst": 0, "moved_us": 0, "chunk_loads": 0}
func _process(d):
	n += 1
	var now := Time.get_ticks_usec()
	if n == 5:
		var w = m.world
		var cap: Vector2i = w.road_list[-1]
		var cd = w.get_chunk(cap)
		var pin = cd.edge_point(w.road[cap].in) if w.road[cap].has("in") else Vector2i(16, 16)
		spots = [["waterfront", Vector2(14.5, 12.5)], ["Bud's farm", Vector2(45.5, 39.5)],
			["Capital gate", Vector2(cap.x * 32 + pin.x + 0.5, cap.y * 32 + pin.y + 0.5)]]
		_go(spots[0][1]); _reset(); phase = 0; t_last = now
		return false
	if n < 5: return false
	var frame_us := now - t_last
	t_last = now
	if phase > 0 and n > 1:
		acc.frames += 1; acc.us += frame_us; acc.worst = max(acc.worst, frame_us)
		acc.proc += Performance.get_monitor(Performance.TIME_PROCESS)
		acc.draws += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		if m.loaded != last_loaded: acc.chunk_loads += 1; last_loaded = m.loaded
	if phase == 2:  # walk back and forth (east 1.2 s, west 1.2 s)
		var east: bool = (acc.frames / 25) % 2 == 0
		Input.action_release("ui_left"); Input.action_release("ui_right")
		Input.action_press("ui_right" if east else "ui_left")
	var need := 200 if phase == 0 else 150
	if acc.frames >= need or (phase == 0 and n % 200 == 0):
		if phase > 0:
			var f: float = float(acc.frames)
			print("%-13s %-8s %5.1f fps (target 60)  frame %5.1f ms (worst %5.1f)  draw calls %4d  area loads %d" % [
				spots[spot][0], ["", "standing", "walking"][phase], 1e6 * f / acc.us, acc.us / f / 1000.0, acc.worst / 1000.0,
				int(acc.draws / f), acc.chunk_loads])
		Input.action_release("ui_left"); Input.action_release("ui_right")
		phase += 1
		_reset(); last_loaded = m.loaded
		if phase == 3:
			# time the per-step work directly, 200 calls
			var t0 := Time.get_ticks_usec()
			for i in 200: m._on_moved()
			print("   one step's bookkeeping (_on_moved): %.2f ms; things in view %d; build queue %d" % [(Time.get_ticks_usec() - t0) / 200000.0, m.things.size(), m.build_queue.size()])
			spot += 1; phase = 0
			if spot == spots.size(): quit(); return false
			_go(spots[spot][1])
	return false
