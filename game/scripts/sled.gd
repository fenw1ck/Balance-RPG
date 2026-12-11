extends CanvasLayer
class_name Sled
## The dog sled run (owner, 10 Dec 2026; docs/summer-passage.md): Ken Nell's training courses at Crystal
## and the summer passage crossing share it. Seen from above, the trail runs up the screen. Stopping is
## the problem, so reading the branchings ahead is everything: at a fork the trail splits into two or
## three, and each shows what is on it before you reach it. Choose with haw (left) and gee (right):
##   clear: nothing;  rocks or a downed tree: a full stop until you clear it;  a low tree: flip the sled
##   on its side at the right moment, or the sled is damaged and the team stops;  uphill: slower;
##   downhill: faster (brake on the studded mat, whoa, or it's a mistime);  turns: call gee or haw in time.
## Three mistimes and you fall off and sprint to catch the sled. To sprint, run behind the sled ("Let's
## go!"). In the crossing: the whiteout (you can see little ahead), the cold draining your HP (clothes cut
## it), meals restoring it (10 times their energy; the arctic recipes 600), dogs' booties and HP, injured
## dogs riding in the sled, fewer than 4 pulling and you pull too; avalanches; crevasses (bridged by the
## gate's lumber); and then the ice wall to climb. Cleared obstacles stay cleared for the next try, and the
## sections already passed are faster: the way is known and the snow is packed.

signal finished(result: Dictionary)

const PX := 7.0            # pixels a metre
const SECTION := 40.0      # metres a section
const MISTIMES_TO_FALL := 3
const FALL_HP := 40        # the sprint to catch up (owner set 1.5; proposed 40 against 8000)
const FLIP_WINDOW := 4.0   # metres before a low tree when a flip counts
const TURN_WINDOW := 0.5   # the first half of a turn: call it
const ROCK_STROKES := 4
const DIG_STROKES := 8

## Ken's courses, in order (owner): a flat loop, then turns, hills, downed trees, snow or rocks, and last
## the sled flip under a low tree. Each section: [kind] or a fork [[kind, kind(, kind)]].
const COURSES := [
	{"name": "The flat loop", "sections": [["clear"], [["clear", "clear"]], ["clear"], [["clear", "clear", "clear"]], ["clear"], ["clear"]]},
	{"name": "Turns", "sections": [["clear"], ["turnL"], ["clear"], ["turnR"], [["turnL", "clear"]], ["turnR"], ["clear"], ["turnL"]]},
	{"name": "Hills", "sections": [["clear"], [["uphill", "clear"]], ["downhill"], [["downhill", "uphill", "clear"]], ["uphill"], ["downhill"], ["clear"]]},
	{"name": "Downed trees", "sections": [["clear"], [["tree", "clear"]], ["logL"], ["turnR"], [["clear", "tree"]], ["logR"], ["tree"], [["tree", "uphill", "clear"]], ["logL"], ["clear"]]},
	{"name": "Snow or rocks", "sections": [["clear"], [["rocks", "snow"]], ["turnL"], [["snow", "clear", "rocks"]], ["downhill"], [["rocks", "uphill"]], ["clear"]]},
	{"name": "The sled flip", "sections": [["clear"], ["lowtree"], ["clear"], [["lowtree", "rocks"]], ["turnR"], ["lowtree"], [["clear", "lowtree", "uphill"]], ["clear"]]},
]

## The crossing: long, in a whiteout, every kind of trouble, crevasses where only a bridge will do, an
## avalanche that comes down on its own clock, then the ice wall.
static func crossing() -> Dictionary:
	var s: Array = []
	var r := RandomNumberGenerator.new()
	r.seed = 1914
	var kinds := ["clear", "rocks", "lowtree", "uphill", "downhill", "snow", "tree", "logL", "logR", "turnL", "turnR"]
	for i in 90:
		if i % 15 == 7:
			s.append([["crevasse", "maze"]])  # a crevasse: the bridge, or the long way through the maze
		elif i == 52:
			s.append(["avalanche"])
		elif i % 3 == 1:
			var n := r.randi_range(2, 3)
			var opts: Array = []
			for k in n:
				opts.append(kinds[r.randi_range(0, kinds.size() - 1)] if k > 0 else "clear")
			opts.shuffle()
			s.append([opts])
		else:
			s.append([kinds[r.randi_range(0, 6)] if r.randf() < 0.5 else "clear"])
	return {"name": "The summer passage", "sections": s, "whiteout": true, "climb": 60}


var course: Dictionary
var crossing_run := false
var secs: Array = []           # [{opts: [kind...]}]
var s := 0.0                   # metres along
var v := 0.0                   # metres a second
var lane := 0                  # the branch chosen for the next fork (and held through it)
var locked := -1               # the section whose lane is locked
var state := "ready"           # ready, run, stopped, fallen, climb, done, failed
var mistimes := 0
var falls := 0
var catch_up := 0.0
var strokes := 0
var stop_kind := ""
var called := {}               # sections whose turn was called
var flipped := {}              # sections whose low tree was flipped
var braked := false
var dodge := 0                 # swerving within the trail: -1 left, 0 middle, 1 right (owner: partial logs)
var sprint := false
var cleared := {}              # "section" -> true: obstacles cleared (kept for the next try)
var known := 0                 # sections passed on an earlier try: packed snow, faster
var hp := 0.0                  # the runner's HP in the crossing
var cold := 1.0                # cold drain factor after clothes
var drain := 0.0               # HP a second
var dogs: Array = []           # [{name, hp, booties (HP left in booties), riding}]
var sled_hp := 100.0
var wax := false
var food: Array = []           # [[item, hp]] for eating
var t := 0.0
var avalanche_at := 0.0        # seconds: when the avalanche comes down
var avalanche_done := false
var climb_h := 0.0
var climb_stam := 100.0
var calve_col := -1
var calve_t := 0.0
var climb_col := 1
var last_axe := ""
var log_lines: Array = []
var bagged := false            # a dog had to ride (achievements)
var started_with := 0

var root := Control.new()
var view := Control.new()
var info := Label.new()
var msg := Label.new()
var buttons := HBoxContainer.new()


