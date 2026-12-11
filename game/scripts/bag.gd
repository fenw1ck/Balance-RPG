extends CanvasLayer
## The bag screen, from the Art-Assets wireframe (wireframes-rpg.html, section 10): top tabs down the
## left edge, the bag's own tabs along the top, a 24-slot grid (the rucksack) and the ledger, which
## answers "where could this go?" for the selected item. Opened with the Bag button, I or Tab;
## closed the same way or with Esc. The three items are the wireframe's samples until items exist.

const TOP := ["Bag", "Wear", "Skills", "People", "Quests", "Codex", "Towns", "Map"]
const SUB := ["All", "Tools", "Food", "Crops and forage", "Fish", "Materials", "Treasures", "Key items"]
const SLOTS := 24
const GOLD := Color("ffd27a")
const INK := Color("fff3d6")
const OTHER := {
	"Wear": "cape (with patches) · walking stick (speed) · hat · coat · boots · rings",
	"Skills": "abilities, shared techniques and professions (Art-Assets wireframe, section 11)",
	"People": "allies: bond level, likes and dislikes, what they are working on, where they are now",
	"Quests": "tracked quest · main story · side quests · festival asks · done",
	"Codex": "species (with archive status) · recipes · knots and techniques · lore and portals",
	"Towns": "each town: homes repaired, people, happiness, health, Grime, quiet or lively",
	"Map": "the world map (M)",
}

var items := [
	{"n": "Rainbow trout", "t": "Fish", "q": "**", "ledger": [
		["Sell", "$ 85 here · $ 120 in the Capital (fish are cheap in Good Road this season)"],
		["Archive", "Good Road species archive: wanted (fish, 3 of 9 donated)"],
		["Gift", "Lee Starbeard loves · Bud Early likes"],
		["Use", "Eat: +25 energy · Cook: trout supper (needs a lemon) · Bait: cut into 4"],
		["Quests", "Closer Look: \"Bring Lee a fresh catch\" · Summer festival: Bon Chance asks for 2"]]},
	{"n": "Iron ore", "t": "Materials", "q": "", "ledger": [
		["Sell", "$ 30 · best in Ruby ($ 34)"], ["Archive", "not needed"], ["Gift", "Ida Knot likes"],
		["Use", "Smelt: iron bar (5 ore) · Repair: ax"], ["Quests", "Repair the Wagon: 10 iron bars"]]},
	{"n": "Wild blueberries", "t": "Crops and forage", "q": "*", "ledger": [
		["Sell", "$ 12 · prices fall after 20 sold this season"], ["Archive", "Codex: species recorded"],
		["Gift", "Bud Early likes · Quinn Tuple dislikes"],
		["Use", "Eat: +8 energy · Cook: blueberry pie · Dry: keeps a season"], ["Quests", "none"]]},
]
var uses: PlantUse  # the plant actions' bag and codex (10 Dec 2026)
var tab := "Bag"
var sub := "All"
var sel := 0
var root := Control.new()
var bg := ColorRect.new()
var shown := false  # hides its Controls, not the layer: a hidden layer's Controls can still take clicks
var body := Control.new()


func _ready() -> void:
	layer = 9
	bg.color = Color(0.07, 0.08, 0.1, 0.94)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	_show(false)
	var left := VBoxContainer.new()
	left.position = Vector2(14, 14)
	left.add_theme_constant_override("separation", 6)
	root.add_child(left)
	for t in TOP:
		var b := Button.new()
		b.text = t
		b.custom_minimum_size = Vector2(84, 40)
		b.pressed.connect(func(): tab = t; _build())
		left.add_child(b)
	var close := Button.new()
	close.text = "X"
	close.custom_minimum_size = Vector2(48, 48)
	close.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	close.position = Vector2(-62, 12)
	close.pressed.connect(func(): _show(false))
	root.add_child(close)
	body.position = Vector2(114, 14)
	root.add_child(body)
	_build()


func toggle() -> void:
	_show(not shown)
	if shown:
		_build()


func _show(on: bool) -> void:
	shown = on
	bg.visible = on
	root.visible = on


