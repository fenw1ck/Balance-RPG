class_name GameSettings
extends RefCounted
## Player settings (owner, 15 Dec 2026), shown on the bag's Settings tab: the controls, and whether key
## prompts show (they always show while training). Saved to user://settings.cfg.

const PATH := "user://settings.cfg"
const SLED_CONTROLS := [
	["Ride the left / right runner (the inside one on turns; one uphill)", "A / D"],
	["Knock the drag mat off its hook", "W"],
	["Press the drag mat (when it is down)", "hold S"],
	["Step off and run behind the sled; keep running (watch the stamina bar)", "Space, then tap Space"],
	["Eat the best food in the bag (quick eat)", "H, or the Eat button"],
	["Ice teeth: the \"I said STOP\" brake", "hold X"],
	["Snow hook (the parking brake): set when stopped, or pull", "R"],
	["Haw / gee (left / right)", "Q / E, or left / right click"],
	["Hike / whoa", "F, or middle click"],
	["On by", "Space when the prompt shows"],
	["Duck", "C"],
	["Tip the sled on its side / right it (low logs)", "T"],
	["Call a stop (the cook stop), while moving", "hold Shift, or hold the right mouse button"],
	["Clear an obstacle; the cook stop's steps", "Shift (or Enter)"],
	["Praise / scold (the dog that just did right, or is misbehaving; or a dog you clicked)", "1 / 2"],
	["Hooking up: bring out the next dog; pull the slipped clove hitch off the post", "Shift (or Enter)"],
	["Walking a dog to the line: lean against its pull", "mouse, arrows, finger or stick"],
	["Clipping the snap to the harness loop", "aim, then click, tap, Space or trigger"],
	["Clear a downed tree (ax) or stones (pickaxe), stopped beside them: six strikes", "Shift (or Enter)"],
	["Knot: take hold (left hand the standing part, right hand the running end)", "click the end (or any knot key)"],
	["Knot: throw the end over the post / the other way round", "E / Q"],
	["Knot: overhand / underhand", "W / S"],
	["Knot: fold a bight with the left hand, moving left / right", "A / D"],
	["Tangle: walk up and down the line (no dog held)", "W / S (or up / down)"],
	["Tangle: hold the dog beside you (again: its partner) / put it down", "Space / Esc"],
	["Tangle, dog held: pass the running end over / under", "W / S, or drag into the wedge"],
	["Tangle, dog held: unwind a turn counterclockwise / clockwise", "Q / E, or carry the end round the leg"],
	["Tangle: undo a twist", "Z"],
	["Tangle: stake the lead dog", "K"],
	["Tangle: walk the held dog to a tree (short tree line) / let it go", "hold Space / L"],
	["The bag (time stops)", "I or Tab, or the Bag button"],
]
## Controller and touch (owner, 16 Dec 2026: controls throughout): [what, controller, touch]
const PAD_CONTROLS := [
	["Hike / whoa", "A", "Hike/Whoa"],
	["The Shift action (bring out a dog, the hitch, ax, the cook stop's steps)", "B", "Do it"],
	["Snow hook", "X", "Hook"],
	["Duck", "Y", "Duck"],
	["Ride the left / right runner", "LB / RB", "-"],
	["Haw / gee / easy", "D-pad left / right / up", "Haw / Gee / Easy"],
	["Knock the drag mat off its hook / press it", "D-pad down / hold RT", "hold Brake"],
	["Ice teeth (the I said STOP brake)", "hold LT", "-"],
	["On by", "Back", "On by"],
	["Praise / scold", "L3 / R3 (press a stick)", "Good dog / No! (tap a dog first to aim)"],
	["The bag (time stops)", "Start; in it LB / RB tabs, D-pad moves, A chooses, B closes", "Bag"],
	["Walking a dog to the line: lean against its pull", "left stick", "drag a finger"],
	["Clipping the snap to the harness loop", "aim with the stick, RT", "tap"],
	["Tangle: walk the line", "left stick up / down", "< Sled / Leaders >"],
	["Tangle: hold the dog beside you / walk it to a tree", "A / hold A", "Hold dog / hold it"],
	["Rope (tangles and knots): take hold, move the hand", "hold RT, left stick", "drag a finger"],
	["Rope: over / under", "D-pad up / down, or the wedge", "into the wedge"],
	["Rope: a turn counterclockwise / clockwise", "D-pad left / right, or circle", "round the rod"],
	["Cook stop: next step / shovel or stir", "B / A", "Do it / -"],
	["Cook stop: meat, fish, rancid meat, rancid fish", "D-pad left, up, right, down", "the buttons shown"],
]
static var controls_view := "keyboard"
static var show_prompts := true
static var sound := true
static var written_sounds := true   # sounds lettered on screen, graphic-novel style (owner)
static var vibration := true        # a phone or controller buzz for a growl or a yelp
static var rope_diagram := false    # the rope lies flat like a diagram, no gravity (owner: a Settings choice)
static var view_3d := true          # owner (22 Dec 2026): the main world shown in 3D (the 2D view kept, a Settings choice)
static var tester := false          # owner (16 Dec 2026): every prerequisite met, the rings open (testing only)
static var hidden := {}              # Practice entries trashed once tested (owner): id -> true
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
		tester = bool(c.get_value("testing", "tester", false))
		view_3d = bool(c.get_value("view", "3d", true))
		hidden = c.get_value("testing", "hidden", {})


static func save() -> void:
	var c := ConfigFile.new()
	c.set_value("controls", "show_prompts", show_prompts)
	c.set_value("sound", "on", sound)
	c.set_value("sound", "written", written_sounds)
	c.set_value("sound", "vibration", vibration)
	c.set_value("controls", "rope_diagram", rope_diagram)
	c.set_value("testing", "tester", tester)
	c.set_value("view", "3d", view_3d)
	c.set_value("testing", "hidden", hidden)
	c.save(PATH)