func _ready() -> void:
	layer = 12
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	view.set_anchors_preset(Control.PRESET_FULL_RECT)
	view.draw.connect(_draw_view)
	root.add_child(view)
	info.position = Vector2(16, 12)
	info.add_theme_font_size_override("font_size", 15)
	root.add_child(info)
	msg.position = Vector2(16, 64)
	msg.add_theme_font_size_override("font_size", 18)
	msg.add_theme_color_override("font_color", Color("ffe2a0"))
	root.add_child(msg)
	buttons.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	buttons.position = Vector2(12, -64)
	buttons.add_theme_constant_override("separation", 6)
	root.add_child(buttons)
	for b in [["Haw ◂", "haw"], ["Whoa", "whoa"], ["Let's go!", "go"], ["Gee ▸", "gee"], ["Flip", "flip"], ["Clear", "clear"], ["Eat", "eat"], ["Booties", "booties"], ["Repair", "repair"], ["Give up", "quit"]]:
		var bt := Button.new()
		bt.text = b[0]
		bt.custom_minimum_size = Vector2(88, 48)
		bt.focus_mode = Control.FOCUS_NONE
		var cmd: String = b[1]
		bt.button_down.connect(func(): command(cmd, true))
		bt.button_up.connect(func(): command(cmd, false))
		buttons.add_child(bt)
	root.visible = false


## Start a run. team: [{name, hp}]; opts: crossing settings (hp, cold, food, booties, sled_hp, wax, cleared, known).
func start(c: Dictionary, team: Array, opts := {}) -> void:
	course = c
	crossing_run = c.get("whiteout", false)
	secs = []
	for sec in c.sections:
		secs.append({"opts": sec[0] if sec[0] is Array else [sec[0]]})
	s = 0.0
	v = 0.0
	lane = 0
	locked = -1
	state = "ready"
	mistimes = 0
	falls = 0
	called = {}
	flipped = {}
	t = 0.0
	cleared = opts.get("cleared", {}).duplicate()
	known = int(opts.get("known", 0))
	hp = float(opts.get("hp", 8000.0))
	cold = float(opts.get("cold", 1.0))
	food = opts.get("food", []).duplicate(true)
	sled_hp = float(opts.get("sled_hp", 100.0))
	wax = opts.get("wax", false)
	var boot: int = int(opts.get("booties", 0))
	dogs = []
	for d in team:
		var paws := mini(4, boot)
		boot -= paws
		dogs.append({"name": d.name, "hp": float(d.hp), "max": float(d.hp), "booties": paws * 50.0, "riding": false})
	spare_booties = boot
	started_with = dogs.size()
	bagged = false
	# about 8000 HP over the expected run time at normal speed (owner: 8000 to get through, bare)
	drain = 8000.0 / (secs.size() * SECTION / 7.0) * cold if crossing_run else 0.0
	avalanche_at = (52 * SECTION) / 7.6  # it comes down at the time a good team at full speed would pass
	avalanche_done = cleared.has("avalanche")
	climb_h = 0.0
	climb_stam = 100.0
	log_lines = []
	root.visible = true
	_say("%s. %d dogs. Read the trail ahead; haw ◂ and gee ▸ choose the branch. Let's go! to start." % [course.name, dogs.size()])


var spare_booties := 0


func _say(t2: String) -> void:
	msg.text = t2


func pulling() -> Array:
	return dogs.filter(func(d): return not d.riding)


func section_at(x: float) -> int:
	return int(x / SECTION)


func kind_at(i: int, ln: int) -> String:
	if i < 0 or i >= secs.size():
		return "clear"
	var o: Array = secs[i].opts
	var k: String = o[clampi(ln, 0, o.size() - 1)]
	if cleared.has("%d:%d" % [i, ln]) and (k == "rocks" or k == "tree" or k == "avalanche"):
		return "clear"
	return k


func command(c: String, down: bool) -> void:
	if not root.visible:
		return
	match c:
		"whoa":
			braked = down
		"go":
			if not down:
				sprint = false
				return
			if state == "ready" or state == "stopped":
				if state == "stopped" and (stop_kind == "rocks" or stop_kind == "tree" or stop_kind == "avalanche"):
					_say("Clear the way first (Clear)")
					return
				state = "run"
				v = maxf(v, 2.0)
				_say("Let's go!")
			elif state == "climb":
				pass
			else:
				sprint = true
		"haw", "gee":
			if not down:
				return
			if state == "climb":
				_axe(c)
				return
			var i := section_at(s)
			var k := kind_at(i, _lane_for(i))
			if k == "turnL" or k == "turnR":  # calling the turn
				var want := "haw" if k == "turnL" else "gee"
				var inside := fmod(s, SECTION) / SECTION
				if not called.has(i):
					if c == want and inside <= TURN_WINDOW:
						called[i] = true
						_say(("Haw!" if c == "haw" else "Gee!") + " The team takes the turn.")
					else:
						called[i] = false
						_mistime("the wrong call on a turn")
				return
			var next := _next_fork(i)
			if next < 0 or (next > i + 1 and _log_ahead(i)):  # no fork coming: swerve within the trail
				dodge = clampi(dodge + (-1 if c == "haw" else 1), -1, 1)
				_say("Swerving %s" % ["left", "to the middle", "right"][dodge + 1])
				return
			if next >= 0:
				var n: int = secs[next].opts.size()
				lane = clampi(lane + (-1 if c == "haw" else 1), 0, n - 1)
				_say("%s: taking the %s branch" % ["Haw" if c == "haw" else "Gee", ["left", "middle", "right"][lane] if n == 3 else ["left", "right"][lane]])
		"flip":
			if not down:
				return
			var i := section_at(s)
			for j in [i, i + 1]:
				if kind_at(j, _lane_for(j)) == "lowtree":
					var at: float = (float(j) + 0.6) * SECTION
					if at - s >= 0.0 and at - s <= FLIP_WINDOW:
						flipped[j] = true
						_say("Over on its side, under the branches!")
						return
			_mistime("a flip with nothing to flip under")
		"clear":
			if not down or state != "stopped":
				return
			if stop_kind == "avalanche" and not crossing_dig_ok:
				_say("Buried. You need a Cutter's skill (Edges) to dig the sled out.")
				return
			strokes += 1
			var need := DIG_STROKES if stop_kind == "avalanche" else ROCK_STROKES
			_say("Clearing... %d of %d" % [strokes, need])
			if strokes >= need:
				var i := section_at(s)
				cleared["%d:%d" % [i, _lane_for(i)]] = true
				if stop_kind == "avalanche":
					cleared["avalanche"] = true
				stop_kind = ""
				strokes = 0
				_say("Clear. Let's go!")
		"eat":
			if down:
				_eat()
		"booties":
			if down:
				_rebootie()
		"repair":
			if down and (state == "stopped" or v < 0.5):
				if can_repair:
					sled_hp = minf(100.0, sled_hp + 25.0)
					_say("You lash and patch the sled (%d of 100)" % int(sled_hp))
				else:
					_say("Repairs need a Tinker's hand (Mending and stitching)")
		"quit":
			if down:
				_end(false, "You turn back.")


