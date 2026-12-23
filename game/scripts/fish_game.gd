class_name FishGame
extends Control
## Fishing, the minigame (owner, 17 Dec 2026; docs/mechanics.md).
## 1. Cast: press and hold; a meter fills (and falls back if held too long); let go at the top for a
##    perfect cast (+5 Fishing proficiency, and better water).
## 2. Wait: the bobber sits; it can dip with deeper ripples (a nibble: wait); then the bite, with haptics
##    and an exclamation mark: press to hook it. Fish shadows scatter where the line lands.
## 3. Reel: keep the line inside the moving band (hold to lift it, let go to let it fall). A green progress
##    bar fills while the line is on the band and drains when it isn't; empty, the line snaps.
## 4. The catch card: its picture and name; time stops until any button.
## The tutorial names the buttons at every step. A trap is set and checked another day (no minigame).

signal finished(result: Dictionary)

const KEYS := "[Space] / [Shift], A on a controller, or tap and hold"
var state := ""                   # charge, wait, bite, reel, card
var tool := "rod"
var tier := 0
var water := "sea"
var boat := false
var day := 0
var hour := 12.0
var where_at: Callable            # the bobber's place on screen
var held := false
var power := 0.0
var pdir := 1.0
var perfect := false
var t := 0.0
var nibble := 0.0
var shadows: Array = []           # [pos, vel, life]
var line := 0.5                   # reeling: the line's height on the bar (0 bottom .. 1 top)
var lvel := 0.0
var band := 0.5                   # the band's centre
var band_h := 0.28
var band_t := 0.0
var progress := 0.3
var result := {}
var rng := RandomNumberGenerator.new()
var hint := Label.new()
var tutorial := false


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS       # the catch card runs while time is stopped
	hint.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	hint.anchor_left = 0.5
	hint.anchor_right = 0.5
	hint.anchor_top = 1.0
	hint.anchor_bottom = 1.0
	hint.offset_left = -360
	hint.offset_right = 360
	hint.offset_top = -150
	hint.offset_bottom = -100
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_font_size_override("font_size", 18)
	hint.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.1, 0.9))
	hint.add_theme_constant_override("outline_size", 6)
	add_child(hint)
	visible = false


## Begin a cast (rod or net), or a trap's check.
func start(spot_water: String, t_tool: String, t_tier: int, d: int, h: float, on_boat: bool, at: Callable, seed := -1) -> void:
	tool = t_tool
	tier = t_tier
	water = spot_water
	day = d
	hour = h
	boat = on_boat
	where_at = at
	if seed >= 0:
		rng.seed = seed
	else:
		rng.randomize()
	result = {}
	tutorial = not Fishdex.tutorial_seen
	visible = true
	if tool == "trap":
		_land(rng.randf() < 0.85)
		return
	state = "charge"
	power = 0.0
	pdir = 1.0
	held = false
	_say("Hold to cast: %s. A meter fills; let go right at the top for a perfect cast." % KEYS if tutorial else "Hold to cast; let go at the top")


func _say(t2: String) -> void:
	hint.text = t2


# ---------- input: press and release ----------
func _press_event(e: InputEvent) -> int:     # 1 pressed, -1 released, 0 other
	if e is InputEventKey and not e.echo and e.keycode in [KEY_SPACE, KEY_SHIFT, KEY_ENTER, KEY_E]:
		return 1 if e.pressed else -1
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		return 1 if e.pressed else -1
	if e is InputEventScreenTouch:
		return 1 if e.pressed else -1
	if e is InputEventJoypadButton and e.button_index == JOY_BUTTON_A:
		return 1 if e.pressed else -1
	return 0


func _input(e: InputEvent) -> void:
	if not visible or state == "":
		return
	var k := _press_event(e)
	if state == "card":
		if k == 1 or (e is InputEventKey and e.pressed) or (e is InputEventJoypadButton and e.pressed):
			get_viewport().set_input_as_handled()
			close_card()
		return
	if k == 0:
		return
	get_viewport().set_input_as_handled()
	if k == 1:
		press()
	else:
		release()


func press() -> void:
	held = true
	match state:
		"wait":                    # too soon: the line comes in empty
			_end({"kind": "early"})
		"bite":
			hook()


func release() -> void:
	held = false
	if state == "charge" and power > 0.02:
		cast(power)


## Let go of the cast at `p` (0..1).
func cast(p: float) -> void:
	perfect = p >= 0.94
	if perfect:
		Fishdex.proficiency += Fishdex.PERFECT
	state = "wait"
	t = rng.randf_range(2.0, 5.5) * (0.7 if perfect else 1.0) * (0.75 if boat else 1.0)
	nibble = rng.randf_range(0.8, maxf(1.0, t - 0.8))
	var at: Vector2 = where_at.call()
	shadows.clear()
	for k in 4:                    # the fish scatter where the line lands
		var a := rng.randf_range(0, TAU)
		shadows.append([at + Vector2(cos(a), sin(a) * 0.5) * 10.0, Vector2(cos(a), sin(a) * 0.5) * rng.randf_range(40, 70), 1.0])
	_say(("A perfect cast! (+%d Fishing)  " % Fishdex.PERFECT if perfect else "") +
		("Now wait. The bobber may dip: that's a nibble, keep waiting. When the ! shows, press %s." % KEYS if tutorial else "Wait for the !"))


