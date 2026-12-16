class_name GameSettings
extends RefCounted
## Player settings (owner, 15 Dec 2026), shown on the bag's Settings tab: the controls, and whether key
## prompts show (they always show while training). Saved to user://settings.cfg.

const PATH := "user://settings.cfg"
const SLED_CONTROLS := [
	["Ride the left / right runner (inside runner through a turn; one runner uphill cuts drag)", "A / D"],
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
	["Call a stop (the cook stop)", "hold Shift, or hold the right mouse button"],
	["Clear an obstacle; the cook stop's steps", "Enter"],
	["\"[name], no\" (counted from the wheel dogs forward)", "1 to 8"],
	["Hooking up: bring out the next dog; pull the slipped clove hitch off the post", "Enter"],
	["Tangle: hold a dog (one at a time)", "1 to 8"],
	["Tangle: the line goes over / under here", "O / U"],
	["Tangle: undo a twist", "Z"],
	["Tangle: stake the lead dog", "K"],
	["Tangle: tie the held dog to a tree / let it go", "Enter / L"],
	["The bag (time stops)", "I or Tab, or the Bag button"],
]
static var show_prompts := true
static var loaded := false


static func ensure_loaded() -> void:
	if loaded:
		return
	loaded = true
	var c := ConfigFile.new()
	if c.load(PATH) == OK:
		show_prompts = bool(c.get_value("controls", "show_prompts", true))


static func save() -> void:
	var c := ConfigFile.new()
	c.set_value("controls", "show_prompts", show_prompts)
	c.save(PATH)