func _label(text: String, p: Vector2, col := INK, sz := 14, w := 0.0) -> Label:
	var l := Label.new()
	l.text = text
	l.position = p
	l.add_theme_color_override("font_color", col)
	l.add_theme_font_size_override("font_size", sz)
	if w > 0.0:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(w, 0)
	body.add_child(l)
	return l


func _build() -> void:
	for n in body.get_children():
		n.queue_free()
	if tab != "Bag":
		_label(tab, Vector2(0, 0), GOLD, 22)
		_label(OTHER[tab], Vector2(0, 40), INK, 15, 600)
		if tab == "Codex" and uses:
			var names: Array = uses.sampled.keys().map(func(sp): return PlantUse.SPECIES[sp].name)
			_label("Plants recorded (%d): %s" % [names.size(), ", ".join(names) if names else "none yet"], Vector2(0, 90), GOLD, 15, 600)
		return
	var subs := HBoxContainer.new()
	subs.add_theme_constant_override("separation", 4)
	body.add_child(subs)
	for s in SUB:
		var b := Button.new()
		b.text = s
		b.toggle_mode = true
		b.button_pressed = s == sub
		b.add_theme_font_size_override("font_size", 12)
		b.pressed.connect(func(): sub = s; sel = -1; _build())
		subs.add_child(b)
	var all := items.duplicate()
	if uses:
		for it in uses.bag:
			all.append({"n": it.n, "t": it.t, "q": "", "c": it.c, "ledger": [["Use", "from Bud's farm (plant actions)"]]})
	var shown := all.filter(func(it): return sub == "All" or it.t == sub)
	if sel < 0 or sel >= shown.size():
		sel = 0
	_label("%d slots (rucksack)" % SLOTS, Vector2(0, 44), Color(1, 0.95, 0.84, 0.6), 12)
	var grid := GridContainer.new()
	grid.columns = 6
	grid.position = Vector2(0, 64)
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	body.add_child(grid)
	for k in SLOTS:
		var b := Button.new()
		b.custom_minimum_size = Vector2(70, 70)
		var st := StyleBoxFlat.new()
		st.bg_color = Color(1, 1, 1, 0.06)
		st.border_color = Color("c08a2a") if k == sel and k < shown.size() else Color(1, 1, 1, 0.15)
		st.set_border_width_all(2 if k == sel and k < shown.size() else 1)
		st.set_corner_radius_all(6)
		for nm in ["normal", "hover", "pressed", "disabled", "focus"]:
			b.add_theme_stylebox_override(nm, st)
		b.add_theme_font_size_override("font_size", 11)
		if k < shown.size():
			var it: Dictionary = shown[k]
			b.text = it.n.replace(" ", "\n") + ("\n" + it.q if it.q != "" else "") + (" ×%d" % it.c if it.get("c", 1) > 1 else "")
			if k == sel:
				b.add_theme_color_override("font_color", GOLD)
				b.add_theme_color_override("font_hover_color", GOLD)
			b.pressed.connect(func(): sel = k; _build())
		else:
			b.disabled = true
		grid.add_child(b)
	# the ledger: where could this go?
	var lx := 6 * 76 + 14
	_label("Ledger: where could this go?", Vector2(lx, 44), Color(1, 0.95, 0.84, 0.6), 12)
	if shown.is_empty():
		_label("Nothing here yet.", Vector2(lx, 70))
		return
	var it: Dictionary = shown[sel]
	_label(it.n + ("  " + it.q if it.q != "" else ""), Vector2(lx, 64), GOLD, 18)
	_label(it.t, Vector2(lx, 90), Color("cdb8ff"), 13)
	var y := 116.0
	for row in it.ledger:
		_label(row[0], Vector2(lx, y), GOLD, 13)
		_label(row[1], Vector2(lx, y + 18), INK, 13, 300)
		y += 26 + 18 * ceil(row[1].length() / 42.0)
	var acts := HBoxContainer.new()
	acts.position = Vector2(lx, y + 6)
	body.add_child(acts)
	for a in ["Use", "Give", "Drop", "Track"]:
		var b := Button.new()
		b.text = a
		b.disabled = true  # actions arrive with the item systems
		acts.add_child(b)