var crossing_dig_ok := false
var can_repair := false


func _lane_for(i: int) -> int:
	if i < 0 or i >= secs.size():
		return 0
	return clampi(lane, 0, secs[i].opts.size() - 1) if secs[i].opts.size() > 1 else 0


func _log_ahead(i: int) -> bool:
	for j in [i, i + 1]:
		var k := kind_at(j, _lane_for(j))
		if k == "logL" or k == "logR":
			return true
	return false


func _next_fork(i: int) -> int:
	for j in range(i + (0 if fmod(s, SECTION) < 1.0 else 1), mini(i + 4, secs.size())):
		if secs[j].opts.size() > 1:
			return j
	return -1


func _mistime(why: String) -> void:
	mistimes += 1
	if mistimes >= MISTIMES_TO_FALL:
		mistimes = 0
		falls += 1
		state = "fallen"
		catch_up = 12.0
		if crossing_run:
			hp -= FALL_HP
		_say("Off the runners (%s). Sprint to catch the sled! (Let's go!)" % why)
	else:
		_say("Mistimed: %s (%d of %d)" % [why, mistimes, MISTIMES_TO_FALL])


func _eat() -> void:
	if not crossing_run or food.is_empty():
		_say("Nothing to eat" if crossing_run else "No need to eat on a training run")
		return
	food.sort_custom(func(a, b): return a[1] > b[1])
	var f: Array = food.pop_front()
	hp = minf(8000.0, hp + float(f[1]))
	log_lines.append("ate " + String(f[0]))
	_say("You eat %s: +%d HP" % [String(f[0]).to_lower(), int(f[1])])


func _rebootie() -> void:
	if v > 0.5:
		_say("Stop first (whoa) to change booties")
		return
	var n := 0
	for d in dogs:
		while d.booties < 200.0 and spare_booties > 0:
			spare_booties -= 1
			d.booties = minf(200.0, d.booties + 50.0)
			n += 1
	_say(("New booties on: %d" % n) if n > 0 else "No spare booties")


func _process(delta: float) -> void:
	if not root.visible:
		return
	t += delta
	if state == "climb":
		_climb_tick(delta)
		_refresh()
		return
	if state == "run" or state == "fallen":
		_run_tick(delta)
	if crossing_run and state != "done" and state != "failed":
		hp -= drain * delta * (1.4 if state == "fallen" else 1.0)
		if hp <= 0.0:
			_end(false, "The cold took everything. You turn back while you still can.")
	_refresh()


func _speed_target(k: String) -> float:
	var pull := pulling()
	var n := pull.size()
	var base := 2.6 + 0.65 * n
	for d in pull:
		if d.hp <= 30.0:
			base -= 0.4  # limping
	var riding := dogs.size() - n
	base -= 0.35 * riding
	if n < 4:
		base *= 0.5  # you pull too (owner): half speed
	base *= 0.5 + 0.5 * sled_hp / 100.0
	if wax:
		base *= 1.1
	if section_at(s) < known:
		base *= 1.2  # the way is known, the snow is packed
	match k:
		"uphill":
			base *= 0.55
		"downhill":
			base *= 1.5
		"snow":
			base *= 0.6
		"maze":
			base *= 0.45
	if sprint:
		base += 1.5
	if braked:
		base = minf(base, 2.0)
	return maxf(0.6, base)


func _run_tick(delta: float) -> void:
	var i := section_at(s)
	if i >= secs.size():
		if course.has("climb"):
			state = "climb"
			_say("The ice wall. Swing the axes in turn: haw (left axe), gee (right axe). Watch for calving ice above.")
		else:
			_end(true, "Course run!")
		return
	# lock the lane as a fork is entered
	if secs[i].opts.size() > 1 and locked != i:
		locked = i
		lane = clampi(lane, 0, secs[i].opts.size() - 1)
	var k := kind_at(i, _lane_for(i))
	var target := _speed_target(k)
	v = move_toward(v, target, 3.0 * delta)
	if state == "fallen":  # the team runs on; you sprint after it
		catch_up -= delta * (2.5 if sprint else 0.6)
		if crossing_run and sprint:
			hp -= 2.0 * delta
		if catch_up <= 0.0:
			state = "run"
			_say("Back on the runners.")
	var before := s
	s += v * delta
	var inside := fmod(s, SECTION) / SECTION
	# obstacles at 60% of a section
	var mark := (i + 0.6) * SECTION
	if before < mark and s >= mark:
		match k:
			"rocks", "tree":
				s = mark - 0.1
				v = 0.0
				state = "stopped"
				stop_kind = k
				strokes = 0
				_say(("Rocks across the trail" if k == "rocks" else "A downed tree across the trail") + ": a full stop. Clear it (Clear).")
			"logL", "logR":  # a log across part of the trail: swerve to the open side or stop
				var open_side := 1 if k == "logL" else -1
				if dodge != open_side:
					s = mark - 0.1
					v = 0.0
					state = "stopped"
					stop_kind = "tree"
					strokes = 0
					_say("The log blocks your side: a full stop. Clear it (Clear), or swerve next time.")
				else:
					_say("Swerved past the log.")
				dodge = 0
			"lowtree":
				if not flipped.has(i):
					sled_hp -= 25.0
					v = 0.0
					s = mark + 0.2
					state = "stopped"
					stop_kind = "lowtree"
					_hurt_dog(25.0)
					_say("The low tree catches the sled! Damaged; the team stops. Let's go! when ready.")
			"crevasse":
				if not bridged:
					s = mark - 0.1
					v = 0.0
					state = "stopped"
					stop_kind = "crevasse"
					_say("A crevasse, and no bridge. Back up: the only way is the maze (haw/gee before the fork).")
					s = i * SECTION - 1.0
					lane = 1
			"avalanche":
				if t >= avalanche_at and not avalanche_done:
					s = mark - 0.1
					v = 0.0
					state = "stopped"
					stop_kind = "avalanche"
					strokes = 0
					_say("The avalanche came down ahead of you. Dig the sled out (Clear).")
	if k == "downhill" and not braked and v > 8.5 and inside > 0.8 and not called.has(-i - 1):
		called[-i - 1] = true
		_mistime("too fast down the hill (brake: whoa)")
	if (k == "turnL" or k == "turnR") and inside > TURN_WINDOW and not called.has(i):
		called[i] = false
		_mistime("a turn not called")
	if t >= avalanche_at and not avalanche_done and crossing_run and section_at(s) > 52:
		avalanche_done = true  # you were past it when it came down
	# dogs: booties wear first, then paws
	if crossing_run:
		var rough := 2.0 if k == "rocks" or k == "snow" or k == "maze" else 1.0
		for d in pulling():
			var wear := 0.9 * rough * delta * v / 7.0
			if d.booties > 0.0:
				d.booties = maxf(0.0, d.booties - wear * 2.0)
			else:
				d.hp -= wear
			if d.hp <= 30.0 and not d.riding:
				d.riding = true
				bagged = true
				_say("%s is limping, tongue out, tail tucked: into the sled bag with her." % d.name)
		if pulling().is_empty():
			_end(false, "No dogs left pulling.")


