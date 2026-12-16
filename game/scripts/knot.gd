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

const MOVES := {               # owner: a fixed-screen minigame, so the keys sit under a hand on WASD
	"standing": ["A", "hold the standing part"],
	"running": ["D", "take the running end"],
	"turn_cw": ["E", "a turn round the post, clockwise"],
	"turn_ccw": ["Q", "a turn round the post, counterclockwise"],
	"over": ["W", "pass the running end over (an overhand crossing)"],
	"under": ["S", "pass it under (an underhand crossing)"],
	"bight": ["Space", "fold a bight in the running end"],
}

const RECIPES := {
	"slipped_clove_hitch": {
		"title": "Slipped clove hitch",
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
}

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
		return true
	mistakes += 1
	last_wrong = m
	return false


static func key_for(m: String) -> String:
	return MOVES[m][0] if MOVES.has(m) else ""
