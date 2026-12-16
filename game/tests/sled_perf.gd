extends SceneTree
## A measuring tool, not run in CI: what the Crystal run costs a frame (primitives, draw calls, fps) with each
## feature on or off.
## xvfb-run godot --rendering-driver opengl3 --path game -s tests/sled_perf.gd
var s
var n := 0
var phase := 0
var phases := ["all on", "glow off", "shadows off", "fog off"]
var acc := []
func _initialize():
	s = load("res://scenes/sled_tutorial.tscn").instantiate()
	root.add_child(s)
	root.size = Vector2i(1280, 720)
func _process(_d):
	n += 1
	if n < 40:
		return false
	var f := (n - 40) % 60
	if f == 0:
		match phases[phase]:
			"glow off": s.env.glow_enabled = false
			"shadows off": s.sun.shadow_enabled = false
			"fog off": s.env.fog_enabled = false
	if f == 59:
		var prim := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
		var draws := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		print("%-12s %8d primitives  %5d draw calls  %3d fps" % [phases[phase], prim, draws, Engine.get_frames_per_second()])
		phase += 1
		if phase >= phases.size():
			quit(0)
	return false