var bridged := false


func _hurt_dog(n: float) -> void:
	var p := pulling()
	if p.is_empty():
		return
	var d: Dictionary = p[int(t * 7.0) % p.size()]
	d.hp -= n
	if d.hp <= 30.0 and not d.riding:
		d.riding = true
		bagged = true


func _axe(c: String) -> void:
	if c == last_axe:
		climb_stam -= 12.0
		_say("Same axe twice: you slip a little")
		climb_h = maxf(0.0, climb_h - 0.5)
		return
	last_axe = c
	if climb_stam < 10.0:
		_say("Too tired: hang on the axes a moment")
		return
	climb_h += 1.0
	climb_stam -= 4.0
	climb_col = clampi(climb_col + (-1 if c == "haw" and randf() < 0.3 else (1 if c == "gee" and randf() < 0.3 else 0)), 0, 2)


func _climb_tick(delta: float) -> void:
	climb_stam = minf(100.0, climb_stam + 6.0 * delta)
	if calve_col < 0 and randf() < delta * 0.25:
		calve_col = randi_range(0, 2)
		calve_t = 1.6
		_say("A crack above you, %s! Move (haw/gee) before it calves." % ["left", "middle", "right"][calve_col])
	if calve_col >= 0:
		calve_t -= delta
		if calve_t <= 0.0:
			if climb_col == calve_col:
				hp -= 300.0
				climb_h = maxf(0.0, climb_h - 4.0)
				_say("The ice calves onto you! -300 HP")
			else:
				_say("A slab of ice falls past.")
			calve_col = -1
	if climb_h >= float(course.climb):
		_end(true, "Over the wall. The way east lies open.")


func _end(ok: bool, why: String) -> void:
	state = "done" if ok else "failed"
	_say(why)
	var res := {"ok": ok, "course": course.name, "falls": falls, "cleared": cleared, "known": maxi(known, section_at(s)),
		"hp": hp, "dogs": dogs, "sled_hp": sled_hp, "bagged": bagged, "started_with": started_with, "eaten": log_lines,
		"booties_left": spare_booties + int(dogs.reduce(func(a, d): return a + int(d.booties / 50.0), 0))}
	get_tree().create_timer(2.5).timeout.connect(func():
		root.visible = false
		finished.emit(res))


func _refresh() -> void:
	var p := pulling().size()
	var parts: Array = ["%s · %.0f m of %.0f · %.1f m/s" % [course.name, minf(s, secs.size() * SECTION), secs.size() * SECTION, v]]
	parts.append("dogs pulling %d of %d%s" % [p, dogs.size(), " (you pull too: half speed)" if p < 4 else ""])
	parts.append("sled %d" % int(sled_hp))
	if crossing_run:
		parts.append("HP %d" % int(hp))
		parts.append("meals %d, spare booties %d" % [food.size(), spare_booties])
	if state == "climb":
		parts = ["The ice wall · %d of %d m · stamina %d · HP %d" % [int(climb_h), int(course.climb), int(climb_stam), int(hp)]]
	info.text = "  ·  ".join(parts) + "\nmistimes %d of %d · falls %d" % [mistimes, MISTIMES_TO_FALL, falls]
	view.queue_redraw()


func _unhandled_input(e: InputEvent) -> void:
	if not root.visible or not (e is InputEventKey) or e.echo:
		return
	var map := {KEY_A: "haw", KEY_LEFT: "haw", KEY_D: "gee", KEY_RIGHT: "gee", KEY_S: "whoa", KEY_DOWN: "whoa",
		KEY_W: "go", KEY_UP: "go", KEY_SPACE: "go", KEY_F: "flip", KEY_E: "clear", KEY_Q: "eat", KEY_B: "booties", KEY_R: "repair"}
	if map.has(e.keycode):
		command(map[e.keycode], e.pressed)
		get_viewport().set_input_as_handled()


## Drawing (owner, 11 Dec 2026): from slightly above and behind, close, as if you rode the runners. The
## sled stays at the bottom left; the trail comes at it from the top right, so what lies ahead is in
## view. Forks widen the trail into branches and narrow it again; cliffs and spruce line the way.
const VIEW_AHEAD := 110.0    # metres drawn ahead
const D0 := 22.0             # perspective: how quickly the far shrinks
const LAT := 26.0            # pixels a metre sideways, at the sled
const UP := 30.0             # pixels a metre up, at the sled
const BRANCH := 3.4          # metres between branches at a fork
const TRAIL_W := 1.6         # half the trail's width, metres

var _sz := Vector2.ZERO
var _s0 := Vector2.ZERO      # the sled's spot on screen
var _vp := Vector2.ZERO      # where the trail vanishes
var _nrm := Vector2.ZERO     # sideways on screen (to the right of the trail)


