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
## The musher (docs/dogsledding.md, Controls): rides the left or right runner (weight on the inside
## runner through a turn), knocks the drag mat off its hook and presses it to brake, stamps the ice teeth
## for a hard stop, sets and pulls the snow hook (the parking brake), steps off to run behind the sled on
## the sprint meter, ducks, calls a stop, and corrects a dog by name ("[name], no").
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
# the musher
var runner := "both"         # "left", "right" or "both": where the musher's weight is
var on_runners := true       # false while running behind the sled
var brake_down := false      # the drag mat knocked off its hook, ready to press
var braking := false         # pressing the drag mat (held)
var teeth := false           # the ice teeth stamped in (held): the "I said STOP" brake
var hook_set := false        # the snow hook in the snow: the parking brake
var meter := 1.0             # the sprint meter, 0..1
var run_left := 0.0          # seconds of running left from the last taps
var ducking := 0.0           # seconds left of a duck
var stop_called := false     # a stop called (the cook stop follows)
var bends := {}              # bends already ridden (by position), so each is judged once
# the dogs: names for "[name], no", and their HP
const NAMES := ["Juniper", "Moxie", "Tundra", "Biscuit", "Sitka", "Pepper", "Kobuk", "Maple"]
var dog_hp := [100, 100, 100, 100, 100, 100, 100, 100]
var events := false          # calm-running events (crabbing) on; the tutorial turns them on
var crabbing := -1           # the dog crabbing now, or -1
var crab_time := 0.0
var next_event := 60.0       # route distance of the next calm-running event
var rng := RandomNumberGenerator.new()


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
			if hook_set:
				say("The team lunges, but the snow hook holds. Pull it (R) to go.")
				return
			if tangled:
				tangled = false
				say("You straighten the lines. Hike! The team surges forward.")
			target = HIKE_SPEED
			stop_called = false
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
		"runner_left", "runner_right":
			var r := "left" if c == "runner_left" else "right"
			if not on_runners:
				on_runners = true
				run_left = 0.0
				say("You hop back onto the %s runner." % r)
			runner = r if runner != r else "both"
		"brake_hook":
			brake_down = not brake_down
			say("You kick the drag mat off its hook: it lies ready under your feet." if brake_down else "You hook the drag mat back up.")
		"step_off":
			if on_runners and not brake_down:
				on_runners = false
				say("You step off the runners and run behind the sled (tap Space to keep running).")
		"run":
			if not on_runners and meter > 0.0:
				run_left = minf(run_left + 0.35, 1.2)
				meter = maxf(0.0, meter - 0.02)
		"snow_hook":
			if hook_set:
				hook_set = false
				say("You pull the snow hook. The team feels the sled come free.")
			elif speed < 0.3:
				hook_set = true
				target = 0.0
				say("You stamp the snow hook 6 inches into the snow: parked.")
				_learn("snow hook")
			else:
				say("The snow hook skips across the snow: stop first, then set it.")
		"duck":
			ducking = 1.0
		"toggle":
			command("whoa" if target > 0.0 else "hike")
		"stop":
			stop_called = true
			command("whoa")
			say("You call a stop. Once the team is down, set the hook and tie them off (the cook stop).")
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


func correct(i: int) -> void:
	# "[name], no": a correction works on the dog that is misbehaving (+10 HP, its neighbours +2)
	if i < 0 or i >= NAMES.size():
		return
	if i == crabbing:
		dog_hp[i] = mini(100, dog_hp[i] + 10)
		for j in [i ^ 1, i - 2, i + 2]:     # its pair partner and the dogs ahead and behind it
			if j >= 0 and j < dog_hp.size():
				dog_hp[j] = mini(100, dog_hp[j] + 2)
		crabbing = -1
		say("%s, no! %s swings back onto the line." % [NAMES[i], NAMES[i]])
		_learn("name, no")
	else:
		say("%s, no! %s looks back at you, puzzled: nothing to correct." % [NAMES[i], NAMES[i]])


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
	speed = move_toward(speed, 0.0 if hook_set else target, rate * dt)
	if braking and brake_down:          # the drag mat: steady braking
		speed = move_toward(speed, 0.0, 5.0 * dt)
	if teeth:                           # the ice teeth: a hard stop, two lines gouged in the trail
		speed = move_toward(speed, 0.0, 11.0 * dt)
	_musher(dt)
	var before := dist
	dist = minf(dist + speed * dt, total_length())
	_hints(before)
	_bends()
	_events(dt)
	_obstacles(before)
	if dist >= total_length() - 0.01:
		finished = true
		speed = 0.0
		say("Back in Crystal. Every lesson: %s. Team %d, sled %d, musher %d." % [
			", ".join(learned), health["team"], health["sled"], health["musher"]])


func _musher(dt: float) -> void:
	ducking = maxf(0.0, ducking - dt)
	if on_runners:
		meter = minf(1.0, meter + 0.12 * dt)
		return
	if run_left > 0.0:
		run_left -= dt
		meter = maxf(0.0, meter - 0.08 * dt)
	elif speed > 0.5:                   # not running and not on the runners: dragged along
		health["musher"] -= 1
		run_left = 0.6
		say("You are being dragged! Tap Space to run, or A/D to hop back on (musher -1).")
	if meter <= 0.0:
		on_runners = true
		run_left = 0.0
		health["musher"] -= 5
		say("Out of breath, you stumble and haul yourself back onto the runners (musher -5).")


func turn_ahead() -> float:
	# The signed turn of the trail over the next 8 m (radians; positive turns left).
	var a := locate(dist)
	var b := locate(minf(dist + 8.0, total_length()))
	if a.is_empty() or b.is_empty():
		return 0.0
	var d0: Vector3 = a["dir"]
	var d1: Vector3 = b["dir"]
	return signf(d0.cross(d1).y) * acos(clampf(d0.dot(d1), -1.0, 1.0))


func _bends() -> void:
	# owner: weight on the inside runner through a turn (turning left, ride the left runner)
	var t := turn_ahead()
	if absf(t) < 0.35 or speed < 4.0:
		return
	var key := int(round(dist / 12.0))
	if bends.has(key) or bends.has(key - 1):
		return
	bends[key] = true
	var inside := "left" if t > 0.0 else "right"
	if runner == inside:
		say("You ride the %s runner through the turn: the sled carves round clean." % inside)
		_learn("inside runner")
	elif runner == "both":
		say("A %s turn: lean onto the %s runner (%s) to carve it." % [inside, inside, "A" if inside == "left" else "D"])
	else:
		health["sled"] -= 5
		say("Wrong runner: the sled skids wide through the %s turn (sled -5). Ride the inside runner." % inside)


func _events(dt: float) -> void:
	# calm running: now and then a dog crabs off the line; "[name], no" puts it back
	if crabbing >= 0:
		crab_time -= dt
		if crab_time <= 0.0:
			dog_hp[crabbing] -= 5
			health["team"] -= 2
			say("%s crabs on and on, tiring itself (team -2). Call %s, no! (%d)." % [NAMES[crabbing], NAMES[crabbing], crabbing + 1])
			crab_time = 6.0
		return
	if not events or speed < 4.0 or dist < next_event or not obstacle_ahead().is_empty() and float(obstacle_ahead()["d"]) - dist < 50.0:
		return
	crabbing = rng.randi() % NAMES.size()
	crab_time = 6.0
	next_event = dist + rng.randf_range(70.0, 120.0)
	say("%s is crabbing, running off the line. Call %s, no! (key %d)." % [NAMES[crabbing], NAMES[crabbing], crabbing + 1])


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
