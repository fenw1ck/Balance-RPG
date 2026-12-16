class_name Donut
extends RefCounted
## Untangling as rings round circles (owner, 16 Dec 2026). Every caught part is a circle: a neck (the
## largest), a leg, the gangline or a tug line (the smallest). Every wrap is a ring round its circle.
## Drag a ring's running end round its circle: the right way peels the outer ring off; the wrong way wraps
## another ring on, tighter, and hurts the dog. A ring can go round two parts at once (a shared ring):
## half a turn the right way gives it slack, which frees the rings under it (so a neck can come first),
## and another half turn takes it off. A figure-eight crosses between two circles: unwound one way round
## the first and the other way round the second. A neck ring chokes. The dog jerks with its mood and can
## pull the rope out of your hand; praise (1) steadies it. Hints (arrows) until two tangles are solved.
## Directions: +1 is clockwise on the screen.

const R := {"neck": 64.0, "leg": 40.0, "line": 22.0}
const GAP := 11.0              # between rings
const GRAB := 34.0             # how near the running end a press must be
const TIGHT := 3               # wrong-way rings on one part: too tight to work by hand
static var path := "user://tangles.cfg"
static var solved := -1        # tangles solved (saved): the arrows show until two

var circles: Array = []        # {dog, part, kind, pos, r, name}
var rings: Array = []          # {on: [circle indices], dir, kind: single|shared|fig8, stage, slack, wrong}
var grabbed := -1
var swept := 0.0
var last_ang := 0.0
var hurt := 0                  # wrong-way wraps so far (each a yelp)
var tight := -1                # the circle wrapped too tight, or -1
var calm := 0.0                # seconds the dog stays steady after praise
var jerk := Vector2.ZERO       # the dog's jerk, moving every circle
var _jerk_t := 0.0
var rng := RandomNumberGenerator.new()


static func hints() -> bool:
	if solved < 0:
		var c := ConfigFile.new()
		solved = int(c.get_value("tangles", "solved", 0)) if c.load(path) == OK else 0
	return solved < 2


static func record_solved() -> void:
	hints()
	solved += 1
	var c := ConfigFile.new()
	c.set_value("tangles", "solved", solved)
	c.save(path)


## A circle's kind from the sled game's parts (0 foreleg, 1 hind leg, 2 neck, 3 back: a tug or the line).
static func kind_of(part: int) -> String:
	return ["leg", "leg", "neck", "line"][clampi(part, 0, 3)]


func add_circle(dog: int, part: int, nm: String) -> int:
	var k := kind_of(part)
	circles.append({"dog": dog, "part": part, "kind": k, "pos": Vector2.ZERO, "r": float(R[k]), "name": nm})
	return circles.size() - 1


func add_ring(on: Array, dir: int, kind := "single") -> int:
	rings.append({"on": on, "dir": dir, "kind": kind, "stage": 0, "slack": false, "wrong": false, "a0": rng.randf() * TAU})
	return rings.size() - 1


## Lay the circles out in a row, widest spacing for the biggest (panel coordinates, centred on 0).
func layout() -> void:
	var w := 0.0
	for c in circles:
		w += float(c["r"]) * 2.0 + 90.0
	var x := -w / 2.0
	for k in circles.size():
		var r: float = circles[k]["r"]
		x += r + 45.0
		circles[k]["pos"] = Vector2(x, 20.0 if k % 2 == 1 else -10.0)
		x += r + 45.0


## Built from the sled game's catches on a pair of dogs: [{dog, part, kind, dir}] and dog names. From the
## start (owner) a figure-eight joins two parts, and a shared ring goes round two, a neck among them if any.
func build(catches: Array, names: Array, seed := 1) -> void:
	rng.seed = seed
	var at := {}
	for c in catches:
		var key := "%d:%d" % [int(c["dog"]), int(c["part"])]
		if not at.has(key):
			var nm: String = "the gangline" if int(c["dog"]) < 0 else "%s's %s" % [names[int(c["dog"])], ["foreleg", "hind leg", "neck", "tug line"][int(c["part"])]]
			at[key] = add_circle(int(c["dog"]), int(c["part"]), nm)
	layout()
	for c in catches:
		var key := "%d:%d" % [int(c["dog"]), int(c["part"])]
		var d: int = {"overhand": 1, "underhand": -1}.get(String(c.get("kind", "turn")), int(c.get("dir", 1)))
		add_ring([at[key]], d)
	if circles.size() >= 2:
		var a := 0
		var b := 1
		var neck := circles.find_custom(func(x): return x["kind"] == "neck")
		if neck >= 0:
			a = neck
			b = 0 if neck != 0 else 1
		var f := add_ring([mini(a, b), maxi(a, b)], 1 if rng.randf() < 0.5 else -1, "fig8")
		var fr = rings[f]
		rings.remove_at(f)
		rings.insert(rings.size() / 2, fr)          # a figure-eight in the middle of the layers
		add_ring([mini(a, b), maxi(a, b)], 1 if rng.randf() < 0.5 else -1, "shared")   # and a shared ring outside