## A point u metres ahead of the sled, v to the right of the trail's line, h up: on screen.
func _p(u: float, v: float, h := 0.0) -> Vector2:
	var tt := u / (u + D0) if u > -D0 * 0.6 else -1.5
	var k := 1.0 - tt
	return _s0 + (_vp - _s0) * tt + _nrm * v * LAT * k + Vector2(0, -h * UP * k)


## The trail's sideways offset for branch ln at distance x along the course (forks widen, then join).
func _branch_v(i: int, ln: int, x: float) -> float:
	if i < 0 or i >= secs.size():
		return 0.0
	var n: int = secs[i].opts.size()
	if n == 1:
		return 0.0
	var f := (x - i * SECTION) / SECTION
	var spread := clampf(minf(f / 0.25, (1.0 - f) / 0.25), 0.0, 1.0)
	spread = spread * spread * (3.0 - 2.0 * spread)
	return (ln - (n - 1) / 2.0) * BRANCH * spread


## The ground's height along the course: hills rise and fall over their sections.
func _hill(x: float) -> float:
	var h := 0.0
	for i in range(0, mini(secs.size(), int(x / SECTION) + 1)):
		var k := kind_at(i, _lane_for(i))
		var f := clampf((x - i * SECTION) / SECTION, 0.0, 1.0)
		if k == "uphill":
			h += 2.2 * f
		elif k == "downhill":
			h -= 2.2 * f
	return h


## The bend of the trail: turns swing it sideways ahead.
func _bend(x: float) -> float:
	var b := 0.0
	for i in range(section_at(s), mini(secs.size(), int(x / SECTION) + 1)):
		var k := kind_at(i, _lane_for(i))
		if k == "turnL" or k == "turnR":
			var f := clampf((x - maxf(s, i * SECTION)) / SECTION, 0.0, 1.0)
			b += (-1.0 if k == "turnL" else 1.0) * 6.0 * f * f
	return b


func _draw_view() -> void:
	var sz := view.size
	_sz = sz
	if state == "climb":
		_draw_climb(sz)
		return
	_s0 = Vector2(sz.x * 0.24, sz.y * 0.80)
	_vp = Vector2(sz.x * 0.86, sz.y * 0.16)
	var dir := (_vp - _s0).normalized()
	_nrm = Vector2(-dir.y, dir.x) * -1.0  # to the right of the trail, on screen
	if _nrm.y < 0:
		_nrm = -_nrm
	# snow everywhere, the sky and far mountains above the horizon
	view.draw_rect(Rect2(Vector2.ZERO, sz), Color("eef3f6"))
	var hz := _vp.y + 6.0
	view.draw_rect(Rect2(Vector2.ZERO, Vector2(sz.x, hz)), Color("c9d6e0"))
	var ridge := PackedVector2Array([Vector2(0, hz)])
	for k in 17:
		ridge.append(Vector2(sz.x * k / 16.0, hz - sz.y * (0.05 + 0.04 * absf(sin(k * 1.7)) + 0.03 * absf(sin(k * 3.1)))))
	ridge.append(Vector2(sz.x, hz))
	view.draw_colored_polygon(ridge, Color("9aaab8"))
	var caps := PackedVector2Array([Vector2(0, hz)])
	for k in 17:
		caps.append(Vector2(sz.x * k / 16.0, hz - sz.y * (0.03 + 0.04 * absf(sin(k * 1.7)) + 0.03 * absf(sin(k * 3.1)))))
	caps.append(Vector2(sz.x, hz))
	view.draw_colored_polygon(caps, Color("dfe8ee"))
	var cur := section_at(s)
	var lane_now := _branch_v(cur, _lane_for(cur), s) + dodge * 0.9
	var steps := 36
	# cliffs both sides: rock faces rising beside the trail, drawn far to near
	for side in [-1.0, 1.0]:
		for q in range(steps, 0, -1):
			var u0 := VIEW_AHEAD * pow(float(q - 1) / steps, 1.6)
			var u1 := VIEW_AHEAD * pow(float(q) / steps, 1.6)
			var x0 := s + u0
			var x1 := s + u1
			var off0: float = side * (7.0 + 2.0 * sin(x0 * 0.09)) + _bend(x0) - lane_now
			var off1: float = side * (7.0 + 2.0 * sin(x1 * 0.09)) + _bend(x1) - lane_now
			var tall0 := 3.5 + 2.5 * absf(sin(x0 * 0.05 + side))
			var tall1 := 3.5 + 2.5 * absf(sin(x1 * 0.05 + side))
			var h0 := _hill(x0)
			var h1 := _hill(x1)
			var face := PackedVector2Array([_p(u0, off0, h0), _p(u1, off1, h1), _p(u1, off1 + side * 1.5, h1 + tall1), _p(u0, off0 + side * 1.5, h0 + tall0)])
			var shade := Color("7a8692") if side < 0 else Color("66727e")
			view.draw_colored_polygon(face, shade.lightened(0.04 * (q % 3)))
			if q % 3 == 0:  # strata
				view.draw_line(_p(u0, off0 + side * 0.5, h0 + tall0 * 0.5), _p(u1, off1 + side * 0.5, h1 + tall1 * 0.5), Color("586470"), 1.0)
			if q % 4 == 1:  # spruce on the slope tops
				var tp := _p(u0, off0 + side * 2.0, h0 + tall0)
				var kk := 1.0 - u0 / (u0 + D0)
				view.draw_colored_polygon(PackedVector2Array([tp, tp + Vector2(-9, 2) * kk * 2.0, tp + Vector2(0, -30) * kk * 2.0, tp + Vector2(9, 2) * kk * 2.0]), Color("2f4a3a"))
			view.draw_line(_p(u0, off0 + side * 1.5, h0 + tall0), _p(u1, off1 + side * 1.5, h1 + tall1), Color("f2f6f8"), 2.0)  # snow on the rim
	# the trail: each section's branches as strips, far to near
	for q in range(steps, -2, -1):
		var u0 := VIEW_AHEAD * pow(float(maxi(q - 1, -1)) / steps, 1.6) if q > 0 else -5.0
		var u1 := VIEW_AHEAD * pow(float(maxi(q, 0)) / steps, 1.6)
		var x0 := s + u0
		var x1 := s + u1
		var i0 := section_at(maxf(0.0, x0))
		if i0 >= secs.size():
			continue
		var n: int = secs[i0].opts.size()
		for ln in n:
			var v0 := _branch_v(i0, ln, x0) + _bend(x0) - lane_now
			var v1 := _branch_v(i0, ln, x1) + _bend(x1) - lane_now
			var h0 := _hill(x0)
			var h1 := _hill(x1)
			var k := kind_at(i0, ln)
			var col := Color("d3dbe2")
			if k == "snow":
				col = Color("f4f8fa")
			elif k == "maze":
				col = Color("c4ced6")
			elif k == "uphill":
				col = Color("cdd4d8")
			elif k == "downhill":
				col = Color("d6e0e8")
			var strip := PackedVector2Array([_p(u0, v0 - TRAIL_W, h0), _p(u0, v0 + TRAIL_W, h0), _p(u1, v1 + TRAIL_W, h1), _p(u1, v1 - TRAIL_W, h1)])
			view.draw_colored_polygon(strip, col)
			if q % 2 == 0:  # runner tracks in the packed snow
				for rv in [-0.45, 0.45]:
					view.draw_line(_p(u0, v0 + rv, h0), _p(u1, v1 + rv, h1), col.darkened(0.12), 1.0)
	# obstacles on every branch, far to near, so you can read the way ahead
	for i in range(mini(secs.size() - 1, section_at(s + VIEW_AHEAD)), maxi(-1, cur - 1), -1):
		var x := (i + 0.6) * SECTION
		var u := x - s
		if u < -4.0 or u > VIEW_AHEAD:
			continue
		for ln in secs[i].opts.size():
			var k := kind_at(i, ln)
			_draw_kind(k, u, _branch_v(i, ln, x) + _bend(x) - lane_now, _hill(x), i)
	_draw_team()
	if crossing_run:  # the whiteout: beyond a little way, nothing but white
		var see := 16.0 + 12.0 * (0.5 + 0.5 * sin(t * 0.6))
		for k in 5:
			var uu := see + k * 4.0
			var a := _p(uu, -80)
			var b := _p(uu, 80)
			view.draw_colored_polygon(PackedVector2Array([a, b, b + (_vp - _s0) * 3.0 + Vector2(0, -sz.y), a + (_vp - _s0) * 3.0 + Vector2(-sz.x, -sz.y)]), Color(0.95, 0.97, 0.98, 0.35))
		for k in 30:  # blowing snow
			var sp := Vector2(fmod(k * 97.0 + t * 260.0, sz.x), fmod(k * 53.0 + t * 90.0 * (1 + k % 3), sz.y))
			view.draw_line(sp, sp + Vector2(-14, 5), Color(1, 1, 1, 0.7), 1.5)


