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
	{"name": "Downed trees", "sections": [["clear"], [["tree", "clear"]], ["turnR"], [["clear", "tree"]], ["tree"], [["tree", "uphill", "clear"]], ["clear"]]},
	{"name": "Snow or rocks", "sections": [["clear"], [["rocks", "snow"]], ["turnL"], [["snow", "clear", "rocks"]], ["downhill"], [["rocks", "uphill"]], ["clear"]]},
	{"name": "The sled flip", "sections": [["clear"], ["lowtree"], ["clear"], [["lowtree", "rocks"]], ["turnR"], ["lowtree"], [["clear", "lowtree", "uphill"]], ["clear"]]},
]

## The crossing: long, in a whiteout, every kind of trouble, crevasses where only a bridge will do, an
## avalanche that comes down on its own clock, then the ice wall.
static func crossing() -> Dictionary:
	var s: Array = []
	var r := RandomNumberGenerator.new()
	r.seed = 1914
	var kinds := ["clear", "rocks", "lowtree", "uphill", "downhill", "snow", "tree", "turnL", "turnR"]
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


## Drawing: the trail from above. Forks are side-by-side bands; what is on each shows ahead of you.
func _draw_view() -> void:
	var sz := view.size
	view.draw_rect(Rect2(Vector2.ZERO, sz), Color("e8eef2"))
	if state == "climb":
		_draw_climb(sz)
		return
	var cx := sz.x / 2.0
	var base := sz.y * 0.78
	var i0 := section_at(s) - 1
	for i in range(maxi(0, i0), mini(secs.size(), i0 + int(sz.y / (SECTION * PX)) + 3)):
		var y1 := base - (i * SECTION - s) * PX
		var y0 := y1 - SECTION * PX
		var o: Array = secs[i].opts
		var n := o.size()
		for ln in n:
			var w := 120.0
			var x := cx + (ln - (n - 1) / 2.0) * (w + 26.0)
			var k := kind_at(i, ln)
			var col := Color("cfd6dc") if k != "maze" else Color("bcc6ce")
			if n > 1 and (lane == ln):
				col = col.darkened(0.08)
			view.draw_rect(Rect2(x - w / 2, y0, w, y1 - y0), col)
			if n > 1 and lane == ln:
				view.draw_rect(Rect2(x - w / 2, y0, w, y1 - y0), Color("c8a04a"), false, 2.0)
			_draw_kind(k, Vector2(x, y1 - 0.6 * SECTION * PX), w, i, ln)
	# the sled and team, at the base
	var sp := Vector2(cx + ((lane - (secs[mini(section_at(s), secs.size() - 1)].opts.size() - 1) / 2.0) * 146.0 if section_at(s) < secs.size() and secs[section_at(s)].opts.size() > 1 else 0.0), base)
	var pd := pulling()
	for k in dogs.size():
		var d: Dictionary = dogs[k]
		if d.riding:
			continue
		var row := pd.find(d)
		var dp := sp + Vector2(-10 + (row % 2) * 20, -30 - (row / 2) * 22)
		var tuck: bool = d.hp <= 30.0
		view.draw_circle(dp, 7.0, Color("5a5a60") if k % 3 else Color("c8c0b4"))
		view.draw_circle(dp + Vector2(0, -8), 4.0, Color("3a3a3e"))
		if tuck:
			view.draw_line(dp + Vector2(0, 7), dp + Vector2(0, 11), Color("3a3a3e"), 2.0)
	view.draw_line(sp + Vector2(0, -24), sp + Vector2(0, -4), Color("3a3a3e"), 1.5)
	view.draw_rect(Rect2(sp + Vector2(-14, -4), Vector2(28, 40)), Color("8a5a36") if sled_hp > 50 else Color("6a4a30"))
	view.draw_rect(Rect2(sp + Vector2(-14, -4), Vector2(28, 40)), Color("3e2c1e"), false, 2.0)
	for d in dogs:
		if d.riding:  # a dog in the sled bag
			view.draw_circle(sp + Vector2(0, 14), 6.0, Color("c8c0b4"))
	if state != "fallen":
		view.draw_circle(sp + Vector2(0, 44), 6.0, Color("c8402a"))
	else:
		view.draw_circle(sp + Vector2(0, 44 + catch_up * 6.0), 6.0, Color("c8402a"))
	if crossing_run:  # the whiteout: you see only a little ahead, and less in the gusts
		var see := 22.0 + 10.0 * sin(t * 0.7)
		var fy := base - see * PX
		view.draw_rect(Rect2(0, 0, sz.x, fy), Color(0.95, 0.97, 0.98, 0.93))
		for k in 6:
			view.draw_rect(Rect2(0, fy + k * 8, sz.x, 8), Color(0.95, 0.97, 0.98, 0.8 - k * 0.13))