## Practice tangles (the bag's Practice tab): one leg, a neck, two legs bound, a figure-eight, two dogs.
func practice(what: String, names: Array) -> void:
	rng.seed = 3
	match what:
		"leg":
			add_circle(2, 0, "%s's foreleg" % names[2])
			layout()
			add_ring([0], 1)
			add_ring([0], -1)
		"neck":
			add_circle(2, 2, "%s's neck" % names[2])
			add_circle(2, 0, "%s's foreleg" % names[2])
			layout()
			add_ring([1], 1)
			add_ring([0], -1)
			add_ring([0, 1], 1, "shared")
		"two_legs":
			add_circle(2, 0, "%s's foreleg" % names[2])
			add_circle(2, 1, "%s's hind leg" % names[2])
			layout()
			add_ring([0], -1)
			add_ring([1], 1)
			add_ring([0, 1], -1, "shared")
		"figure8":
			add_circle(2, 0, "%s's foreleg" % names[2])
			add_circle(-1, 3, "the gangline")
			layout()
			add_ring([0, 1], 1, "fig8")
			add_ring([1], -1)
		"two_dogs":
			add_circle(2, 2, "%s's neck" % names[2])
			add_circle(3, 0, "%s's foreleg" % names[3])
			add_circle(2, 1, "%s's hind leg" % names[2])
			layout()
			add_ring([0], 1)
			add_ring([1], -1)
			add_ring([1, 2], 1, "fig8")
			add_ring([2], 1)
			add_ring([0, 1], -1, "shared")


func done() -> bool:
	return rings.is_empty()


func dogs() -> Array:
	var out: Array = []
	for c in circles:
		if int(c["dog"]) >= 0 and not out.has(int(c["dog"])):
			out.append(int(c["dog"]))
	return out


## The rings round circle c, innermost first.
func on_circle(c: int) -> Array:
	var out: Array = []
	for k in rings.size():
		if (rings[k]["on"] as Array).has(c):
			out.append(k)
	return out


## A ring is free to work when every ring outside it on its parts is a shared ring given slack.
func blocked(k: int) -> bool:
	for c in rings[k]["on"]:
		for j in on_circle(c):
			if j > k and not (rings[j]["kind"] == "shared" and rings[j]["slack"]):
				return true
	return false


func free_rings() -> Array:
	var out: Array = []
	for k in rings.size():
		if not blocked(k):
			out.append(k)
	return out


## Which circle a ring is worked round now: a shared ring round both (their middle); a figure-eight round
## its first circle, then its second.
func centre(k: int) -> Vector2:
	var g: Dictionary = rings[k]
	var on: Array = g["on"]
	if g["kind"] == "shared":
		return ((circles[on[0]]["pos"] as Vector2) + (circles[on[1]]["pos"] as Vector2)) / 2.0 + jerk
	if g["kind"] == "fig8":
		return (circles[on[int(g["stage"])]]["pos"] as Vector2) + jerk
	return (circles[on[0]]["pos"] as Vector2) + jerk


func layer(k: int, c: int) -> int:
	return on_circle(c).find(k)


func radius(k: int) -> float:
	var g: Dictionary = rings[k]
	var on: Array = g["on"]
	if g["kind"] == "shared":
		var half := (circles[on[0]]["pos"] as Vector2).distance_to(circles[on[1]]["pos"]) / 2.0
		var n := maxi(on_circle(on[0]).size(), on_circle(on[1]).size())
		return half + maxf(circles[on[0]]["r"], circles[on[1]]["r"]) + GAP * (1 + n) + (10.0 if g["slack"] else 0.0)
	var c: int = on[int(g["stage"])] if g["kind"] == "fig8" else on[0]
	return float(circles[c]["r"]) + GAP * (1 + layer(k, c))