## The sled and team, close: the sled's back and side from above and behind, the dogs pulling up the
## trail on the gangline, legs going, snow spraying off the runners.
func _draw_team() -> void:
	var dir := (_vp - _s0).normalized()
	var pd := pulling()
	var speedk := clampf(v / 8.0, 0.0, 1.0)
	for row in range((pd.size() + 1) / 2 - 1, -1, -1):  # far pairs first
		for side in [-1.0, 1.0]:
			var idx := row * 2 + (0 if side < 0 else 1)
			if idx >= pd.size():
				continue
			var d: Dictionary = pd[idx]
			var u := 3.0 + row * 1.6
			var at := _p(u, side * 0.45, _hill(s + u))
			var kk := 1.0 - u / (u + D0)
			var sc := 26.0 * kk
			var fur := Color("4a4a50") if idx % 3 else Color("d8d0c4")
			var tuck: bool = float(d.hp) <= 30.0
			var body := PackedVector2Array()
			for a in 12:
				var ang := TAU * a / 12.0
				body.append(at + dir * cos(ang) * sc * 0.9 + Vector2(0, -sc * 0.55) + Vector2(0, sin(ang) * sc * 0.32) * (1.2 if tuck else 1.0))
			for leg in 4:  # legs, trotting
				var lp: Vector2 = at + dir * ((leg / 2) * 1.2 - 0.6) * sc * 0.7 + Vector2((leg % 2) * 3.0 - 1.5, -sc * 0.35)
				var swing := sin(t * 14.0 * speedk + leg * PI * 0.5 + idx) * sc * 0.35 * speedk
				view.draw_line(lp, lp + Vector2(0, sc * 0.4) + dir * swing, fur.darkened(0.25), maxf(1.5, sc * 0.12))
			view.draw_colored_polygon(body, fur)
			var head := at + dir * sc * 1.0 + Vector2(0, -sc * (0.75 if not tuck else 0.5))
			view.draw_circle(head, sc * 0.3, fur)
			view.draw_colored_polygon(PackedVector2Array([head + Vector2(-sc * 0.2, -sc * 0.2), head + Vector2(-sc * 0.1, -sc * 0.55), head + Vector2(0, -sc * 0.22)]), fur.darkened(0.2))
			view.draw_colored_polygon(PackedVector2Array([head + Vector2(sc * 0.05, -sc * 0.22), head + Vector2(sc * 0.18, -sc * 0.55), head + Vector2(sc * 0.25, -sc * 0.15)]), fur.darkened(0.2))
			if tuck:  # tongue out, tail tucked, back arched
				view.draw_line(head + dir * sc * 0.25, head + dir * sc * 0.3 + Vector2(0, sc * 0.2), Color("d86a7a"), 2.0)
			else:
				view.draw_arc(at - dir * sc * 0.9 + Vector2(0, -sc * 0.7), sc * 0.25, PI, TAU * 0.9, 8, fur, 2.5)  # the curled tail
			view.draw_line(at + Vector2(0, -sc * 0.5), _p(1.2, 0, _hill(s + 1.2)) + Vector2(0, -12), Color("3a3a3e"), 1.0)  # gangline
	# the sled: runners, basket (side and back), handlebar; you on the runners
	var b0 := _s0
	var fwd := dir * 120.0
	var sideo := _nrm * 34.0
	var sled_col := Color("8a5a36") if sled_hp > 50 else Color("6a4a30")
	for rv in [-1.0, 1.0]:  # runners
		view.draw_line(b0 + sideo * rv * 0.5, b0 + sideo * rv * 0.5 + fwd, Color("2e2418"), 4.0)
		view.draw_line(b0 + sideo * rv * 0.5 + fwd, b0 + sideo * rv * 0.5 + fwd + dir * 14 + Vector2(0, -12), Color("2e2418"), 4.0)
	var base_l := b0 - sideo * 0.5 + Vector2(0, -16)
	var base_r := b0 + sideo * 0.5 + Vector2(0, -16)
	var basket := PackedVector2Array([base_l, base_r, base_r + fwd * 0.85, base_l + fwd * 0.85])
	view.draw_colored_polygon(basket, sled_col)
	var bag := PackedVector2Array([base_l + Vector2(0, -2), base_r + Vector2(0, -2), base_r + fwd * 0.8 + Vector2(0, -22), base_l + fwd * 0.8 + Vector2(0, -22), base_l + Vector2(0, -30)])
	view.draw_colored_polygon(bag, Color("4a6a8a"))  # the canvas bag
	view.draw_colored_polygon(PackedVector2Array([base_r, base_r + fwd * 0.85, base_r + fwd * 0.85 + Vector2(0, -26), base_r + Vector2(0, -34)]), sled_col.darkened(0.2))  # the side
	for dd in dogs:
		if dd.riding:  # a dog riding in the bag
			view.draw_circle(base_l + fwd * 0.4 + sideo * 0.5 + Vector2(0, -30), 9.0, Color("d8d0c4"))
	# the handlebar and you, at the back
	view.draw_line(base_l + Vector2(0, -30), base_l + Vector2(-4, -62), Color("3e2c1e"), 3.0)
	view.draw_line(base_r + Vector2(0, -30), base_r + Vector2(-4, -62), Color("3e2c1e"), 3.0)
	view.draw_line(base_l + Vector2(-4, -62), base_r + Vector2(-4, -62), Color("3e2c1e"), 4.0)
	var me := b0 + Vector2(-22, -6) + (Vector2(-catch_up * 14.0, catch_up * 6.0) if state == "fallen" else Vector2.ZERO)
	view.draw_colored_polygon(PackedVector2Array([me + Vector2(-12, 0), me + Vector2(12, 0), me + Vector2(9, -50), me + Vector2(-9, -50)]), Color("c8402a"))
	view.draw_circle(me + Vector2(0, -58), 9.0, Color("e8c8a8"))
	view.draw_arc(me + Vector2(0, -60), 10.0, PI, TAU, 10, Color("6a4a30"), 4.0)  # a fur hood's edge
	if braked:  # on the brake mat: the studs throw snow
		view.draw_circle(b0 + dir * 6.0 + Vector2(0, 4), 6.0, Color(1, 1, 1, 0.8))
	if v > 0.5:  # snow flying off the rails
		for k in 10:
			var ph := fmod(t * 3.0 + k * 0.37, 1.0)
			var from := b0 + sideo * (0.5 if k % 2 else -0.5) + fwd * 0.1
			var to := from - dir * 60.0 * ph + Vector2((k % 3 - 1) * 10.0, -24.0 * sin(ph * PI))
			view.draw_circle(to, 3.0 * (1.0 - ph) * speedk + 0.5, Color(1, 1, 1, 0.85 * (1.0 - ph)))