func _draw_kind(k: String, at: Vector2, w: float, i: int, ln: int) -> void:
	match k:
		"rocks":
			for j in 5:
				view.draw_circle(at + Vector2(-40 + j * 20, (j % 2) * 6), 9.0, Color("7a766e"))
		"tree":
			view.draw_line(at + Vector2(-w / 2, -4), at + Vector2(w / 2, 6), Color("5a4030"), 10.0)
		"lowtree":
			view.draw_line(at + Vector2(-w / 2, -30), at + Vector2(w / 2, -26), Color("4a6a3a"), 6.0)
			view.draw_string(ThemeDB.fallback_font, at + Vector2(-24, -36), "FLIP", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("2e4a2a"))
			if flipped.has(i):
				view.draw_string(ThemeDB.fallback_font, at + Vector2(-20, -14), "ok", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("2e6a2a"))
		"uphill":
			for j in 3:
				_chevron(at + Vector2(0, -j * 18), -1.0, Color("8a6a46"))
		"downhill":
			for j in 3:
				_chevron(at + Vector2(0, -j * 18), 1.0, Color("3a6a9a"))
		"snow":
			for j in 9:
				view.draw_circle(at + Vector2(-48 + (j % 5) * 24, -10 + (j / 5) * 18), 6.0, Color("ffffff"))
		"turnL", "turnR":
			var d := -1.0 if k == "turnL" else 1.0
			view.draw_line(at + Vector2(0, 30), at + Vector2(0, -10), Color("5a5a60"), 3.0)
			view.draw_line(at + Vector2(0, -10), at + Vector2(d * 34, -30), Color("5a5a60"), 3.0)
			view.draw_string(ThemeDB.fallback_font, at + Vector2(-28, 48), "HAW" if k == "turnL" else "GEE", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("3a3a3e"))
		"crevasse":
			view.draw_rect(Rect2(at + Vector2(-w / 2, -8), Vector2(w, 16)), Color("2a4a6a") if not bridged else Color("8a6a46"))
			view.draw_string(ThemeDB.fallback_font, at + Vector2(-34, -14), "BRIDGE" if bridged else "CREVASSE", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("1e2e3e"))
		"maze":
			for j in 4:
				view.draw_line(at + Vector2(-w / 2 + j * 30, -40), at + Vector2(-w / 2 + j * 30 + 20, 30), Color("9aa6b0"), 4.0)
		"avalanche":
			if t >= avalanche_at and not avalanche_done:
				view.draw_rect(Rect2(at + Vector2(-w / 2, -30), Vector2(w, 50)), Color("ffffff"))
				view.draw_rect(Rect2(at + Vector2(-w / 2, -30), Vector2(w, 50)), Color("aab4bc"), false, 2.0)


func _chevron(at: Vector2, dir: float, col: Color) -> void:
	view.draw_line(at + Vector2(-16, 6 * dir), at + Vector2(0, -6 * dir), col, 3.0)
	view.draw_line(at + Vector2(0, -6 * dir), at + Vector2(16, 6 * dir), col, 3.0)


func _draw_climb(sz: Vector2) -> void:
	view.draw_rect(Rect2(Vector2.ZERO, sz), Color("a9c9d9"))
	var cw := sz.x / 3.0
	for c in 3:
		view.draw_rect(Rect2(c * cw + 6, 0, cw - 12, sz.y), Color("c4dde8"))
		if c == calve_col:
			view.draw_rect(Rect2(c * cw + 6, 0, cw - 12, 80), Color("e8f4fa"))
			view.draw_line(Vector2(c * cw + 20, 70), Vector2(c * cw + cw - 20, 82), Color("3a5a6a"), 3.0)
	var me := Vector2(climb_col * cw + cw / 2, sz.y * 0.7)
	view.draw_circle(me, 10.0, Color("c8402a"))
	view.draw_line(me + Vector2(-10, -6), me + Vector2(-18, -24), Color("3a3a3e"), 3.0)
	view.draw_line(me + Vector2(10, -6), me + Vector2(18, -24), Color("3a3a3e"), 3.0)
	var top := sz.y * 0.7 - (float(course.climb) - climb_h) * 10.0
	view.draw_line(Vector2(0, top), Vector2(sz.x, top), Color("ffffff"), 3.0)
