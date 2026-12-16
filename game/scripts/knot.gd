class_name Knot
extends RefCounted
## Knot tying (owner, 16 Dec 2026; docs/roadmap.md, Knot tying). A knot is a recipe of moves, and each
## move is one of the starting terms done with the rope: hold the standing part, take the running end,
## a turn round the post (clockwise or counterclockwise), pass over (an overhand crossing), pass under
## (an underhand crossing), form a bight. The close-up (scripts/knot_view.gd) draws the rope as it is built.
##
## Keys in the close-up (WASD hand): A standing part, D running end, E / Q a turn clockwise /
## counterclockwise, W over, S under, Space a bight, Esc to put the rope down. A finger, a stick or the
## mouse can do the same moves with the rope itself (scripts/rope_rig.gd).

const MOVES := {               # owner (16 Dec 2026): the mouse is the right hand on the running end; the
	# left hand holds the standing part and folds the bight (A / D, the way it moves); E throws the end
	# over the post or leg; W overhand, S underhand
	"standing": ["click", "hold the standing part (your left hand, as you take the end)"],
	"running": ["click", "take the running end (your right hand: the mouse)"],
	"turn_cw": ["E", "throw the end over the post, round it"],
	"turn_ccw": ["Q", "throw it round the other way"],
	"over": ["W", "overhand: the end over the standing part"],
	"under": ["S", "underhand: tuck it under"],
	"bight": ["A / D", "fold a bight with your left hand"],
}


## The knot as keys once taken in hand (owner: a known knot is a key combo, taught after the movements):
## the slipped clove hitch is E W E A S or E W E D S (the bight either way).
func combo_keys(bight_key := "A") -> Array:
	var out: Array = []
	for st in steps():
		if st[0] in ["standing", "running"]:
			continue
		out.append(bight_key if st[0] == "bight" else String(MOVES[st[0]][0]))
	return out


func combo() -> String:
	var a := " ".join(combo_keys("A"))
	var d := " ".join(combo_keys("D"))
	return a if a == d else "%s or %s" % [a, d]


## Which part of learning this knot the player is in: "movements" (step by step, with the ghost), then
## "combo" (the keys taught as one), then "known".
func learning() -> String:
	var t := Knot.times_tied(recipe)
	return "movements" if t == 0 else ("combo" if t < KNOWN_AFTER else "known")


## Taking hold of the running end (a click on it, or the first key): the standing part and the
## running end both, when those come next.
func grab() -> bool:
	var did := false
	while not done and next_move() in ["standing", "running"]:
		step += 1
		did = true
	if did:
		done = step >= steps().size()
	return did

const RECIPES := {
	"slipped_clove_hitch": {
		"title": "Slipped clove hitch",
		"rods": 1,
		"use": "ties the sled's snub line to the post; a pull on the bight undoes it at once",
		"steps": [
			["standing", "Hold the standing part, the line from the sled, still against your leg."],
			["running", "Take the running end, the free end of the snub line."],
			["turn_cw", "Take a turn round the post, clockwise: across the front, round the back."],
			["over", "Bring the running end across the front, over the first turn: an X."],
			["turn_cw", "A second turn round the post, the same way, below the first."],
			["bight", "Fold a bight in the running end instead of pulling the end through: that is the slip."],
			["under", "Tuck the bight under the X and snug it: pull the bight and the hitch falls away."],
		],
	},
	"round_turn_two_half_hitches": {
		"title": "Round turn and two half hitches",
		"rods": 1,
		"use": "ties a tree line round a trunk: the round turn takes the dog's pull, and it still undoes after",
		"steps": [
			["standing", "Hold the standing part, the line to the dog's collar."],
			["running", "Take the running end."],
			["turn_cw", "Take a turn round the trunk."],
			["turn_cw", "And a second, the same way: a round turn. It takes the dog's pull."],
			["over", "Bring the running end over the standing part."],
			["under", "Round it and tuck under itself: one half hitch."],
			["over", "Over the standing part again, further along."],
			["under", "And under: the second half hitch. Snug both up to the turn."],
		],
	},
	"square_lashing": {
		"title": "Square lashing",
		"rods": 2,
		"use": "binds two crossed rods: a splint lashed over the sled's cracked stanchion",
		"steps": [
			["standing", "Hold the standing part against the upright, under the crossbar."],
			["running", "Take the running end."],
			["turn_cw", "A turn round the upright: the start of a clove hitch."],
			["over", "Over the standing part..."],
			["turn_cw", "...and round again: the clove hitch holds the start."],
			["turn_cw", "Wrap: over the crossbar, behind the upright, under the crossbar."],
			["turn_cw", "Wrap again, outside the first."],
			["turn_cw", "And a third wrap: the rods are bound square."],
			["turn_ccw", "A frapping turn: between the rods, round the wraps, the other way. It tightens them."],
			["turn_ccw", "A second frapping turn, pulled hard."],
			["over", "Finish with a clove hitch on the crossbar: over..."],
			["under", "...and tuck under. Lashed."],
		],
	},
}

static var SAVE := "user://knots.cfg"   # tests point it elsewhere
const KNOWN_AFTER := 2         # tied twice without help: the knot is known, and the hints go (owner)
static var tied := {}
static var _loaded := false


static func _load() -> void:
	if _loaded:
		return
	_loaded = true
	var c := ConfigFile.new()
	if c.load(SAVE) == OK:
		tied = c.get_value("knots", "tied", {})


## How many times this knot has been tied.
static func times_tied(r: String) -> int:
	_load()
	return int(tied.get(r, 0))


static func known(r: String) -> bool:
	return times_tied(r) >= KNOWN_AFTER


static func learned(r: String) -> void:
	_load()
	tied[r] = times_tied(r) + 1
	var c := ConfigFile.new()
	c.set_value("knots", "tied", tied)
	c.save(SAVE)

var recipe := ""
var step := 0
var mistakes := 0
var last_wrong := ""
var done := false


func _init(r := "slipped_clove_hitch") -> void:
	recipe = r


func title() -> String:
	return RECIPES[recipe]["title"]


func steps() -> Array:
	return RECIPES[recipe]["steps"]


## What to do next, in words (the tutorial shows it; later runs may not).
func hint() -> String:
	return "" if done else steps()[step][1]


func next_move() -> String:
	return "" if done else steps()[step][0]


## A move: true when it is the right one. A wrong one lets the rope slip back a step.
func move(m: String) -> bool:
	if done or not MOVES.has(m):
		return false
	if m == next_move():
		step += 1
		last_wrong = ""
		done = step >= steps().size()
		if done:
			Knot.learned(recipe)
		return true
	mistakes += 1
	last_wrong = m
	return false


static func key_for(m: String) -> String:
	return MOVES[m][0] if MOVES.has(m) else ""