## An obstacle on a branch, in perspective.
func _draw_kind(k: String, u: float, vv: float, hh: float, i: int) -> void:
	var kk := 1.0 - u / (u + D0)
	var c := _p(u, vv, hh)
	match k:
		"rocks":
			for j in 4:
				var rp := _p(u + (j % 2) * 0.6, vv - 1.0 + j * 0.65, hh)
				view.draw_circle(rp + Vector2(0, -10 * kk), 14.0 * kk + 2, Color("7a766e"))
				view.draw_circle(rp + Vector2(-3, -14 * kk), 6.0 * kk + 1, Color("9a968e"))
		"logL", "logR":  # a partial log: from one edge to just past the middle
			var a0 := -2.2 if k == "logL" else 2.2
			var a1 := 0.35 if k == "logL" else -0.35
			view.draw_line(_p(u, vv + a0, hh + 0.3), _p(u + 0.3, vv + a1, hh + 0.3), Color("5a4030"), 18.0 * kk + 3)
			view.draw_circle(_p(u + 0.3, vv + a1, hh + 0.3), 9.0 * kk + 2, Color("c8a878"))  # the cut end
		"tree":
			view.draw_line(_p(u, vv - 2.2, hh + 0.3), _p(u + 0.5, vv + 2.2, hh + 0.3), Color("5a4030"), 18.0 * kk + 3)
			view.draw_line(_p(u, vv - 2.2, hh + 0.45), _p(u + 0.5, vv + 2.2, hh + 0.45), Color("6e5038"), 6.0 * kk + 1)
		"lowtree":
			var foot := _p(u, vv + 2.4, hh)
			view.draw_line(foot, _p(u, vv + 2.4, hh + 3.0), Color("4a3624"), 12.0 * kk + 2)
			view.draw_line(_p(u, vv + 2.4, hh + 1.3), _p(u + 0.4, vv - 2.0, hh + 1.0), Color("3e5a32"), 10.0 * kk + 2)
			for j in 4:
				view.draw_circle(_p(u + 0.2, vv + 1.6 - j * 1.1, hh + 1.15), 9.0 * kk + 1, Color("2f4a2a"))
			if flipped.has(i):
				view.draw_string(ThemeDB.fallback_font, c + Vector2(-10, -60 * kk), "under", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("2e6a2a"))
		"uphill", "downhill":
			var up := k == "uphill"
			for j in 3:
				var cp := _p(u - 6.0 + j * 3.0, vv, _hill(s + u - 6.0 + j * 3.0))
				view.draw_line(cp + _nrm * -10 * kk, cp + (_vp - _s0).normalized() * (8 if up else -8) * kk, Color("8a6a46") if up else Color("3a6a9a"), 2.5)
				view.draw_line(cp + _nrm * 10 * kk, cp + (_vp - _s0).normalized() * (8 if up else -8) * kk, Color("8a6a46") if up else Color("3a6a9a"), 2.5)
		"turnL", "turnR":
			view.draw_string(ThemeDB.fallback_font, c + Vector2(-14, -20 * kk), "HAW" if k == "turnL" else "GEE", HORIZONTAL_ALIGNMENT_LEFT, -1, int(10 + 10 * kk), Color("3a3a3e"))
		"snow":
			for j in 5:
				view.draw_circle(_p(u + (j % 2), vv - 1.2 + j * 0.6, hh) + Vector2(0, -4 * kk), 12.0 * kk + 2, Color("ffffff"))
		"crevasse":
			var q := PackedVector2Array([_p(u - 0.6, vv - 2.4, hh), _p(u - 0.6, vv + 2.4, hh), _p(u + 0.6, vv + 2.4, hh), _p(u + 0.6, vv - 2.4, hh)])
			view.draw_colored_polygon(q, Color("2a4a6a") if not bridged else Color("8a6a46"))
			if bridged:
				for j in 5:
					view.draw_line(_p(u - 0.6 + j * 0.3, vv - 2.4, hh + 0.05), _p(u - 0.6 + j * 0.3, vv + 2.4, hh + 0.05), Color("5a4030"), 1.0)
		"maze":
			for j in 3:
				view.draw_line(_p(u - 2 + j * 2, vv - 2.0, hh), _p(u - 1 + j * 2, vv - 2.0, hh + 1.6), Color("b8c8d4"), 8.0 * kk + 2)
		"avalanche":
			if t >= avalanche_at and not avalanche_done:
				for j in 7:
					view.draw_circle(_p(u + (j % 3) * 0.5, vv - 2.0 + j * 0.6, hh) + Vector2(0, -14 * kk), 22.0 * kk + 3, Color("ffffff"))