## The bite, hooked in time: on to the reel.
func hook() -> void:
	var c := Fishing.catch(water, day, hour, rng, perfect, tool, tier, boat)
	if c.is_empty():
		_end({"kind": "none"})
		return
	result = c
	if c.kind != "fish":           # trash, chests and geodes come straight up
		_land(true)
		return
	state = "reel"
	line = 0.5
	lvel = 0.0
	band = 0.5
	band_t = 0.0
	progress = 0.3
	var size: String = Fishing.info(c.name)[5]
	band_h = {"small": 0.34, "medium": 0.28, "large": 0.22, "huge": 0.17}[size] + (0.08 if tool == "net" else 0.0)
	_say("Reel it in! Hold %s to lift the line, let go to let it fall: keep it in the moving band till the green bar fills." % KEYS if tutorial else "Keep the line in the band")


func _process(delta: float) -> void:
	if not visible:
		return
	match state:
		"charge":
			if held:
				power += pdir * delta * 0.9
				if power >= 1.0:
					power = 1.0
					pdir = -1.0
				elif power <= 0.0:
					power = 0.0
					pdir = 1.0
		"wait":
			t -= delta
			nibble -= delta
			if nibble <= 0.0 and nibble > -0.5:
				pass                   # the dip shows in _draw
			if t <= 0.0:
				state = "bite"
				t = 1.0                # hook it within a second
				Input.vibrate_handheld(180)
				for j in Input.get_connected_joypads():
					Input.start_joy_vibration(j, 0.5, 0.8, 0.35)
				_say("! Press %s now!" % KEYS if tutorial else "! Press now!")
		"bite":
			t -= delta
			if t <= 0.0:
				_end({"kind": "missed"})
		"reel":
			reel_step(delta, held)
	for s in shadows:
		s[0] += s[1] * delta
		s[2] -= delta
	shadows = shadows.filter(func(s): return s[2] > 0.0)
	queue_redraw()


## One step of the reel (separate for tests): the band moves like a fish; the line rises while held.
func reel_step(delta: float, lifting: bool) -> void:
	band_t += delta
	var target := 0.5 + 0.32 * sin(band_t * 1.3) + 0.12 * sin(band_t * 3.7 + 1.0)
	band = clampf(lerpf(band, target, clampf(delta * 3.0, 0, 1)), band_h / 2, 1.0 - band_h / 2)
	lvel += (2.2 if lifting else -1.8) * delta
	lvel = clampf(lvel, -1.2, 1.2)
	line = clampf(line + lvel * delta, 0.0, 1.0)
	if line <= 0.0 or line >= 1.0:
		lvel = 0.0
	var on := absf(line - band) <= band_h / 2
	progress = clampf(progress + (0.28 if on else -0.22) * delta, 0.0, 1.0)
	if progress <= 0.0:
		_end({"kind": "snapped"})
	elif progress >= 1.0:
		_land(true)


## It's up: log it and show the card (time stops until any button).
func _land(ok: bool) -> void:
	if tool == "trap":
		result = Fishing.catch(water, day, hour, rng, false, "trap", tier) if ok else {}
		if result.is_empty():
			result = {"kind": "none"}
	if result.get("kind", "") == "fish":
		var lg := Fishdex.log_catch(result.name, result.kg)
		Ecology.take(Ecology.here, result.name)     # one fewer in the water
		result.merge(lg)
	result["perfect"] = perfect
	if result.get("kind", "") == "none":
		_end(result)
		return
	state = "card"
	Fishdex.tutorial_seen = true
	get_tree().paused = true
	_say("Press any button to go on")
	queue_redraw()


func close_card() -> void:
	get_tree().paused = false
	_end(result)


func _end(r: Dictionary) -> void:
	state = ""
	visible = false
	held = false
	if get_tree():
		get_tree().paused = false
	finished.emit(r)