## The way that unwinds ring k now: against the wrap; a figure-eight's second circle the other way.
func unwind_dir(k: int) -> int:
	var g: Dictionary = rings[k]
	if g["kind"] == "fig8" and int(g["stage"]) == 1:
		return int(g["dir"])
	return -int(g["dir"])


## Where the running end of ring k is (the knob to grab).
func knob(k: int) -> Vector2:
	var a: float = float(rings[k]["a0"]) + (swept if k == grabbed else 0.0)
	return centre(k) + Vector2.from_angle(a) * radius(k)


## Press at p (panel coordinates): take the nearest free running end. True when one was taken.
func grab(p: Vector2) -> bool:
	var best := -1
	var bd := GRAB
	for k in free_rings():
		var d := knob(k).distance_to(p)
		if d < bd:
			bd = d
			best = k
	if best < 0:
		return false
	grabbed = best
	swept = 0.0
	last_ang = (p - centre(best)).angle()
	return true


func release() -> void:
	if grabbed >= 0:
		rings[grabbed]["a0"] = float(rings[grabbed]["a0"]) + swept
	grabbed = -1
	swept = 0.0


## Drag to p: the running end goes round with it. Returns what happened: "", "free" (a ring off),
## "slack", "half" (a figure-eight's first circle), "wrong" (another ring on), "tight", "solved".
func drag(p: Vector2) -> String:
	if grabbed < 0:
		return ""
	var c := centre(grabbed)
	var a := (p - c).angle()
	swept += wrapf(a - last_ang, -PI, PI)
	last_ang = a
	var k := grabbed
	var need := PI if rings[k]["kind"] == "shared" else TAU
	var way := float(unwind_dir(k))
	if swept * way >= need:
		return _progress(k)
	if swept * way <= -TAU:
		return _wrong(k)
	return ""


func _progress(k: int) -> String:
	var g: Dictionary = rings[k]
	g["a0"] = float(g["a0"]) + swept
	swept = 0.0
	if g["kind"] == "shared" and not g["slack"]:
		g["slack"] = true
		grabbed = -1
		return "slack"
	if g["kind"] == "fig8" and int(g["stage"]) == 0:
		g["stage"] = 1
		grabbed = -1
		return "half"
	rings.remove_at(k)
	grabbed = -1
	if done():
		return "solved"
	return "free"


func _wrong(k: int) -> String:
	var g: Dictionary = rings[k]
	var on: Array = g["on"]
	var c: int = on[int(g["stage"])] if g["kind"] == "fig8" else on[0]
	g["a0"] = float(g["a0"]) + swept
	swept = 0.0
	grabbed = -1
	var w := add_ring([c], -unwind_dir(k))
	rings[w]["wrong"] = true
	hurt += 1
	var n := 0
	for j in on_circle(c):
		if rings[j]["wrong"]:
			n += 1
	if n >= TIGHT:
		tight = c
		return "tight"
	return "wrong"


## Any ring on a neck: it chokes.
func neck_bound() -> int:
	for k in circles.size():
		if circles[k]["kind"] == "neck":
			for j in on_circle(k):
				if not (rings[j]["kind"] == "shared" and rings[j]["slack"]):   # a slack ring doesn't choke
					return int(circles[k]["dog"])
	return -1


## Each frame: the dog jerks with its mood (an angry dog hard enough to pull the rope from your hand);
## praise steadies it. Returns "slipped" when the running end is pulled out of your hand.
func step(dt: float, angry: bool) -> String:
	calm = maxf(0.0, calm - dt)
	var size := (16.0 if angry else 6.0) * (0.25 if calm > 0.0 else 1.0)
	_jerk_t -= dt
	var out := ""
	if _jerk_t <= 0.0:
		_jerk_t = rng.randf_range(0.6, 1.8) * (0.7 if angry else 1.3)
		var kick := Vector2.from_angle(rng.randf() * TAU) * size * rng.randf_range(0.5, 1.0)
		jerk = kick
		if angry and calm <= 0.0 and grabbed >= 0 and rng.randf() < 0.35:
			release()
			out = "slipped"
	jerk = jerk.lerp(Vector2.ZERO, clampf(dt * 4.0, 0.0, 1.0))
	return out


func praise() -> void:
	calm = 6.0