## The ice wall, close: you're on it, looking up past your axes. Three lines of ascent; a crack shows above
## one before it calves, and a slab comes down it.
var _slab := -1.0
var _slab_col := -1


func _draw_climb(sz: Vector2) -> void:
	view.draw_rect(Rect2(Vector2.ZERO, sz), Color("c9d6e0"))
	var left_b := sz.x * 0.08
	var right_b := sz.x * 0.92
	var top_y := sz.y * 0.06
	var rim := clampf(1.0 - (float(course.climb) - climb_h) / 24.0, 0.0, 1.0)  # the top comes into view near the end
	var wall := PackedVector2Array([Vector2(left_b, sz.y), Vector2(right_b, sz.y), Vector2(sz.x * 0.72, top_y + rim * 120.0), Vector2(sz.x * 0.28, top_y + rim * 120.0)])
	view.draw_colored_polygon(wall, Color("a9c9d9"))
	# ice texture: bands that scroll down as you climb
	for k in 22:
		var yy := fmod(k * 40.0 + climb_h * 26.0, sz.y)
		var f := (yy - top_y) / (sz.y - top_y)
		var xl := lerpf(sz.x * 0.28, left_b, f)
		var xr := lerpf(sz.x * 0.72, right_b, f)
		view.draw_line(Vector2(xl, yy), Vector2(xr, yy + 6 * sin(k)), Color(0.85, 0.94, 1.0, 0.6), 1.5)
		if k % 3 == 0:
			view.draw_line(Vector2(lerpf(xl, xr, 0.3), yy), Vector2(lerpf(xl, xr, 0.36), yy + 30), Color(0.55, 0.72, 0.84, 0.7), 1.0)
	for c in 3:  # the three lines up, and the crack before ice calves
		var f0 := 0.2 + c * 0.3
		var xb := lerpf(left_b, right_b, f0)
		var xt := lerpf(sz.x * 0.28, sz.x * 0.72, f0)
		view.draw_line(Vector2(xb, sz.y), Vector2(xt, top_y + rim * 120.0), Color(0.75, 0.88, 0.95, 0.5), 2.0)
		if c == calve_col:
			var cy := sz.y * 0.25
			var cx := lerpf(xt, xb, (cy - top_y) / (sz.y - top_y))
			view.draw_polyline(PackedVector2Array([Vector2(cx - 50, cy), Vector2(cx - 20, cy + 8), Vector2(cx + 5, cy - 4), Vector2(cx + 50, cy + 6)]), Color("2a4a6a"), 3.0)
			view.draw_rect(Rect2(Vector2(cx - 48, cy + 6), Vector2(96, 60)), Color(1, 1, 1, 0.25 + 0.4 * (1.6 - calve_t)))
			_slab_col = c
	if rim > 0.0:  # the top edge and the sky over it
		view.draw_rect(Rect2(Vector2(sz.x * 0.28, 0), Vector2(sz.x * 0.44, top_y + rim * 120.0)), Color("dfe8ee"))
		view.draw_line(Vector2(sz.x * 0.28, top_y + rim * 120.0), Vector2(sz.x * 0.72, top_y + rim * 120.0), Color("ffffff"), 4.0)
	# you: close, from below and behind, axes up, crampons in
	var xme := lerpf(left_b, right_b, 0.2 + climb_col * 0.3)
	var me := Vector2(xme, sz.y * 0.82)
	view.draw_colored_polygon(PackedVector2Array([me + Vector2(-26, 0), me + Vector2(26, 0), me + Vector2(20, -90), me + Vector2(-20, -90)]), Color("c8402a"))
	view.draw_circle(me + Vector2(0, -104), 18.0, Color("6a4a30"))  # the fur hood, from behind
	var swing := 1.0 if last_axe == "haw" else -1.0
	for side in [-1.0, 1.0]:
		var hand := me + Vector2(side * 30, -86 - (24 if side == swing * -1.0 else 0))
		view.draw_line(me + Vector2(side * 18, -80), hand, Color("c8402a"), 9.0)
		view.draw_line(hand, hand + Vector2(side * 6, -46), Color("4a3a2e"), 5.0)  # the axe shaft
		view.draw_line(hand + Vector2(side * 6, -46), hand + Vector2(side * 22, -40), Color("9aa0a8"), 5.0)  # the pick
	for side in [-1.0, 1.0]:  # boots with crampons
		var ft := me + Vector2(side * 14, 18)
		view.draw_rect(Rect2(ft + Vector2(-10, -10), Vector2(20, 22)), Color("3a2e26"))
		for k in 3:
			view.draw_line(ft + Vector2(-8 + k * 8, 12), ft + Vector2(-8 + k * 8, 18), Color("9aa0a8"), 2.0)
	# stamina, and how far up
	view.draw_rect(Rect2(Vector2(16, sz.y - 150), Vector2(200, 12)), Color(0, 0, 0, 0.3))
	view.draw_rect(Rect2(Vector2(16, sz.y - 150), Vector2(2.0 * climb_stam, 12)), Color("e8c040"))
