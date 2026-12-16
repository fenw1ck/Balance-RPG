class_name SledCourse
extends RefCounted
## The first dogsledding map (owner, 15 Dec 2026): a tutorial run out of Crystal with three forks. At
## each fork one branch skips an obstacle and the other teaches how to deal with it, using the
## musher's real commands:
##   Hike  go, or go faster        Whoa  stop          Easy  slow down
##   Gee   take the right fork     Haw   take the left fork
##   On by  keep the team going straight past a distraction
##   Clear  (stopped beside it) move an obstacle off the trail
## Fork 1: haw goes round; gee meets a fallen spruce: Whoa before it, Clear it, Hike on.
## Fork 2: haw goes round; gee crosses an icy creek: take it at Easy, or the sled tips.
## Fork 3: gee goes through the trees; haw passes a moose: On by, or the team veers and tangles.
## Pure logic (no nodes), so tests/sled_test.gd can run it headless; scripts/sled_tutorial.gd draws it.
## Distances in metres, speeds in metres a second; the course runs toward -z.

const HIKE_SPEED := 7.0     # about 25 km/h, a sled dog's trotting-to-loping pace
const EASY_SPEED := 3.0
const ACCEL := 2.5
const BRAKE := 6.0

# Segment polylines (x, y, z). Forks list their two branches; every branch rejoins the trail.
const SEGMENTS := {
	"s0": [Vector3(0, 0, 0), Vector3(0, 0, -30), Vector3(0, 0, -60)],
	"f1_haw": [Vector3(0, 0, -60), Vector3(-12, 0, -80), Vector3(-13, 0, -110), Vector3(0, 0, -130)],
	"f1_gee": [Vector3(0, 0, -60), Vector3(12, 0, -80), Vector3(13, 0, -110), Vector3(0, 0, -130)],
	"s1": [Vector3(0, 0, -130), Vector3(0, 0, -170)],
	"f2_haw": [Vector3(0, 0, -170), Vector3(-14, 0, -190), Vector3(-14, 0, -225), Vector3(0, 0, -245)],
	"f2_gee": [Vector3(0, 0, -170), Vector3(14, 0, -190), Vector3(14, 0, -207), Vector3(14, 0, -225), Vector3(0, 0, -245)],
	"s2": [Vector3(0, 0, -245), Vector3(0, 0, -285)],
	"f3_gee": [Vector3(0, 0, -285), Vector3(12, 0, -300), Vector3(13, 0, -335), Vector3(0, 0, -355)],
	"f3_haw": [Vector3(0, 0, -285), Vector3(-12, 0, -300), Vector3(-13, 0, -335), Vector3(0, 0, -355)],
	"s3": [Vector3(0, 0, -355), Vector3(0, 0, -400)],
}
const ROUTE := ["s0", "fork1", "s1", "fork2", "s2", "fork3", "s3"]
const FORKS := {
	"fork1": {"gee": "f1_gee", "haw": "f1_haw", "skip": "haw", "learn": "gee"},
	"fork2": {"gee": "f2_gee", "haw": "f2_haw", "skip": "haw", "learn": "gee"},
	"fork3": {"gee": "f3_gee", "haw": "f3_haw", "skip": "gee", "learn": "haw"},
}
# Obstacles on the learning branches: where (metres along the branch) and what they teach.
const OBSTACLES := {
	"f1_gee": {"kind": "tree", "at": 0.5},
	"f2_gee": {"kind": "ice", "at": 0.5},
	"f3_haw": {"kind": "moose", "at": 0.5},
}

var choice := {}             # fork -> "gee" or "haw" (set by the commands before the fork)
var dist := 0.0              # metres along the route
var speed := 0.0
var target := 0.0            # the speed the team is working toward
var health := {"musher": 100, "sled": 100, "team": 100}
var learned := []            # lessons done: "gee", "haw", "whoa", "clear", "easy", "on by"
var cleared := {}            # obstacles dealt with (by branch)
var on_by_until := -1.0      # the route distance an On by lasts to
var tangled := false
var finished := false
var messages: Array = []     # lines for the screen, oldest first


func _init() -> void:
	say("Crystal. Your team is in harness and pulling at the line. Hike! to go.")


func say(t: String) -> void:
	messages.append(t)


func seg_length(name: String) -> float:
	var p: Array = SEGMENTS[name]
	var l := 0.0
	for i in range(1, p.size()):
		l += (p[i] - p[i - 1]).length()
	return l


func branch_of(fork: String) -> String:
	# The branch the team takes at a fork: the chosen one, else the skipping one.
	var f: Dictionary = FORKS[fork]
	return f[choice.get(fork, f["skip"])]


func route() -> Array:
	var r := []
	for part in ROUTE:
		r.append(branch_of(part) if FORKS.has(part) else part)
	return r


func total_length() -> float:
	var l := 0.0
	for s in route():
		l += seg_length(s)
	return l


func locate(d: float) -> Dictionary:
	# Segment, metres into it, position and heading at route distance d.
	var acc := 0.0
	var segs := route()
	for s in segs:
		var p: Array = SEGMENTS[s]
		for i in range(1, p.size()):
			var a: Vector3 = p[i - 1]
			var b: Vector3 = p[i]
			var l := (b - a).length()
			if d <= acc + l or (s == segs[-1] and i == p.size() - 1):
				var t := clampf((d - acc) / l, 0.0, 1.0)
				return {"seg": s, "pos": a.lerp(b, t), "dir": (b - a).normalized(), "start": acc - _into(s, i)}
			acc += l
	return {}


