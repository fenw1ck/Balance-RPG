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
static var SEGMENTS := {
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
static var ROUTE := ["s0", "fork1", "s1", "fork2", "s2", "fork3", "s3"]
static var FORKS := {
	"fork1": {"gee": "f1_gee", "haw": "f1_haw", "skip": "haw", "learn": "gee"},
	"fork2": {"gee": "f2_gee", "haw": "f2_haw", "skip": "haw", "learn": "gee"},
	"fork3": {"gee": "f3_gee", "haw": "f3_haw", "skip": "gee", "learn": "haw"},
}
# Obstacles on the learning branches: where (metres along the branch) and what they teach.
static var OBSTACLES := {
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
var names := ["Snow", "Shoe", "Pot", "Pie", "Mac", "Cheese", "Spark", "Plug"]   # data/litters.json
var dog_hp := [100, 100, 100, 100, 100, 100, 100, 100]
var events := false          # calm-running events (crabbing) on; the tutorial turns them on
var crabbing := -1           # the dog crabbing now, or -1
var crab_time := 0.0
var next_event := 60.0       # route distance of the next calm-running event
var rng := RandomNumberGenerator.new()
# the trail (docs/dogsledding.md, Driving): hazards, hills, the ideal path's upgrades, the expected time
var hazards_on := false      # the tutorial turns these on; the fork lessons run without them in tests
static var HAZARDS := [
	{"seg": "s0", "at": 0.6, "kind": "low_branch"},
	{"seg": "s1", "at": 0.35, "kind": "branches"},
	{"seg": "s1", "at": 0.8, "kind": "rocks"},
	{"seg": "f2_haw", "at": 0.5, "kind": "water"},
	{"seg": "s2", "at": 0.45, "kind": "log"},
	{"seg": "s3", "at": 0.3, "kind": "low_branch"},
]
static var HILLS := [           # (segment, from, to, +1 uphill or -1 downhill)
	{"seg": "s1", "from": 0.05, "to": 0.3, "grade": 1},
	{"seg": "s2", "from": 0.65, "to": 1.0, "grade": -1},
	{"seg": "s3", "from": 0.15, "to": 0.4, "grade": 1},
	{"seg": "s3", "from": 0.55, "to": 0.85, "grade": -1},
]
# The ground's height along the run (the course runs toward -z): the hills above, raised in the snow.
# (z from, z to, height from, height to); level between.
static var RISES := [
	[-132.0, -142.0, 0.0, 3.0],     # s1 uphill
	[-271.0, -285.0, 3.0, 0.0],     # s2 downhill, back to the valley
	[-361.0, -373.0, 0.0, 2.2],     # s3 over a rise
	[-379.75, -393.25, 2.2, 0.0],
]


# ---- courses as data (16 Dec 2026): data/courses/<id>.json; the values above are the tutorial's ----
static var COURSE := "crystal_tutorial"
static var TITLE := "Crystal: the tutorial run"
static var VALLEY_HALF := 42.0          # the valley floor's half width, then the walls rise
static var WALL_HEIGHT := 26.0
static var TOWN_START := true
static var TOWN_END := true
static var FINISH := "Back in Crystal."
static var _TUTORIAL := {}


static func _v3(a) -> Vector3:
	return Vector3(float(a[0]), float(a[1]), float(a[2]))


## Load a course from data/courses/<id>.json into the values every part of the game reads.
static func load_course(id: String) -> bool:
	if _TUTORIAL.is_empty():           # the built-in tutorial, to come back to
		_TUTORIAL = {"SEGMENTS": SEGMENTS, "ROUTE": ROUTE, "FORKS": FORKS, "OBSTACLES": OBSTACLES, "HAZARDS": HAZARDS,
			"HILLS": HILLS, "RISES": RISES, "PICKUPS": PICKUPS, "EXPECTED_TIME": EXPECTED_TIME}
	var txt := FileAccess.get_file_as_string("res://data/courses/%s.json" % id)
	var d = JSON.parse_string(txt) if txt != "" else null
	if not d is Dictionary:
		return false
	var segs := {}
	for k in d["segments"]:
		segs[k] = (d["segments"][k] as Array).map(func(a): return _v3(a))
	SEGMENTS = segs
	ROUTE = d["route"]
	FORKS = d.get("forks", {})
	OBSTACLES = d.get("obstacles", {})
	HAZARDS = d.get("hazards", [])
	HILLS = d.get("hills", [])
	RISES = d.get("rises", [])
	PICKUPS = d.get("pickups", [])
	EXPECTED_TIME = float(d.get("expected_time", 150.0))
	COURSE = id
	TITLE = d.get("title", id)
	VALLEY_HALF = float(d.get("valley_half", 42.0))
	WALL_HEIGHT = float(d.get("wall_height", 26.0))
	TOWN_START = bool(d.get("town_start", true))
	TOWN_END = bool(d.get("town_end", true))
	FINISH = d.get("finish", "Back in Crystal.")
	return true


## The course's lowest z (it runs toward -z) and its height range.
static func z_end() -> float:
	var m := 0.0
	for k in SEGMENTS:
		for p in SEGMENTS[k]:
			m = minf(m, (p as Vector3).z)
	return m


static func ground(z: float) -> float:
	var h := 0.0
	for r in RISES:
		if z <= r[0] and z >= r[1]:
			var t: float = (r[0] - z) / (r[0] - r[1])
			return lerpf(r[2], r[3], t * t * (3.0 - 2.0 * t))
		if z < r[1]:
			h = r[3]
	return h
static var PICKUPS := [         # the ideal path (the lesson branches) is strewn with upgrades
	{"seg": "f1_gee", "at": 0.8, "item": "booties"},
	{"seg": "f2_gee", "at": 0.8, "item": "meat"},
	{"seg": "f3_haw", "at": 0.8, "item": "sprint"},
	{"seg": "s3", "at": 0.6, "item": "pause"},
]
static var EXPECTED_TIME := 150.0  # seconds: about what an average player takes
var passed := {}             # hazards and pickups dealt with (by index key)
var tipped := false          # the sled on its side (to slide under a log)
var overrun := 0.0           # a steep drop: time until the sled can run up on the dogs again
var elapsed := 0.0
var pause_left := 0.0        # a 3-second time pause (an upgrade from the bag)
var meter_max := 1.0
var dog_max := [100, 100, 100, 100, 100, 100, 100, 100]
var bag := {"tree lines": 6, "ax": 1, "pickaxe": 1, "booties": 0, "meat": 1, "fish": 1, "rancid meat": 1, "rancid fish": 0, "pause": 0, "packed food": 2}
var booties_on := false
var hill := 0                # +1 climbing, -1 descending, 0 level
var hill_hit := {}
# the cook stop (owner): tie off, fire, shovel snow, meat in the pot, stir, serve, sleep
var cook := ""               # "" or the stage: hook, tie, fire, snow, meat, stir, serve, sleep, done
var shovels := 0
var food := ""
var sleeping := false
# hooking up (owner): the dogs come out one at a time, screaming and lunging; untie from the post, then
# pull the snow hook before they notice they are loose, or they rip it out: sled and musher hurt, unbalanced
var stage := ""              # "", "hookup" (bringing dogs out), "untie", "pull"
var hooked := [false, false, false, false, false, false, false, false]
var post_tied := false
# by hand (owner, 16 Dec 2026): walk each dog from its circle against its pull, then squeeze it between
# your legs and clip the snap to its harness loop. Off in tests (hookup_next hooks a dog at once).
var by_hand := false
var quiet_finish := false     # the summer passage: no closing text, straight to the vista
var walking := -1            # the dog being walked to the line, or -1
var pull := Vector2.ZERO     # the dog's pull (screen directions: x right, y down)
var pull_time := 0.0
var pull_angle := 0.0          # radians, screen directions; turns at pull_spin rad/s
var pull_spin := 0.0
var pull_strength := 0.8
var leaning := false           # the lean is within the tolerance this moment
var walk_progress := 0.0     # 0..1 to the line
var off_balance := 0.0
var donut: Donut = null      # the untangling puzzle for the pair at hand (owner, 16 Dec 2026), or null
var donut_on := false        # the scene turns it on; the plain W/S/Q/E moves stay for tests and the quick path
var donut_practice := ""     # Practice: a set tangle (leg, neck, two_legs, figure8, two_dogs)
var choke_t := 0.0
var catching := -1           # a dog loose in the yard, to catch (owner: the bar not filled in time), or -1
var walk_time := 0.0         # seconds into walking this dog to the line
var loop_pos := Vector2.ZERO # the harness loop, -1..1 in the clip box
var loop_vel := Vector2.ZERO
var knot_tight := false      # the snow hook pulled first: the team cinched the slipped clove hitch
var knot_work := 0
var strikes := 0             # ax or pickaxe strikes on the obstacle at hand (6 to clear)
var notice := 0.0            # seconds left before the dogs notice they are loose
# the dogs (data/litters.json tutorial_dogs): traits, affinity (0..100), mood
var traits := [[], [], [], [], [], [], [], []]
var affinity := [60, 60, 60, 60, 60, 60, 60, 60]
var mood := ["", "", "", "", "", "", "", ""]    # "" or "angry"
var training := 40           # the team's training level (rises with runs)
const POSITIONS := ["wheel", "wheel", "team", "team", "swing", "swing", "lead", "lead"]
const PREFER := {"lead": ["Loyal", "Adventurous"], "swing": ["Steady", "Quick Learner"],
	"team": ["Friendly", "Peacemaker"], "wheel": ["Freight", "High Energy"]}
var nipping := -1            # the dog that just nipped its partner, or -1
var nip_time := 0.0
var heard := 0                # commands called so far (the scene turns the leaders' ears to them)
var last_heard := ""
var scolded := -1             # the last dog told "[name], no", and how many times anyone has been
var scolded_n := 0
var lesson_fight := false    # the tutorial stages one fight on s1, so every run learns the tangle (owner)
var fought := false
var lesson_hike := false      # the lines just came straight in the lesson: the box says Hike!
var drawn := false           # the team pulled toward a distraction (crabbing toward it)
var on_by_ok := false
# the tangle puzzle (logic first; the 3D jump-rope maze to come): hold one dog at a time, guess each
# crossing over or under (a wrong guess tightens the bind until undone), stake the lead dog first
var puzzle_on := false       # the tutorial plays the puzzle; tests can keep the old one-key fix
var describe := true         # say over or under in words (off where the 3D lines show it)
var crossings: Array = []    # {dog, over (the answer), done, twisted}
var held := -1
var line_at := 0.0           # the musher's place along the gangline in a tangle: 0 the wheel pair .. 3 the leaders
var tree_of := {}            # dog -> the tree it is clipped to (short tree lines with clips, from the bag)
var to_tree := -1            # the tree the held dog is being walked to, or -1
var tree_angry := {}         # dog -> it was angry when clipped on (it may chew through its tree line)
var tie_knot := false        # the tutorial: tie the snub line to the post first (a slipped clove hitch)
var knot: Knot = null
var knot_open := false       # the knot close-up is showing
var knot_goal := ""          # what the knot is for: "post" (hook-up), "tree" (a tree line), "lash" (the sled)
var knot_dog := -1           # the dog being tied to a tree
const LASH_BELOW := 80       # sled health below which a cracked stanchion can be lashed with a splint
var lashed := false          # one splint a run
const LOOP_KINDS := ["overhand", "underhand", "turn"]
var staked := false
var down := -1               # the tangled-down dog (line round its neck): free it first
var down_time := 0.0
var tied_off := [false, false, false, false, false, false, false, false]
var loose := [false, false, false, false, false, false, false, false]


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
				var at := a.lerp(b, t)
				at.y = ground(at.z)
				return {"seg": s, "pos": at, "dir": (b - a).normalized(), "start": acc - _into(s, i)}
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
	heard += 1
	last_heard = c
	if c in ["hike", "toggle"]:
		lesson_hike = false
	match c:
		"hike":
			if stage != "":
				say("Hook the team up first (Shift), untie, then pull the snow hook (R).")
				return
			if puzzle_on and not crossings.is_empty():
				say("Untangle the lines first (hold a dog: its number; then O over or U under).")
				return
			if hook_set:
				say("The team lunges, but the snow hook holds. Pull it (R) to go.")
				return
			if cook != "" and cook != "done":
				say("Finish the stop first (or pull the hook when the team is fed and rested).")
				return
			if cook == "done":
				cook = ""
				sleeping = false
				say("You harness the team. They wake, stretch and scream to go.")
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
			_did_well(6)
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
				say("You step off the runners and run behind the sled (tap Space to keep running; watch the stamina bar).")
		"run":
			if not on_runners and meter > 0.0:
				run_left = minf(run_left + 0.35, 1.2)
				meter = maxf(0.0, meter - 0.02)
		"snow_hook":
			if hook_set and post_tied and stage == "untie":
				hook_set = false
				knot_tight = true
				knot_work = 0
				say("You pull the hook first: the team surges and cinches the slipped clove hitch tight. It won't quick-release now; work it loose (Shift).")
				return
			if hook_set and post_tied:
				say("The post still holds the sled: untie it first (Shift).")
				return
			if hook_set:
				hook_set = false
				if stage == "pull":
					stage = ""
					target = HIKE_SPEED
					_learn("clean start")
					say("You pull the hook and step onto the runners as the team surges away: a clean start.")
					ken("start", 9999.0)
					return
				say("You pull the snow hook. The team feels the sled come free.")
				ken("start", 9999.0)          # owner: he screams it to start
			elif speed < 0.3:
				hook_set = true
				target = 0.0
				say("You stamp the snow hook 6 inches into the snow: parked.")
				_learn("snow hook")
				if cook == "hook":
					cook = "tie"
					say("Now tie the dogs off (Shift): each to its own spot along the line.")
			else:
				say("The snow hook skips across the snow: stop first, then set it.")
		"duck":
			ducking = 1.0
		"toggle":
			command("whoa" if target > 0.0 else "hike")
		"stop":
			if cook != "":
				return
			stop_called = true
			command("whoa")
			cook = "hook"
			say("You call a stop. Once the team has stopped, set the snow hook (R).")
		"tip":
			_tip()
		"cook":
			_cook_next()
		"hookup_next":
			_hookup_next()
		"stake":
			if crossings.is_empty():
				say("Nothing to stake: the lines are straight.")
			elif not staked:
				staked = true
				var before := crossings.size()
				crossings = crossings.filter(func(x): return x["dog"] >= 0)
				say("You stake the lead dog. Now the dogs can only twist round the main line (%d wraps of the main line gone)." % (before - crossings.size()))
				_learn("stake the leader")
		"over", "under", "turn_cw", "turn_ccw":
			_work(c)
		"select":
			select()
		"lead":
			lead_to_tree()
		"undo":
			_undo()
		"tie_off":
			_tie_off()
		"release":
			_release()
		"shovel":
			if cook == "snow":
				shovels += 1
				say("You shovel snow into the pot (%d of 6). It takes a lot of snow to make a little water." % shovels)
				if shovels >= 6:
					cook = "meat"
					say("Water. Now the meat: 1 frozen meat, 2 frozen fish, 3 rancid meat, 4 rancid fish (rancid feeds 50 less).")
			elif cook == "stir":
				shovels += 1
				if shovels >= 3:
					cook = "serve"
					say("The slop steams. Shift to serve it in bowls at each dog's circle.")
		"use_pause":
			if bag["pause"] > 0:
				bag["pause"] -= 1
				pause_left = 3.0
				say("Time pauses for 3 seconds: breathe.")
		"booties":
			if speed > 0.1:
				say("Booties go on only while stopped.")
			elif bag["booties"] > 0 or booties_on:
				if not booties_on:
					bag["booties"] -= 1
				booties_on = true
				say("Bright booties on every paw: no limping on the crust.")
		"on by":
			on_by_until = dist + 30.0
			say("On by! The leaders keep their noses on the trail.")
			_learn("on by")
		"clear":
			var rk := hazard_ahead("rocks", 15.0)
			if not rk.is_empty() and speed < 0.1:   # owner: a stone takes the pickaxe, six strikes
				if bag["pickaxe"] <= 0:
					say("You need a pickaxe to break the stones.")
					return
				strikes += 1
				if strikes < 6:
					say("Pickaxe: strike %d of 6. Chips of stone fly." % strikes)
					return
				strikes = 0
				passed["h%d" % int(rk["i"])] = true
				say("The stones break apart and you kick them off the trail: cleared, for this run and the next.")
				_learn("pickaxe")
				return
			var o := obstacle_ahead()
			if o.is_empty() or o["kind"] != "tree" or speed > 0.1 or o["d"] - dist > 15.0:
				if can_lash():
					start_lash()
					return
				say("Nothing to clear here. Stop near an obstacle first (Whoa!), then walk up to it.")
				return
			if bag["ax"] <= 0:           # owner: a downed tree takes the ax, six strikes
				say("You need an ax to clear the spruce.")
				return
			strikes += 1
			if strikes < 6:
				say("Ax: strike %d of 6. The spruce trunk bites back." % strikes)
				return
			strikes = 0
			cleared[o["branch"]] = true
			say("Six strikes and the trunk parts; you drag the pieces off the trail. Hike! when ready.")
			_learn("clear")


func load_dogs(data: Dictionary) -> void:
	for i in names.size():
		var d: Dictionary = data.get(names[i], {})
		traits[i] = d.get("traits", [])
		affinity[i] = int(d.get("affinity", 60))


func has_trait(i: int, t: String) -> bool:
	return t in traits[i]


func position_bonus(pos: String) -> int:
	# owner-approved rule: a dog matching one of its position's two preferred traits gives the bonus,
	# both gives it doubled; the pair's best dog counts
	var best := 0
	for i in POSITIONS.size():
		if POSITIONS[i] == pos:
			var m := 0
			for t in PREFER[pos]:
				if has_trait(i, t):
					m += 1
			best = maxi(best, m)
	return best


func avg_affinity() -> float:
	var t := 0.0
	for a in affinity:
		t += a
	return t / affinity.size()


func start_hookup() -> void:
	stage = "hookup"
	hooked = [false, false, false, false, false, false, false, false]
	post_tied = true
	hook_set = true
	ken("greeting", 9999.0)
	if tie_knot:              # owner (16 Dec 2026): tie the knot yourself, from its terms
		stage = "tie"
		post_tied = false
		knot = Knot.new("slipped_clove_hitch")
		knot_goal = "post"
		say("The yard. First tie the sled's snub line to the post with a slipped clove hitch (Shift).")
		return
	say("The yard. Bring the dogs out one at a time (Shift), leaders first. They scream and lunge to go.")


func _tied_to_post() -> void:
	knot_open = false
	post_tied = true
	stage = "hookup"
	_learn("knot")
	say("Slipped clove hitch: the sled is tied to the post. Now bring the dogs out (Shift), leaders first.")


## A move in the knot close-up: true when it was the right one. The first move takes hold of the end.
func knot_move(m: String) -> bool:
	if knot == null or (knot_goal == "post" and stage != "tie"):
		return false
	if m in ["standing", "running"]:
		knot.grab()
		return true
	knot.grab()
	var ok := knot.move(m)
	if knot.done:
		match knot_goal:
			"post":
				_tied_to_post()
			"tree":
				knot_open = false
				knot = null
				_tether(knot_dog)
			"practice":
				knot_open = false
				say("Tied: %s. Shift to tie it again; the bag (I), Practice, for another." % knot.title())
			"lash":
				knot_open = false
				knot = null
				lashed = true
				health["sled"] = mini(100, health["sled"] + 20)
				_learn("lash")
				say("Square lashing: the splint is bound over the cracked stanchion (sled +20). Hike! when ready.")
	return ok


func can_lash() -> bool:
	return health["sled"] < LASH_BELOW and not lashed and speed < 0.1 and crossings.is_empty() and stage == "" \
		and cook == "" and not finished


## Lash a splint over a cracked stanchion (owner: knot tying, a lashing round two rods).
func start_lash() -> void:
	if not can_lash():
		return
	knot = Knot.new("square_lashing")
	knot_goal = "lash"
	knot_open = true
	if not tie_knot:              # the quick path: lashed at once
		for st in knot.steps():
			knot_move(st[0])


func _hookup_next() -> void:
	match stage:
		"tie":
			if not by_hand:           # tests and the quick path: tied at once
				_tied_to_post()
				_hookup_next()
				return
			knot_open = true
		"hookup":
			var order := [6, 7, 4, 5, 2, 3, 0, 1]     # leaders first, wheel dogs last
			if by_hand and (walking >= 0 or catching >= 0):
				return
			for i in order:
				if not hooked[i] and by_hand and affinity[i] >= 100:   # owner: full affinity, no minigame
					hooked[i] = true
					say("%s trots to the line at your knee and stands for the harness. Click: clipped in." % names[i])
					if hooked.count(true) == hooked.size():
						stage = "untie"
						say("All eight in. Pull the slipped clove hitch off the post (Shift), then the snow hook (R).")
					return
				if not hooked[i] and by_hand:
					pull = Vector2.ZERO
					walking = i
					walk_progress = 0.0
					walk_time = 0.0
					off_balance = 0.0
					_new_pull()
					say("You take %s by the collar and walk it to the line. It pulls: move against it." % names[i])
					return
				if not hooked[i]:
					hooked[i] = true
					var calm: bool = affinity[i] >= 70
					say("%s clips into the line%s." % [names[i], " and stands, steady, watching you" if calm else ", screaming and lunging to go"])
					if hooked.count(true) == hooked.size():
						stage = "untie"
						say("All eight in. Untie the slipped clove hitch from the post (Shift), then pull the snow hook (R) before they notice.")
					return
		"untie":
			if knot_tight:          # owner: the snow hook first lets the team cinch the knot tight
				knot_work += 1
				if knot_work < 5:
					say("The hitch is cinched tight under the team's pull: you work at it (%d of 5)." % knot_work)
					return
				knot_tight = false
				post_tied = false
				stage = ""
				target = HIKE_SPEED
				health["musher"] -= 5
				runner = "left"
				say("The knot finally gives and the team bolts; you lunge for the handlebar off balance (musher -5). Hitch first, then the hook.")
				return
			post_tied = false
			stage = "pull"
			notice = 3.0 + 2.0 * avg_affinity() / 100.0    # tutorial: 3 to 5 s (owner); calmer dogs notice later
			say("You pull the tail of the slipped clove hitch and it falls free of the post. Only the snow hook holds them now: pull it (R) and get on the runners!")


func _new_pull() -> void:
	# owner (16 Dec 2026): the pull swings round smoothly, never jumps. A low-affinity dog pulls harder
	# and swings faster; now and then it changes which way it is swinging.
	var aff: float = affinity[walking] / 100.0 if walking >= 0 else 0.5
	if pull == Vector2.ZERO:
		pull_angle = rng.randf() * TAU
	pull_strength = 0.6 + 0.6 * (1.0 - aff)
	pull_spin = (1.0 if rng.randf() < 0.5 else -1.0) * rng.randf_range(0.35, 0.9) * (1.4 - aff)
	pull_time = rng.randf_range(1.2, 2.6)
	pull = Vector2.from_angle(pull_angle) * pull_strength


## How far off directly opposite the lean may be and still count (owner: within 8 degrees, wider
## as affinity grows); degrees.
func lean_tolerance(i: int) -> float:
	return 8.0 + 0.3 * float(affinity[i])


func walk_step(counter: Vector2, dt: float) -> void:
	# owner: the dog pulls (say up and left); the player moves the other way (right and down)
	if walking < 0:
		return
	pull_time -= dt
	if pull_time <= 0.0:
		_new_pull()
	pull_angle += pull_spin * dt
	pull = Vector2.from_angle(pull_angle) * pull_strength
	var off := 180.0
	if counter.length() > 0.3:
		off = rad_to_deg(absf(angle_difference(counter.angle(), pull_angle + PI)))
	leaning = off <= lean_tolerance(walking)
	if leaning:
		walk_progress += dt / 2.5
		off_balance = maxf(0.0, off_balance - dt)
	elif off > maxf(60.0, 2.5 * lean_tolerance(walking)):
		off_balance += dt
		if off_balance > 0.7:
			off_balance = 0.0
			walk_progress = maxf(0.0, walk_progress - 0.25)
			health["musher"] -= 2
			say("%s drags you sideways through the snow (musher -2). Lean against the pull." % names[walking])
	if walk_progress >= 1.0 and to_tree >= 0:      # at the tree: the tree line round the trunk, then clipped on
		var i := walking
		walking = -1
		if tie_knot:              # owner: tie it yourself, a round turn and two half hitches round the trunk
			knot = Knot.new("round_turn_two_half_hitches")
			knot_goal = "tree"
			knot_dog = i
			knot_open = true
			say("At the tree: tie the tree line round the trunk, a round turn and two half hitches.")
			return
		_tether(i)
		return
	if walk_progress >= 1.0:      # owner: at the line it is clipped in; the walk is the whole game
		var i := walking
		walking = -1
		hooked[i] = true
		say("Click: %s is clipped in%s." % [names[i], ", standing steady" if affinity[i] >= 70 else " and screaming to go"])
		if hooked.count(true) == hooked.size():
			stage = "untie"
			say("All eight in. Pull the slipped clove hitch off the post (Shift), then the snow hook (R).")
		return
	walk_time += dt
	if to_tree < 0 and walk_time > walk_limit(walking):     # owner: too slow, and the dog gets loose
		catching = walking
		walking = -1
		loop_pos = Vector2(rng.randf_range(-0.5, 0.5), rng.randf_range(-0.5, 0.5))
		loop_vel = Vector2.from_angle(rng.randf() * TAU) * 0.6
		say("%s twists out of your hands and runs loose round the yard! Catch it: click it (tap, trigger)." % names[catching])


## Seconds to fill the bar before the dog gets loose: longer for a dog that likes you.
func walk_limit(i: int) -> float:
	return 6.0 + 6.0 * float(affinity[i]) / 100.0


func catch_step(dt: float) -> void:
	# the loose dog darts round the yard (faster for a low-affinity dog)
	if catching < 0:
		return
	var wob: float = 0.8 + 0.9 * (1.0 - affinity[catching] / 100.0)
	loop_pos += loop_vel * wob * dt
	if absf(loop_pos.x) > 0.8:
		loop_vel.x = -loop_vel.x
	if absf(loop_pos.y) > 0.8:
		loop_vel.y = -loop_vel.y
	loop_pos = loop_pos.clamp(Vector2(-0.8, -0.8), Vector2(0.8, 0.8))
	if rng.randf() < dt * 0.8:
		loop_vel = Vector2.from_angle(rng.randf() * TAU) * 0.6


func catch_try(aim: Vector2) -> bool:
	# aim and click (mouse), drag and tap (touch), stick and trigger (controller): -1..1 in the yard box
	if catching < 0:
		return false
	if aim.distance_to(loop_pos) <= 0.2:
		var i := catching
		catching = -1
		walking = i              # back by the collar: on to the line, the bar where it was
		walk_time = 0.0
		_new_pull()
		say("You catch %s by the collar. On to the line." % names[i])
		return true
	loop_vel = Vector2.from_angle(rng.randf() * TAU) * 0.9
	say("%s dodges you. Again." % names[catching])
	return false


func correct(i: int) -> void:
	# "[name], no": a correction works on the dog that is misbehaving (+10 HP, its neighbours +2)
	if i < 0 or i >= names.size():
		return
	scolded = i
	scolded_n += 1
	if mood[i] == "angry":       # owner: an angry dog ignores the musher
		say("%s, no! %s is angry and doesn't even look at you." % [names[i], names[i]])
		return
	if i == nipping:
		dog_hp[i] = mini(100, dog_hp[i] + 10)
		for j in [i ^ 1, i - 2, i + 2]:
			if j >= 0 and j < dog_hp.size():
				dog_hp[j] = mini(100, dog_hp[j] + 2)
		say("%s, no! %s drops its head and pulls straight again." % [names[i], names[i]])
		nipping = -1
		_learn("name, no")
		_did_well(i)
		return
	if i == crabbing:
		dog_hp[i] = mini(100, dog_hp[i] + 10)
		for j in [i ^ 1, i - 2, i + 2]:     # its pair partner and the dogs ahead and behind it
			if j >= 0 and j < dog_hp.size():
				dog_hp[j] = mini(100, dog_hp[j] + 2)
		crabbing = -1
		say("%s, no! %s swings back onto the line." % [names[i], names[i]])
		_learn("name, no")
		_did_well(i)
	else:
		say("%s, no! %s looks back at you, puzzled: nothing to correct." % [names[i], names[i]])


# ---- praise and scolding (owner, 16 Dec 2026): 1 praise, 2 scold, in place of a key for each dog ----
var picked := -1               # a dog chosen by tapping it (touch) or clicking it: praise and scolding go to it
var good_dog := -1             # the dog that last did right (back in line, a command taken, freed from a tangle)
var good_until := 0.0          # praise lands best within a few seconds of it
var clock := 0.0
var praised_n := 0             # how many times anyone has been praised (the scene's ears read it)
var praised := -1              # the dog last praised (-2: the whole team)
var praise_next := {}          # a dog praised again too soon is only puzzled


# ---- Ken's words (owner, 16 Dec 2026; dialogue/ken.dialogue): a man of few words, on the run as the trainer ----
static var KEN := {}
var ken_said := {}             # moment -> when he last spoke of it (he does not repeat himself)


func ken(moment: String, every := 40.0) -> void:
	if KEN.is_empty():
		var t := FileAccess.get_file_as_string("res://data/ken.json")
		KEN = Lines.merge_into(JSON.parse_string(t) if t != "" else {}, "res://dialogue/ken.dialogue")
	var lines: Array = KEN.get(moment, [])
	if lines.is_empty() or (ken_said.has(moment) and clock < float(ken_said[moment]) + every):
		return
	ken_said[moment] = clock
	say("Ken: \"%s\"" % lines[rng.randi() % lines.size()])


func _did_well(i: int) -> void:
	good_dog = i
	good_until = clock + 5.0


## 1: praise. To the dog you picked, or the one that just did right; otherwise the whole team.
func praise() -> int:
	if donut != null:
		donut.praise()          # owner: praise steadies the dog in your hands
	var i := picked
	if i < 0 and good_dog >= 0 and clock <= good_until:
		i = good_dog
	praised_n += 1
	if i < 0:
		praised = -2
		if clock < float(praise_next.get(-2, 0.0)):
			say("Good dogs! (They have heard it; it means more when they have done something.)")
			return -2
		praise_next[-2] = clock + 30.0
		for k in names.size():
			if mood[k] != "angry":
				affinity[k] = mini(100, affinity[k] + 1)
		say("Good dogs! Tails go up all down the line (affinity +1 each).")
		_learn("praise")
		return -2
	praised = i
	if mood[i] == "angry":
		say("Good %s... %s is too angry to hear it." % [names[i], names[i]])
		return i
	if clock < float(praise_next.get(i, 0.0)):
		say("Good %s! %s glances back: yes, it heard you the first time." % [names[i], names[i]])
		return i
	praise_next[i] = clock + 6.0
	var just_did := i == good_dog and clock <= good_until
	var gain := 5 if just_did else 2
	affinity[i] = mini(100, affinity[i] + gain)
	if just_did:
		say("Good %s! Right when it mattered: %s's tail goes up (affinity +%d)." % [names[i], names[i], gain])
	else:
		say("Good %s! (affinity +%d)" % [names[i], gain])
	good_dog = -1
	_learn("praise")
	return i


## 2: scold. To the dog you picked, or the one misbehaving (a nip, crabbing, an angry dog).
func scold() -> int:
	var i := picked
	if i < 0:
		if nipping >= 0:
			i = nipping
		elif crabbing >= 0:
			i = crabbing
		else:
			for k in names.size():
				if mood[k] == "angry":
					i = k
					break
	if i < 0:
		scolded_n += 1
		scolded = -2
		for k in names.size():
			affinity[k] = maxi(0, affinity[k] - 1)
		say("No! The whole team flinches: nobody was doing anything (affinity -1 each). Scold the dog that is.")
		return -2
	correct(i)
	return i


func _learn(what: String) -> void:
	if not learned.has(what):
		learned.append(what)


func step(dt: float) -> void:
	clock += dt
	if donut != null and held >= 0:
		if donut.step(dt, mood[held] == "angry") == "slipped":
			say("%s jerks the rope out of your hand. Praise steadies it (1)." % names[held])
		var nb := donut.neck_bound()
		choke_t += dt if nb >= 0 else 0.0
		if nb >= 0 and choke_t >= 2.0:      # a ring on a neck chokes: the neck first (owner)
			choke_t = 0.0
			dog_hp[nb] = maxi(0, dog_hp[nb] - 1)
	if health["musher"] <= 45:      # Ken, when the cold and the knocks have taken a toll on the musher
		ken("cold", 90.0)
	if finished:
		return
	if pause_left > 0.0:
		pause_left -= dt
		return
	if stage == "pull":
		notice -= dt
		if notice <= 0.0:          # they noticed: the hook rips out
			stage = ""
			hook_set = false
			target = HIKE_SPEED
			health["sled"] -= 10
			health["musher"] -= 10
			runner = "left"
			say("Too slow! The team notices, rips the hook out and bolts; you grab the handlebar off balance (sled -10, musher -10).")
	if stage == "hookup":
		catch_step(dt)
	if stage != "":
		return
	if down >= 0:
		down_time -= dt
		if down_time <= 0.0:
			dog_hp[down] -= 30
			health["team"] -= 10
			say("%s is choking on the line! (-30 HP). Free %s first: hold %s (%d)." % [names[down], names[down], names[down], down + 1])
			down_time = 6.0
	elapsed += dt
	# speed toward the target
	if tangled:
		target = 0.0
	var want := 0.0 if hook_set else target
	hill = hill_at(dist) if hazards_on else 0
	var steep := absi(hill) >= 2          # an expert pitch (the Steps, a climb out of the valley)
	if hill > 0:                        # uphill: slow, unless the musher takes weight off: running behind
		if not on_runners and run_left > 0.0:   # (most), or riding one runner (owner: less drag)
			want *= 0.7 if steep else 0.85
		elif runner != "both":
			want *= 0.45 if steep else 0.65
		else:
			want *= 0.28 if steep else 0.5
	elif hill < 0 and want > 0.0:       # downhill: the sled runs up on the dogs
		want *= 1.8 if steep else 1.35
	if hill < 0 and steep:              # a steep drop: the sled wants to run; it must be held back
		speed = minf(speed + 2.2 * dt, 14.0)
		overrun -= dt
		if speed > 9.0 and not (braking and brake_down) and not teeth and overrun <= 0.0:
			overrun = 1.2
			health["sled"] -= 6
			for w in [0, 1]:
				dog_hp[w] = maxi(1, dog_hp[w] - 6)
			say("The sled runs up on the wheel dogs! Drag mat (hold S) or ice teeth (X) on a steep drop (sled -6, wheel dogs -6).")
			if speed > 12.0 and not tipped:
				_tip()
	if tipped:
		want = minf(want, 2.0)
	var rate := ACCEL * (1.0 + 0.2 * position_bonus("wheel")) if want > speed else BRAKE
	speed = move_toward(speed, want, rate * dt)
	if braking and brake_down:          # the drag mat: steady braking
		speed = move_toward(speed, 0.0, 5.0 * dt)
	if teeth:                           # the ice teeth: a hard stop, two lines gouged in the trail
		speed = move_toward(speed, 0.0, 11.0 * dt)
	_musher(dt)
	var before := dist
	dist = minf(dist + speed * dt, total_length())
	_hints(before)
	if hazards_on:
		_hazards(before)
	_bends()
	_events(dt)
	_obstacles(before)
	if dist >= total_length() - 0.01:
		finished = true
		speed = 0.0
		if elapsed < EXPECTED_TIME:
			for i in dog_max.size():
				dog_max[i] += 10
			say("Under the expected time (%d s): every dog +10 HP." % int(EXPECTED_TIME))
		if quiet_finish:               # the summer passage goes straight to the vista (owner, 17 Dec 2026)
			return
		say("%s Every lesson: %s. Team %d, sled %d, musher %d." % [FINISH,
			", ".join(learned), health["team"], health["sled"], health["musher"]])
		say("Ken's place is by the gate booth to the pass: he has dogs for sale (Shift to go).")


func hill_at(d: float) -> int:
	for h in HILLS:
		var a := segment_start(h["seg"])
		if a < 0.0:
			continue
		var l := seg_length(h["seg"])
		if d >= a + l * float(h["from"]) and d <= a + l * float(h["to"]):
			return int(h["grade"])
	return 0


func hazard_d(h: Dictionary) -> float:
	var a := segment_start(h["seg"])
	return -1.0 if a < 0.0 else a + seg_length(h["seg"]) * float(h["at"])


func hazard_ahead(kind: String, within: float) -> Dictionary:
	if not hazards_on:
		return {}
	for i in HAZARDS.size():
		var h: Dictionary = HAZARDS[i]
		var d := hazard_d(h)
		if h["kind"] == kind and d >= 0.0 and not passed.has("h%d" % i) and d - dist <= within and d >= dist - 1.5:
			return {"i": i, "d": d}
	return {}


func _hazards(before: float) -> void:
	for i in HAZARDS.size():
		var h: Dictionary = HAZARDS[i]
		var d := hazard_d(h)
		var k := "h%d" % i
		if d < 0.0 or passed.has(k):
			continue
		if before < d - 45.0 and dist >= d - 45.0:   # seen from further off
			say({"low_branch": "A low spruce branch hangs over the trail ahead: duck (C)!",
				"branches": "Fallen branches litter the trail: take them at Easy, or the sled bucks.",
				"rocks": "Rocks poke through the snow ahead: slow down, or they gouge the runners.",
				"water": "Standing water over the trail: it soaks the dogs' feet (cold, twice as fast).",
				"log": "A log lies diagonally across the trail at chest height: stop, tip the sled on its side (T), and slide under."}[h["kind"]])
		if h["kind"] == "log":
			if not tipped and dist >= d - 1.0:
				dist = d - 1.0
				if speed > 0.5:
					health["sled"] -= 20
					health["team"] -= 5
					say("Crash! The sled jams under the log (sled -20, team -5). Tip it on its side (T) to slide under.")
				speed = 0.0
				target = 0.0
			elif tipped and dist >= d + 2.0:
				passed[k] = true
				say("The sled slides under on its side. Right it (T).")
				_learn("tip under")
			continue
		if before < d and dist >= d:
			passed[k] = true
			match h["kind"]:
				"low_branch":
					if ducking > 0.0:
						say("You duck under the branch.")
						_learn("duck")
					else:
						health["musher"] -= 10
						say("The branch catches you across the chest (musher -10). Duck sooner (C).")
				"branches":
					if speed > EASY_SPEED + 0.5:
						health["sled"] -= 3
						say("The sled bucks over the branches (sled -3).")
					else:
						say("The runners rattle gently over the branches.")
				"rocks":
					var hurt := 10 if speed > EASY_SPEED + 0.5 else 3
					health["sled"] -= hurt
					say("The rocks gouge the runners (sled -%d)." % hurt)
				"water":
					health["team"] -= 4
					for j in dog_hp.size():
						dog_hp[j] -= 4
					say("The dogs splash through: wet feet, cold at twice the rate (team -4).")
	for i in PICKUPS.size():
		var p: Dictionary = PICKUPS[i]
		var k := "p%d" % i
		var a := segment_start(p["seg"])
		if a < 0.0 or passed.has(k):
			continue
		var d := a + seg_length(p["seg"]) * float(p["at"])
		if before < d and dist >= d:
			passed[k] = true
			match p["item"]:
				"booties":
					bag["booties"] += 4
					say("On the trail: a bag of lime-green booties (+4 sets). Put them on while stopped.")
				"meat":
					bag["meat"] += 2
					say("A cache of frozen meat (+2) for the cook stop.")
				"sprint":
					meter_max += 0.25
					say("Your legs warm up: the sprint meter grows (+25%).")
				"pause":
					bag["pause"] += 1
					say("A moment's calm (+1 time pause in the bag).")
	if hill != 0 and not hill_hit.has(hill_key()):
		if hill < 0 and speed > HIKE_SPEED + 1.5 and not (braking and brake_down) and not teeth:
			hill_hit[hill_key()] = true
			health["team"] -= 5
			say("Downhill too fast: the sled runs up into the wheel dogs (team -5). Hold the drag mat (S) downhill.")


func hill_key() -> int:
	return int(segment_start(locate(dist).get("seg", "s0")))


func _tip() -> void:
	if tipped:
		tipped = false
		say("You heave the sled back onto its runners.")
		return
	if hill < 0 and hazards_on:      # owner: on a steep descent, flip the sled on its side so it drags
		tipped = true
		say("You flip the sled onto its side: it drags and the team slows on the descent.")
		_learn("tip to slow")
		return
	var log := hazard_ahead("log", 12.0)
	if log.is_empty() or speed > 0.3:
		say("Tip the sled when stopped at a low log, or on a steep descent to slow it.")
		return
	tipped = true
	say("You lay the sled on its side. Hike! and it slides under the log.")


func _cook_next() -> void:
	match cook:
		"hook":
			say("Set the snow hook first (R).")
		"tie":
			cook = "fire"
			say("The dogs are tied off along the line. Now a fire (Shift).")
		"fire":
			cook = "snow"
			shovels = 0
			say("The fire catches. Shovel snow into the pot (tap Space).")
		"serve":
			var fresh := not food.begins_with("rancid")
			if fresh:
				ken("fed_well", 0.0)
			for i in dog_hp.size():
				dog_hp[i] = mini(dog_max[i], dog_hp[i] + (150 if fresh else 100))
			health["team"] = mini(100, health["team"] + (20 if fresh else 12))
			bag["packed food"] = maxi(0, bag["packed food"] - 1)
			cook = "sleep"
			say("The dogs wolf the %s slop and curl up in their circles. You eat your packed food. Shift: sleep an hour." % food)
			sleeping = true
		"sleep":
			for i in dog_hp.size():
				dog_hp[i] = mini(dog_max[i], dog_hp[i] + 10)
			health["musher"] = mini(100, health["musher"] + 10)
			cook = "done"
			say("An hour's sleep (+10 HP each). Pull the hook (R) and Hike! when ready.")


func choose_food(n: int) -> void:
	var kinds := ["meat", "fish", "rancid meat", "rancid fish"]
	if cook != "meat" or n < 1 or n > 4:
		return
	var k: String = kinds[n - 1]
	if bag[k] <= 0:
		say("No %s in the bag." % k)
		return
	bag[k] -= 1
	food = k
	cook = "stir"
	shovels = 0
	say("The %s goes in. Stir with the shovel (tap Space)." % k)


func prompt() -> String:
	# The key to press now (shown when key prompts are on: always in training, a setting after)
	match cook:
		"hook": return "[R] set the snow hook" if speed < 0.3 else "hold [S] drag mat to stop"
		"tie": return "[Shift] tie the dogs off"
		"fire": return "[Shift] light the fire"
		"snow": return "tap [Space] shovel snow (%d/6)" % shovels
		"meat": return "[1] meat  [2] fish  [3] rancid meat  [4] rancid fish"
		"stir": return "tap [Space] stir"
		"serve": return "[Shift] serve the slop"
		"sleep": return "[Shift] sleep an hour"
		"done": return "[R] pull the hook, then [F] Hike!"
	if finished:
		return "" if quiet_finish else "[Shift] go to Ken's, by the gate to the pass"
	if stage == "tie":
		return "Tying the slipped clove hitch" if knot_open else "[Shift] tie the snub line to the post: a slipped clove hitch"
	match stage:
		"hookup":
			if walking >= 0:
				return "%s pulls: move the mouse (or arrows, finger, stick) the other way" % names[walking]
			if catching >= 0:
				return "%s is loose: click it (tap, trigger) to catch it" % names[catching]
			return "[Shift] bring out the next dog (%d of 8 hooked)" % hooked.count(true)
		"untie":
			if knot_tight:
				return "[Shift] work the cinched knot loose (%d of 5)" % knot_work
			return "[Shift] pull the slipped clove hitch off the post"
		"pull": return "[R] pull the snow hook NOW (%.1f s)" % maxf(0.0, notice)
	if puzzle_on and not crossings.is_empty():
		if not staked:
			return "[K] stake the lead dog"
		if down >= 0 and held != down:
			if down / 2 == pair_here():
				return "[Space] hold %s: free its neck! (%.0f s)" % [names[down], maxf(0.0, down_time)]
			return "[%s] walk to %s: free its neck! (%.0f s)" % ["W" if down / 2 > pair_here() else "S", names[down], maxf(0.0, down_time)]
		if crossings.any(func(x): return x["twisted"]):
			return "[Z] undo the twist"
		if walking >= 0 and to_tree >= 0:
			return "Walking %s to the tree: lean against its pull" % names[walking]
		if held >= 0 and donut != null:
			return "drag a running end round its circle   [1] steady the dog   (hold Space: to a tree)"
		if held >= 0 and next_crossing(held) >= 0:
			var cx: Dictionary = crossings[next_crossing(held)]
			var what: String = crossing_text(cx) if describe else "%s's %s" % [names[held], ["foreleg", "hind leg", "neck", "back"][int(cx.get("part", 0))]]
			return "%s: drag the end, or [W] [S] [Q] [E]" % what
		for cr in crossings:
			if not cr["done"] and int(cr["dog"]) >= 0:
				var d: int = cr["dog"]
				if d / 2 == pair_here():
					return "[Space] hold %s" % names[d]
				return "[%s] walk to %s" % ["W" if d / 2 > pair_here() else "S", names[d]]
	if nipping >= 0:
		return "[2] %s, no!" % names[nipping]
	if hook_set:
		return "[R] pull the snow hook"
	if tipped:
		return "[T] right the sled" if hazard_ahead("log", 12.0).is_empty() else "[F] Hike! to slide under"
	var lg := hazard_ahead("log", 30.0)
	if not lg.is_empty():
		if speed > 0.3:
			return "hold [S] drag mat (or [X] ice teeth): stop before the log" if brake_down else "[W] drag mat down, then hold [S]"
		return "[T] tip the sled on its side"
	if not hazard_ahead("low_branch", 18.0).is_empty():
		return "[C] duck"
	if not hazard_ahead("rocks", 15.0).is_empty() and speed < 0.1:
		return "[Shift] pickaxe strike %d of 6" % (strikes + 1)
	if crabbing >= 0:
		return "[2] %s, no!" % names[crabbing]
	var o := obstacle_ahead()
	if not o.is_empty():
		var od := float(o["d"]) - dist
		if o["kind"] == "moose" and od < 40.0 and on_by_until < float(o["d"]):
			return "[Space] On by!"
		if o["kind"] == "tree" and od < 30.0:
			return ("[Shift] ax strike %d of 6" % (strikes + 1)) if speed < 0.1 and od < 15.0 else "[F] Whoa!"
		if o["kind"] == "ice" and od < 30.0 and speed > EASY_SPEED + 0.5:
			return "[W] drag mat down, hold [S] to slow"
	var f := next_fork()
	if f != "" and not choice.has(f) and fork_distance(f) - dist < 45.0:
		return "[Q] Haw   [E] Gee"
	if hill > 0:
		return "tap [Space] to step off and run up the hill (watch the stamina bar)"
	if hill < 0:
		return "hold [S] drag mat downhill"
	var t := turn_ahead()
	if absf(t) > 0.35 and speed > 4.0:
		return "[A] left runner" if t > 0.0 else "[D] right runner"
	if knot_open and knot != null:
		return "Tying: %s" % knot.title()
	if can_lash():
		return "[Shift] lash a splint on the cracked stanchion (square lashing)   [F] Hike!"
	if speed < 0.1 and target == 0.0:
		return "[F] Hike!"
	return ""


func _start_tangle(dogs: Array, choking: int) -> void:
	# lines round the dogs involved and their neighbours; unstaked, the main line wraps itself too
	tangled = true
	speed = 0.0
	target = 0.0
	if not puzzle_on:
		return
	crossings = []
	var who := {}
	for d in dogs:
		who[d] = true
		for n in [d ^ 1, d - 2, d + 2]:
			if n >= 0 and n < names.size():
				who[n] = true
	for d in who:
		for k in (2 if dogs.has(d) else 1):
			var part: int = 2 if d == choking and k == 0 else rng.randi() % 4   # the choking dog: its neck first
			if part == 2 and d != choking:
				part = 0
			crossings.append(_wrap(d, part))
	if not staked:
		for k in 2:
			crossings.append(_wrap(-1, 3))
	held = -1
	line_at = 0.0
	to_tree = -1
	down = choking
	down_time = 8.0
	if down >= 0:
		say("%s is down with the line round its neck: free %s first (%d)!" % [names[down], names[down], down + 1])
	say("Tangle! Stake the lead dog (K), walk the line (W/S), hold the dog beside you (Space) and undo each loop by its reverse move.")
	ken("fight" if mood.has("angry") else "tangle", 20.0)


func _wrap(dog: int, part: int) -> Dictionary:
	# owner (16 Dec 2026): each place the line catches a dog is an overhand loop (the running end, the
	# dog's own line, crossing over the standing part, the gangline side), an underhand loop (crossing
	# under), or a turn round the limb (clockwise or not, as you look at it)
	return {"dog": dog, "kind": LOOP_KINDS[rng.randi() % 3], "dir": 1 if rng.randf() < 0.5 else -1,
		"done": false, "twisted": false, "part": part}


## The reverse move that undoes a loop (owner): an overhand loop is undone by passing the running end
## back under, an underhand loop by passing it back over, a turn by unwinding it the opposite way.
static func fix_for(c: Dictionary) -> String:
	match c["kind"]:
		"overhand":
			return "under"
		"underhand":
			return "over"
	return "turn_ccw" if int(c["dir"]) > 0 else "turn_cw"


## Walk along the gangline in a tangle (W/S): 0 beside the wheel dogs, 3 beside the leaders.
func walk_line(dx: float) -> void:
	if walking >= 0:
		return
	line_at = clampf(line_at + dx, 0.0, float(names.size() / 2 - 1))


func pair_here() -> int:
	return clampi(int(round(line_at)), 0, names.size() / 2 - 1)


## Space: hold the dog beside you; again, its partner.
func select() -> void:
	if crossings.is_empty() or walking >= 0:
		return
	var p := pair_here()
	var a := p * 2
	var b := a + 1
	var pick := a
	if held == a:
		pick = b
	elif held == b:
		pick = a
	elif down == b or (next_crossing(a) < 0 and next_crossing(b) >= 0):
		pick = b
	if tied_off[pick] or loose[pick]:
		pick = pick ^ 1
	hold(pick)


## Space held: unclip the held dog from the gangline and walk it to the nearest free tree (the lean
## game, as at hook-up); there it is clipped on with a short tree line.
func lead_to_tree() -> void:
	if held < 0 or walking >= 0:
		return
	if int(bag.get("tree lines", 0)) <= 0:
		say("No tree lines left in the bag.")
		return
	var free := -1
	var best := 99.0
	for t in names.size() - 2:
		if tree_of.values().has(t):
			continue
		var dd := absf(float(t / 2) + 0.25 - float(held / 2))
		if dd < best:
			best = dd
			free = t
	if free < 0:
		say("Every tree has a dog on it.")
		return
	to_tree = free
	walking = held
	walk_progress = 0.0
	off_balance = 0.0
	pull = Vector2.ZERO
	_new_pull()
	say("You unclip %s from the gangline and walk it to a tree: lean against its pull." % names[held])


func crossing_text(c: Dictionary) -> String:
	# what the musher sees at this crossing (the 3D maze will show it; this says it)
	var part: String = ["foreleg", "hind leg", "neck", "back"][int(c.get("part", 0))] if c.has("part") else "leg"
	var who: String = "the main line" if c["dog"] < 0 else names[c["dog"]]
	var what: String = "an overhand loop" if c["kind"] == "overhand" else ("an underhand loop" if c["kind"] == "underhand" else "a %s turn" % ("clockwise" if int(c["dir"]) > 0 else "counterclockwise"))
	return "%s: %s at its %s" % [who, what, part]


func next_crossing(dog: int) -> int:
	for k in crossings.size():
		if crossings[k]["dog"] == dog and not crossings[k]["done"]:
			return k
	return -1


func hold(i: int) -> void:
	if crossings.is_empty():
		return
	if tied_off[i] or loose[i]:
		say("%s is %s." % [names[i], "tied to a tree" if tied_off[i] else "loose"])
		return
	held = i
	line_at = float(i / 2)        # the musher is beside it
	if mood[i] == "angry" and rng.randf() < 0.3:
		health["musher"] -= 5
		say("%s is still angry and bites your arm as you take hold (musher -5). Tie it off (Shift)?" % names[i])
	else:
		say("You hold %s between your knees." % names[i])
	if donut_on:
		_open_donut(i)


## The pair's catches as rings round circles (owner): kept while you work on the same pair.
func _open_donut(i: int) -> void:
	if donut != null and donut.dogs().has(i):
		return
	var catches: Array = crossings.filter(func(x): return not x["done"] and (int(x["dog"]) == i or int(x["dog"]) == (i ^ 1)) \
		and not tied_off[int(x["dog"])] and not loose[int(x["dog"])])
	if catches.is_empty() and donut_practice == "":
		donut = null
		return
	donut = Donut.new()
	if donut_practice != "":
		donut.practice(donut_practice, names)
	else:
		donut.build(catches, names, rng.randi())


## What a drag on the puzzle did (Donut.drag): freed rings, slack, hurt, too tight, solved.
func donut_event(res: String) -> void:
	if donut == null or res == "":
		return
	var dog := held if held >= 0 else 0
	match res:
		"free":
			_did_well(dog)
			say("A ring off.")
		"slack":
			say("Slack in the ring round both: the rings under it can come off now.")
		"half":
			say("Half the figure-eight: now round the other part, the other way.")
		"wrong":
			dog_hp[dog] = maxi(0, dog_hp[dog] - 3)
			say("Wrong way: another wrap, tighter. %s yelps (-3)." % names[dog])
		"tight":
			dog_hp[dog] = maxi(0, dog_hp[dog] - 3)
			say("Too tight to work by hand now: walk %s to a tree (hold Space)." % names[dog])
		"solved":
			var who := donut.dogs()
			for c in crossings:
				if who.has(int(c["dog"])):
					c["done"] = true
			_did_well(dog)
			if who.has(down):
				say("%s gasps and gets up, the line off its neck." % names[down])
				down = -1
			Donut.record_solved()
			donut = null
			say("%s free of the lines." % " and ".join(who.map(func(x): return names[x])))
			_check_untangled()


func _tether(i: int) -> void:
	tree_of[i] = to_tree
	tree_angry[i] = mood[i] == "angry"
	to_tree = -1
	bag["tree lines"] = int(bag["tree lines"]) - 1
	tied_off[i] = true
	mood[i] = ""
	donut = null
	crossings = crossings.filter(func(x): return x["dog"] != i)
	held = -1
	say("You clip %s to the tree with a short tree line, out of the lines and out of the fight." % names[i])
	_check_untangled()


func _work(action: String) -> void:
	# the musher's move on the loop at hand: the reverse move frees it; any other pulls the bind tighter
	var dog := held
	var k := next_crossing(dog) if dog >= 0 else -1
	if k < 0 and not staked:
		k = next_crossing(-1)       # the main line itself
	if k < 0:
		say("Hold a dog first (Space beside it) with a loop left on it.")
		return
	var c: Dictionary = crossings[k]
	if c["twisted"]:
		say("That twist is tightened: undo it first (Z).")
		return
	if action == fix_for(c):
		c["done"] = true
		_did_well(dog)
		say("Free: %s." % crossing_text(c))
		if dog == down and next_crossing(dog) < 0:
			down = -1
			say("%s gasps and gets up, the line off its neck." % names[dog])
		_check_untangled()
	else:
		c["twisted"] = true
		dog_hp[maxi(dog, 0)] -= 2
		say("Wrong way: the bind tightens. Undo it (Z) to get back to where you were.")
		if not staked:
			crossings.append(_wrap(-1, 3))


func _undo() -> void:
	for cr in crossings:
		if cr["twisted"]:
			cr["twisted"] = false
			say("You undo the twist: back to where you were.")
			return


func _tie_off() -> void:
	if held < 0:
		return
	tied_off[held] = true
	mood[held] = ""
	donut = null
	crossings = crossings.filter(func(x): return x["dog"] != held)
	say("You tie %s to a tree with a short line, out of the fight." % names[held])
	held = -1
	_check_untangled()


func _release() -> void:
	if held < 0:
		return
	donut = null
	var i := held
	held = -1
	crossings = crossings.filter(func(x): return x["dog"] != i)
	if has_trait(i, "Friendly") and has_trait(i, "Loyal"):
		say("You let %s go; Friendly and Loyal, it sits by the sled and waits." % names[i])
	elif mood[i] == "angry" and rng.randf() < 0.8:
		health["team"] -= 10
		say("You let %s go, still angry: free of the lines, it attacks the team with the advantage (team -10)." % names[i])
		loose[i] = true
	else:
		loose[i] = true
		say("You let %s go and it wanders off%s." % [names[i], " at a run: it will take treats to catch" if has_trait(i, "Adventurous") or has_trait(i, "High Energy") else ""])
	_check_untangled()


func _check_untangled() -> void:
	if crossings.any(func(x): return not x["done"]):
		return
	crossings = []
	tangled = false
	held = -1
	down = -1
	donut = null
	for i in tree_of:          # unclip the dogs from the trees: the tree lines back in the bag, unless chewed
		if tree_angry.get(i, false) and rng.randf() < 0.35:
			say("%s chewed through its tree line: one fewer in the bag." % names[i])
		else:
			bag["tree lines"] = int(bag["tree lines"]) + 1
	tree_of = {}
	tree_angry = {}
	for i in mood.size():
		mood[i] = ""
	tied_off = [false, false, false, false, false, false, false, false]
	loose = [false, false, false, false, false, false, false, false]
	staked = false
	say("The lines are straight. Every dog back in its place. Hike! when ready.")
	lesson_hike = lesson_fight
	_learn("untangle")


func _musher(dt: float) -> void:
	ducking = maxf(0.0, ducking - dt)
	if on_runners:
		meter = minf(meter_max, meter + 0.12 * dt)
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
	# the tutorial's staged fight (owner, 16 Dec 2026): Shoe nips Snow, Snow snaps back, the lines tangle
	if lesson_fight and not fought and puzzle_on and crossings.is_empty() and speed > 2.0 \
			and dist >= hazard_d({"seg": "s1", "at": 0.55}):
		fought = true
		nipping = -1
		crabbing = -1
		mood[0] = "angry"
		mood[1] = "angry"
		health["team"] -= 5
		say("Shoe nips Snow and Snow snaps back: a fight! The team piles up and the lines tangle (team -5).")
		_start_tangle([1, 0], 0)
		return
	# calm running: now and then a dog crabs off the line; "[name], no" puts it back
	if nipping >= 0:
		nip_time -= dt
		if nip_time <= 0.0:           # not corrected: the nip becomes a fight
			var a := nipping
			var b := a ^ 1
			nipping = -1
			mood[a] = "angry"
			mood[b] = "angry"
			health["team"] -= 5
			fought = true
			say("%s and %s are fighting! The lines tangle round them (team -5)." % [names[a], names[b]])
			_start_tangle([a, b], b)
		return
	if crabbing >= 0:
		crab_time -= dt
		if crab_time <= 0.0:
			dog_hp[crabbing] -= 5
			health["team"] -= 2
			say("%s crabs on and on, tiring itself (team -2). Call %s, no! (%d)." % [names[crabbing], names[crabbing], crabbing + 1])
			crab_time = 6.0
		return
	if not events or speed < 4.0 or dist < next_event or not obstacle_ahead().is_empty() and float(obstacle_ahead()["d"]) - dist < 50.0:
		return
	next_event = dist + rng.randf_range(70.0, 120.0)
	var nip_chance := 0.5 * (1.0 - 0.25 * position_bonus("team"))
	if rng.randf() < nip_chance:
		nipping = rng.randi() % names.size()
		if avg_affinity() >= 85 and mood[nipping] != "angry":   # high affinity: they nip only when Angry
			return
		nip_time = 4.0
		say("%s nips %s! Correct it fast: %s, no! (2)." % [names[nipping], names[nipping ^ 1], names[nipping]])
		ken("nip", 30.0)
		return
	crabbing = rng.randi() % names.size()
	crab_time = 6.0
	next_event = dist + rng.randf_range(70.0, 120.0)
	say("%s is crabbing, running off the line. Call %s, no! (2)." % [names[crabbing], names[crabbing]])


func _hints(before: float) -> void:
	var f := next_fork()
	if f != "":
		var fd := fork_distance(f)
		if before < fd - 40.0 and dist >= fd - 40.0:
			var info: Dictionary = FORKS[f]
			if info.has("hint"):          # a course file's own words for its fork
				say("A fork ahead. " + String(info["hint"]))
				return
			var learn: String = info["learn"]
			var what: String = {"fork1": "a fallen spruce", "fork2": "an icy creek", "fork3": "a moose by the trail"}.get(f, "the other way")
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
			drawn = dist >= d - 35.0 and dist < d   # the dogs crab toward the encounter
			if before < d and dist >= d:
				cleared[o["branch"]] = true
				drawn = false
				var angry_dog := mood.find("angry")
				var lead_bonus := 10 * position_bonus("lead")
				if on_by_until >= d and angry_dog >= 0:
					tangled = true
					health["team"] -= 10
					say("On by! But %s is angry and ignores it, lunging for the moose; the team tangles (team -10)." % names[angry_dog])
					if puzzle_on:
						_start_tangle([angry_dog, angry_dog ^ 1], -1)
				elif on_by_until >= d and training + lead_bonus >= 30:
					say("On by: the team trots past the moose. Good dogs.")
				elif on_by_until >= d:
					tangled = true
					health["team"] -= 10
					say("On by! The team is too green to hold it (training %d, the moose needs 30); they veer and tangle." % (training + lead_bonus))
				else:
					tangled = true
					health["team"] -= 10
					say("The leaders veer toward the moose and the team tangles (team -10). Hike! to straighten out.")
					if puzzle_on:
						_start_tangle([6, 7, 4], -1)


func untangle_lesson() -> Array:
	# the tutorial's text box for a tangle (owner, 16 Dec 2026): [title, what to do], or [] when none
	if lesson_hike:
		return ["Untangling 5 of 5: Hike!", "The lines are straight and every dog is back in its place. Call Hike! (F) to go on."]
	if crossings.is_empty() or not lesson_fight:
		return []
	if not staked:
		return ["Untangling 1 of 5: stake the lead dog",
			"Press K to stake the lead dog to the snow, or the leaders walk the tangle tighter."]
	if walking >= 0 and to_tree >= 0:
		return ["Untangling 4 of 5: to a tree",
			"Lean into the green zone, opposite %s's red pull, to walk it to the tree." % names[walking]]
	if held < 0:
		var first := down if down >= 0 else -1
		if first < 0:
			for c in crossings:
				if int(c["dog"]) >= 0 and not c["done"]:
					first = int(c["dog"])
					break
		var why := " It's down, line round its neck: free it first." if first == down else ""
		return ["Untangling 2 of 5: walk the line, hold a dog",
			"W and S walk the line to %s; Space holds it.%s" % [names[first], why]]
	if donut != null:
		if donut.tight >= 0:
			return ["Untangling 3 of 5: too tight", "Hold Space to walk %s to a tree." % names[held]]
		if donut.neck_bound() >= 0:
			return ["Untangling 3 of 5: the neck first", "Drag a running end round its circle, the arrow's way. Half a turn on a ring round two parts gives slack."]
		return ["Untangling 3 of 5: %s" % names[held], "Drag a running end round its circle, the arrow's way. The wrong way wraps it tighter."]
	var k := next_crossing(held)
	if crossings.any(func(x): return x["twisted"]):
		return ["Untangling 3 of 5: undo the twist",
			"The wrong move pulled it tight (red). Z undoes it."]
	if k >= 0:     # owner: one short step at a time, so the box never runs off the screen
		var part: String = ["foreleg", "hind leg", "neck", "back"][int(crossings[k].get("part", 0))]
		var how: String = {
			"overhand": "An overhand loop (the end crosses on top). Reverse it: S, or drag the end down-left, under.",
			"underhand": "An underhand loop (the end crosses underneath). Reverse it: W, or drag the end up-left, over.",
			"turn": "A turn round the %s. Carry the end round the other way: Q or E." % part,
		}.get(String(crossings[k].get("kind", "")), "Work the yellow line's running end the reverse way.")
		return ["Untangling 3 of 5: %s's %s" % [names[held], part], how]
	return ["Untangling 4 of 5: the next dog",
		"%s is free. Walk to the next dog caught (Space holds it), or L lets %s go." % [names[held], names[held]]]