# ---------- drawing ----------
func _draw() -> void:
	var vs := get_viewport_rect().size
	var at: Vector2 = where_at.call() if where_at.is_valid() else vs / 2
	for s in shadows:              # fish shadows darting away
		var a: float = clampf(s[2], 0, 1) * 0.55
		var dir: Vector2 = (s[1] as Vector2).normalized()
		draw_colored_polygon(PackedVector2Array([s[0] + dir * 10, s[0] + dir.orthogonal() * 3.5, s[0] - dir * 8, s[0] - dir.orthogonal() * 3.5]), Color(0.05, 0.08, 0.12, a))
	match state:
		"charge":
			var r := Rect2(vs.x / 2 + 60, vs.y / 2 - 110, 22, 160)
			draw_rect(r, Color(0, 0, 0, 0.55))
			draw_rect(Rect2(r.position.x, r.end.y - r.size.y * power, r.size.x, r.size.y * power), Color("f2c84b") if power < 0.94 else Color("7fe08a"))
			draw_rect(Rect2(r.position.x - 3, r.position.y + r.size.y * 0.06 - 1, r.size.x + 6, 2), Color.WHITE)   # perfect from here up
			draw_rect(r, Color.WHITE, false, 2.0)
		"wait", "bite":
			var dip := 4.0 if (state == "wait" and nibble <= 0.0 and nibble > -0.5) else (7.0 if state == "bite" else 0.0)
			var bob := at + Vector2(0, sin(Time.get_ticks_msec() / 280.0) * 1.5 + dip)
			for k in 3:                # ripples, deeper when it dips
				var rr := fmod(Time.get_ticks_msec() / 600.0 + k / 3.0, 1.0)
				draw_arc(bob + Vector2(0, 3), 6 + rr * (18 if dip > 0 else 10), 0, TAU, 24, Color(1, 1, 1, (1.0 - rr) * (0.7 if dip > 0 else 0.35)), 1.5)
			draw_circle(bob, 4.5, Color("e8403a"))
			draw_circle(bob + Vector2(0, -3), 2.5, Color.WHITE)
			if state == "bite":
				draw_string(get_theme_default_font(), bob + Vector2(-8, -16), "!", HORIZONTAL_ALIGNMENT_CENTER, -1, 40, Color("ffd24a"))
		"reel":
			var r := Rect2(vs.x / 2 + 70, vs.y / 2 - 170, 30, 260)
			draw_rect(r, Color(0.05, 0.12, 0.2, 0.75))
			var by := r.end.y - r.size.y * (band + band_h / 2)
			draw_rect(Rect2(r.position.x + 2, by, r.size.x - 4, r.size.y * band_h), Color(0.55, 0.85, 1.0, 0.55))
			var ly := r.end.y - r.size.y * line
			draw_rect(Rect2(r.position.x - 6, ly - 2, r.size.x + 12, 4), Color("ffd24a"))
			draw_rect(r, Color.WHITE, false, 2.0)
			var pr := Rect2(r.end.x + 10, r.position.y, 12, r.size.y)
			draw_rect(pr, Color(0, 0, 0, 0.5))
			draw_rect(Rect2(pr.position.x, pr.end.y - pr.size.y * progress, pr.size.x, pr.size.y * progress), Color("5fd86a"))
			draw_line(at, Vector2(r.position.x, ly), Color(1, 1, 1, 0.5), 1.0)
		"card":
			var c := Rect2(vs.x / 2 - 220, vs.y / 2 - 150, 440, 260)
			draw_rect(c, Color(0.1, 0.09, 0.16, 0.95))
			draw_rect(c, Color("ffd27a"), false, 3.0)
			var f := get_theme_default_font()
			var name: String = result.get("name", "")
			if result.get("kind", "") == "fish":
				Fishdex.draw(self, c.position + Vector2(220, 100), 180.0, name, true)
				var tag := "New species! " if result.get("new", false) else ("Record size! " if result.get("record", false) else "")
				draw_string(f, c.position + Vector2(0, 200), name, HORIZONTAL_ALIGNMENT_CENTER, 440, 26, Color("ffd27a"))
				draw_string(f, c.position + Vector2(0, 230), "%s%.2f kg   +%d Fishing" % [tag, float(result.get("kg", 0)), int(result.get("xp", 0)) + (Fishdex.PERFECT if perfect else 0)], HORIZONTAL_ALIGNMENT_CENTER, 440, 17, Color.WHITE)
			else:
				var mid := c.position + Vector2(220, 100)
				match result.get("kind", ""):
					"chest":
						draw_rect(Rect2(mid - Vector2(50, 30), Vector2(100, 60)), Color("8a5a2a"))
						draw_rect(Rect2(mid - Vector2(50, 30), Vector2(100, 18)), Color("a8743a"))
						draw_rect(Rect2(mid - Vector2(8, 16), Vector2(16, 14)), Color("e8c040"))
					"geode":
						draw_circle(mid, 44, Color("8a8478"))
						draw_circle(mid + Vector2(6, -4), 28, Color("b08ad8"))
						draw_circle(mid + Vector2(6, -4), 16, Color("e0d0ff"))
					_:
						draw_rect(Rect2(mid - Vector2(40, 20), Vector2(70, 40)), Color("5a4a3a"))
						draw_rect(Rect2(mid + Vector2(10, -45), Vector2(22, 45)), Color("5a4a3a"))
				draw_string(f, c.position + Vector2(0, 200), name, HORIZONTAL_ALIGNMENT_CENTER, 440, 26, Color("ffd27a"))