func _into(s: String, i: int) -> float:
	var p: Array = SEGMENTS[s]
	var l := 0.0
	for k in range(1, i):
		l += (p[k] - p[k - 1]).length()
	return l


func segment_start(name: String) -> float:
	var acc := 0.0
	for s in route():
		if s == name:
			return acc
		acc += seg_length(s)
	return -1.0


func next_fork() -> String:
	# The next fork ahead of the sled, or "" past the last.
	var acc := 0.0
	for part in ROUTE:
		var s: String = branch_of(part) if FORKS.has(part) else part
		if FORKS.has(part) and acc >= dist - 0.01:
			return part
		acc += seg_length(s)
	return ""


func fork_distance(fork: String) -> float:
	var acc := 0.0
	for part in ROUTE:
		if part == fork:
			return acc
		acc += seg_length(branch_of(part) if FORKS.has(part) else part)
	return -1.0


func obstacle_ahead() -> Dictionary:
	# The obstacle on the branch the team is on or heading into, with its route distance.
	for s in route():
		if OBSTACLES.has(s) and not cleared.has(s):
			var o: Dictionary = OBSTACLES[s].duplicate()
			o["branch"] = s
			o["d"] = segment_start(s) + seg_length(s) * float(o["at"])
			if o["d"] >= dist - 3.0:
				return o
	return {}


func command(c: String) -> void:
	match c:
		"hike":
			if tangled:
				tangled = false
				say("You straighten the lines. Hike! The team surges forward.")
			target = HIKE_SPEED
			_learn("hike")
		"whoa":
			target = 0.0
			say("Whoa! You stand on the brake and the team slows to a stop.")
			_learn("whoa")
		"easy":
			target = EASY_SPEED
			say("Easy... you drag the brake and the team settles to a trot.")
			_learn("easy")
		"gee", "haw":
			var f := next_fork()
			if f == "" or fork_distance(f) - dist > 45.0:
				say("No fork ahead yet. Call %s! as you come to one." % c.capitalize())
				return
			choice[f] = c
			say("%s! Your leaders swing %s at the fork." % [c.capitalize(), "right" if c == "gee" else "left"])
			_learn(c)
		"on by":
			on_by_until = dist + 30.0
			say("On by! The leaders keep their noses on the trail.")
			_learn("on by")
		"clear":
			var o := obstacle_ahead()
			if o.is_empty() or o["kind"] != "tree" or speed > 0.1 or o["d"] - dist > 15.0:
				say("Nothing to clear here. Stop near an obstacle first (Whoa!), then walk up to it.")
				return
			cleared[o["branch"]] = true
			say("You set the snow hook, drag the spruce off the trail and step back on the runners. Hike! when ready.")
			_learn("clear")


func _learn(what: String) -> void:
	if not learned.has(what):
		learned.append(what)


func step(dt: float) -> void:
	if finished:
		return
	# speed toward the target
	if tangled:
		target = 0.0
	var rate := ACCEL if target > speed else BRAKE
	speed = move_toward(speed, target, rate * dt)
	var before := dist
	dist = minf(dist + speed * dt, total_length())
	_hints(before)
	_obstacles(before)
	if dist >= total_length() - 0.01:
		finished = true
		speed = 0.0
		say("Back in Crystal. Every lesson: %s. Team %d, sled %d, musher %d." % [
			", ".join(learned), health["team"], health["sled"], health["musher"]])


func _hints(before: float) -> void:
	var f := next_fork()
	if f != "":
		var fd := fork_distance(f)
		if before < fd - 40.0 and dist >= fd - 40.0:
			var info: Dictionary = FORKS[f]
			var learn: String = info["learn"]
			var what: String = {"fork1": "a fallen spruce", "fork2": "an icy creek", "fork3": "a moose by the trail"}[f]
			say("A fork ahead. %s! leads to %s (a lesson); %s! goes round it." % [learn.capitalize(), what, str(info["skip"]).capitalize()])


func _obstacles(before: float) -> void:
	var o := obstacle_ahead()
	if o.is_empty():
		return
	var d: float = o["d"]
	match o["kind"]:
		"tree":
			if before < d - 30.0 and dist >= d - 30.0:
				say("A spruce lies across the trail ahead. Whoa! before you reach it.")
			if dist >= d - 1.0 and not cleared.has(o["branch"]):
				# hit it
				dist = d - 1.0
				speed = 0.0
				target = 0.0
				health["sled"] -= 25
				health["team"] -= 10
				cleared[o["branch"]] = true
				say("Crash! The team scrambles over the spruce and the sled slams into it (sled -25, team -10). Next time call Whoa! sooner. Hike! to go on.")
		"ice":
			if before < d - 30.0 and dist >= d - 30.0:
				say("The trail drops to an icy creek. Easy! before the ice, or the sled may tip.")
			if before < d and dist >= d:
				cleared[o["branch"]] = true
				if speed > EASY_SPEED + 0.5:
					health["sled"] -= 20
					health["musher"] -= 15
					speed = 0.0
					target = 0.0
					say("The runners skate out on the ice and the sled tips (sled -20, musher -15). You right it. Hike! to go on.")
				else:
					say("Easy across the ice: the runners hold. Hike! to pick up speed.")
		"moose":
			if before < d - 35.0 and dist >= d - 35.0:
				say("A moose by the trail! Call On by! so the team keeps going.")
			if before < d and dist >= d:
				cleared[o["branch"]] = true
				if on_by_until >= d:
					say("On by: the team trots past the moose. Good dogs.")
				else:
					tangled = true
					health["team"] -= 10
					say("The leaders veer toward the moose and the team tangles (team -10). Hike! to straighten out.")
