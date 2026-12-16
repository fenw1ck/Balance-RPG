class_name GameSettings
extends RefCounted
## Player settings (owner, 15 Dec 2026), shown on the bag's Settings tab: the controls, and whether key
## prompts show (they always show while training). Saved to user://settings.cfg.

const PATH := "user://settings.cfg"
const SLED_CONTROLS := [
	["Ride the left / right runner (the inside one on turns; one uphill)", "A / D"],
	["Knock the drag mat off its hook", "W"],
	["Press the drag mat (when it is down)", "hold S"],
	["Step off and run behind the sled (drag mat hooked up)", "S, then tap Space"],
	["Ice teeth: the \"I said STOP\" brake", "hold X"],
	["Snow hook (the parking brake): set when stopped, or pull", "R"],
	["Haw / gee (left / right)", "Q / E, or left / right click"],
	["Hike / whoa", "F, or middle click"],
	["On by", "Space when the prompt shows"],
	["Duck", "C"],
	["Tip the sled on its side / right it (low logs)", "T"],
	["Call a stop (the cook stop), while moving", "hold Shift, or hold the right mouse button"],
	["Clear an obstacle; the cook stop's steps", "Shift (or Enter)"],
	["\"[name], no\" (counted from the wheel dogs forward)", "1 to 8"],
	["Hooking up: bring out the next dog; pull the slipped clove hitch off the post", "Shift (or Enter)"],
	["Walking a dog to the line: lean against its pull", "mouse, arrows, finger or stick"],
	["Clipping the snap to the harness loop", "aim, then click, tap, Space or trigger"],
	["Clear a downed tree (ax) or stones (pickaxe), stopped beside them: six strikes", "Shift (or Enter)"],
	["Knot: hold the standing part / take the running end", "A / D"],
	["Knot: a turn round the post (counterclockwise / clockwise)", "Q / E"],
	["Knot: pass over / pass under / fold a bight", "W / S / Space"],
	["Tangle: walk up and down the line (no dog held)", "W / S (or up / down)"],
	["Tangle: hold the dog beside you (again: its partner) / put it down", "Space, or 1 to 8 / Esc"],
	["Tangle, dog held: pass the running end over / under", "W / S, or drag into the wedge"],
	["Tangle, dog held: unwind a turn counterclockwise / clockwise", "Q / E, or carry the end round the leg"],
	["Tangle: undo a twist", "Z"],
	["Tangle: stake the lead dog", "K"],
	["Tangle: walk the held dog to a tree (short tree line) / let it go", "hold Space / L"],
	["The bag (time stops)", "I or Tab, or the Bag button"],
]
static var show_prompts := true
static var sound := true
static var written_sounds := true   # sounds lettered on screen, graphic-novel style (owner)
static var vibration := true        # a phone or controller buzz for a growl or a yelp
static var rope_diagram := false    # the rope lies flat like a diagram, no gravity (owner: a Settings choice)
static var loaded := false


static func ensure_loaded() -> void:
	if loaded:
		return
	loaded = true
	var c := ConfigFile.new()
	if c.load(PATH) == OK:
		show_prompts = bool(c.get_value("controls", "show_prompts", true))
		sound = bool(c.get_value("sound", "on", true))
		written_sounds = bool(c.get_value("sound", "written", true))
		vibration = bool(c.get_value("sound", "vibration", true))
		rope_diagram = bool(c.get_value("controls", "rope_diagram", false))


static func save() -> void:
	var c := ConfigFile.new()
	c.set_value("controls", "show_prompts", show_prompts)
	c.set_value("sound", "on", sound)
	c.set_value("sound", "written", written_sounds)
	c.set_value("sound", "vibration", vibration)
	c.set_value("controls", "rope_diagram", rope_diagram)
	c.save(PATH)
