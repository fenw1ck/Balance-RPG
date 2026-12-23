class_name Bag
extends CanvasLayer
## The bag screen, from the Art-Assets wireframe (wireframes-rpg.html, section 10): top tabs down the
## left edge, the bag's own tabs along the top, a 24-slot grid (the rucksack) and the ledger, which
## answers "where could this go?" for the selected item. Opened with the Bag button, I or Tab;
## closed the same way or with Esc. The three items are the wireframe's samples until items exist.

const TOP := ["Bag", "Saves", "Wear", "Skills", "Characters", "Quests", "Codex", "Towns", "Map", "Practice", "Settings", "Credits"]
const SUB := ["All", "Tools", "Food", "Crops and forage", "Fish", "Clothes", "Materials", "Treasures", "Key items"]
const SLOTS := 24
const GOLD := Color("ffd27a")
const INK := Color("fff3d6")
const OTHER := {
	"Skills": "abilities, shared techniques and professions (Art-Assets wireframe, section 11)",
	"Characters": "everyone in Balance: sorted and filtered by city (owner, 16 Dec 2026)",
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
var quests: Quests
var people: People
var skills: Skills  # techniques, levels and learned skills (10 Dec 2026)
var tech_sel := "Navigation"
signal learned(text: String)
signal ate(item: String)
signal open_saves                    # the Saves tab's button: the save and load screen (owner, 22 Dec 2026: Esc opens the bag, saves are in it)
var tab := "Bag"
var extra: Array = []  # items a scene adds (the sled's booties, food, time pause); "act": [label, Callable]
var sub := "All"
var sel := 0
var root := Control.new()
var bg := ColorRect.new()
var shown := false  # hides its Controls, not the layer: a hidden layer's Controls can still take clicks
var body := Control.new()
var tab_buttons: Array = []
var pad_hint := Label.new()   # the bag on a controller (owner, 16 Dec 2026)
var vitals := Label.new()     # HP and energy while the bag is open (owner, 17 Dec 2026: to see food work)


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
		b.name = "Tab" + t
		b.custom_minimum_size = Vector2(84, 40)
		b.pressed.connect(func(): tab = t; _build())
		left.add_child(b)
		tab_buttons.append(b)
	pad_hint.text = "LB / RB  tabs     D-pad or stick  move     A  choose     B  close"
	pad_hint.add_theme_font_size_override("font_size", 13)
	pad_hint.modulate = Color(1, 1, 1, 0.6)
	pad_hint.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	pad_hint.position = Vector2(14, -28)
	root.add_child(pad_hint)
	var close := Button.new()
	close.text = "X"
	close.custom_minimum_size = Vector2(48, 48)
	close.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	close.position = Vector2(-62, 12)
	close.pressed.connect(func(): _show(false))
	root.add_child(close)
	vitals.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	vitals.position = Vector2(-330, 22)
	vitals.size = Vector2(260, 24)
	vitals.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	vitals.add_theme_font_size_override("font_size", 16)
	vitals.add_theme_color_override("font_color", Color("ff9a8a"))
	root.add_child(vitals)
	body.position = Vector2(114, 14)
	root.add_child(body)
	_build()


func toggle() -> void:
	_show(not shown)
	if shown:
		_build()


## The bag on a controller: LB / RB change tabs, the D-pad or left stick moves between buttons (Godot's
## focus), A presses, B closes. Returns true when it used the button.
func pad(b: int) -> bool:
	if not shown:
		return false
	match b:
		JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER:
			var i := TOP.find(tab)
			i = (i + (1 if b == JOY_BUTTON_RIGHT_SHOULDER else -1) + TOP.size()) % TOP.size()
			tab = TOP[i]
			_build()
			return true
		JOY_BUTTON_B:
			_show(false)
			return true
	return false


func _input(e: InputEvent) -> void:
	if shown and e is InputEventJoypadButton and e.pressed and pad(e.button_index):
		get_viewport().set_input_as_handled()


## Focus for the D-pad: the first button of the tab's page, else the tab's own button.
func _focus_first() -> void:
	if not shown:
		return
	var f := _first_focusable(body)
	if f == null:
		var i := TOP.find(tab)
		if i >= 0 and i < tab_buttons.size():
			f = tab_buttons[i]
	if f:
		f.grab_focus()


func _first_focusable(n: Node) -> Control:
	for c in n.get_children():
		if c.is_queued_for_deletion():
			continue
		if c is BaseButton and (c as Control).visible and not (c as BaseButton).disabled:
			return c
		var f := _first_focusable(c)
		if f:
			return f
	return null


## Every fish to catch: a silhouette until caught; caught, in full, with where and when it bites and the
## record size.
func _fish_book() -> void:
	_label("Fish book: %d of %d caught     Fishing proficiency %d" % [Fishdex.caught.size(), Fishing.FISH.size(), Fishdex.proficiency], Vector2(0, 44), GOLD, 14)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.position = Vector2(0, 70)
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	body.add_child(grid)
	for f in Fishing.FISH:
		var n: String = f[0]
		var got := Fishdex.caught.has(n)
		var cell := Control.new()
		cell.custom_minimum_size = Vector2(160, 92)
		cell.draw.connect(func():
			cell.draw_rect(Rect2(Vector2.ZERO, cell.size), Color(1, 1, 1, 0.08 if got else 0.04))
			Fishdex.draw(cell, Vector2(80, 30), 64.0, n, got))
		var l := Label.new()
		l.text = (n + ("   record %.2f kg" % float(Fishdex.caught[n].record))) if got else "???"
		l.position = Vector2(4, 54)
		l.add_theme_font_size_override("font_size", 11)
		l.add_theme_color_override("font_color", GOLD if got else Color(1, 1, 1, 0.4))
		cell.add_child(l)
		if got:
			var w := Label.new()
			w.text = Fishdex.where_when(n)
			w.position = Vector2(4, 70)
			w.size = Vector2(156, 20)
			w.clip_text = true
			w.add_theme_font_size_override("font_size", 9)
			w.add_theme_color_override("font_color", INK)
			cell.add_child(w)
			cell.tooltip_text = Fishdex.where_when(n)
		grid.add_child(cell)


func _process(_dt: float) -> void:
	if shown:
		var g := GameState.g()
		vitals.text = "HP %d / 100     Energy %d / 100" % [int(g.health), int(g.energy)]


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
	pad_hint.visible = Input.get_connected_joypads().size() > 0
	for k in tab_buttons.size():
		(tab_buttons[k] as Button).modulate = GOLD if TOP[k] == tab else Color.WHITE
	_focus_first.call_deferred()
	if tab == "Characters":
		_characters_tab()
		return
	if tab == "Quests" and quests:
		_label("Quests", Vector2(0, 0), GOLD, 22)
		_label("Track up to three: they show on screen, opposite the minimap (%d tracked)" % quests.tracked.size(), Vector2(120, 6), Color(1, 0.95, 0.84, 0.6), 13)
		var y := 44.0
		for q in Quests.QUESTS:
			if not quests.step.has(q):
				continue
			var done := quests.is_done(q)
			_label(("✓ " if done else "• ") + Quests.QUESTS[q].title + ("  (main)" if Quests.QUESTS[q].main else ""), Vector2(0, y), GOLD if not done else Color(1, 0.95, 0.84, 0.5), 16)
			if not done:      # the quest log (owner, 17 Dec 2026): up to three tracked, shown on screen
				var tb := Button.new()
				var on: bool = q in quests.tracked
				tb.text = "Tracked ✓" if on else "Track"
				tb.position = Vector2(560, y - 4)
				tb.disabled = not on and quests.tracked.size() >= Quests.TRACK_MAX
				tb.pressed.connect(func(): quests.track(q); _build())
				body.add_child(tb)
			y += 24
			if not done:
				_label("   " + quests.current(q), Vector2(0, y), INK, 14, 700)
				y += 26
		y += 10
		_label("The main mission, to come:", Vector2(0, y), Color("cdb8ff"), 14)
		y += 22
		for t in Quests.TO_COME:
			_label("   " + t, Vector2(0, y), Color(1, 0.95, 0.84, 0.55), 13)
			y += 20
		return
	if tab == "Skills" and skills:
		_skills_tab()
		return
	if tab == "Settings":
		_settings_tab()
		return
	if tab == "Wear":
		_wear_tab()
		return
	if tab == "Saves":
		_label("Saves", Vector2(0, 0), GOLD, 22)
		_label("Save your game to a slot, or load one. F5 saves to the autosave slot at any time.", Vector2(0, 40), INK, 15, 600)
		var sb := Button.new()
		sb.name = "OpenSaves"
		sb.text = "Save or load a game"
		sb.custom_minimum_size = Vector2(240, 48)
		sb.position = Vector2(0, 84)
		sb.pressed.connect(func(): open_saves.emit())
		body.add_child(sb)
		return
	if tab == "Credits":
		_credits_tab()
		return
	if tab == "Practice":
		_practice_tab()
		return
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
	if sub == "Fish":            # the fish book (owner, 17 Dec 2026): silhouettes until caught
		_fish_book()
		return
	var all := (items.duplicate() if extra.is_empty() else []) + extra
	if uses:
		for it in uses.bag:
			var led: Array = []
			if it.has("left"):
				led.append(["Keeps", "%d more day%s out of the ice (an ice box with ice stops the clock)" % [it.left, "" if int(it.left) == 1 else "s"]])
			var e := Economy.energy(it.n)
			if e > 0:
				led.append(["Eat", "+%d energy" % e])
			var hh := Economy.heal(it.n)
			if hh > 0:
				led.append(["Eat" if it.n != "Salve" else "Use", "+%d HP (faster than resting)" % hh])
			if Economy.is_fish(it.n):
				led.append(["Cook", "at a fire or the stew pot: grilled fish, fish stew"])
			var pr := Economy.price(it.n, skills)
			if pr > 0:
				var appraised: bool = skills and skills.has("Bargaining and reading people", "Appraisal")
				led.append(["Sell", ("$ %d each in the shipping chest at Bud's farm (paid overnight)" % pr) if appraised else "the shipping chest at Bud's farm (Appraisal shows the price)"])
			all.append({"n": it.n, "t": it.t if it.t != "" else "Food", "q": "", "c": it.c, "ledger": led})
	for item in Wear.state().owned:           # clothes that do something (Wear): hover says what, when equipped
		var on := Wear.is_worn(item)
		all.append({"n": item, "t": "Clothes", "q": "(worn)" if on else "", "c": 1, "tip": Wear.effect(item),
			"ledger": [["When equipped", Wear.effect(item).trim_suffix(" when equipped")], ["What it is", String(Wear.CLOTHES[item].about)],
				["Wearing", "yes" if on else "no (an outfit replaces the one you have on; a pouch goes with any outfit)"]],
			"act": ["Take off" if on else "Equip", func(): Wear.take_off(String(Wear.CLOTHES[item].slot)) if on else Wear.put_on(item)]})
	var shown := all.filter(func(it): return sub == "All" or it.t == sub)
	if sel < 0 or sel >= shown.size():
		sel = 0
	var n_slots := slots()
	_label(("%d slots (rucksack %d + pockets %d)" % [n_slots, SLOTS, Wear.pockets()]) if Wear.pockets() > 0 else "%d slots (rucksack)" % SLOTS, Vector2(0, 44), Color(1, 0.95, 0.84, 0.6), 12)
	var grid := GridContainer.new()
	grid.columns = 6
	grid.position = Vector2(0, 64)
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	body.add_child(grid)
	for k in n_slots:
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
			var icon_sp := ""
			for sp in PlantUse.SPECIES:
				if PlantUse.SPECIES[sp].get("item", "") == it.n:
					icon_sp = sp
			var cs := Thing.crop_sprite(icon_sp, "harvest") if icon_sp != "" else []
			if cs:  # the harvested crop's picture (the art engine's harvest stage)
				b.icon = cs[0]
				b.expand_icon = true
				b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
				b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
			b.text = it.n.replace(" ", "\n") + ("\n" + it.q if it.q != "" else "") + (" ×%d" % it.c if it.get("c", 1) > 1 else "")
			if k == sel:
				b.add_theme_color_override("font_color", GOLD)
				b.add_theme_color_override("font_hover_color", GOLD)
			b.tooltip_text = it.get("tip", "")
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
	if it.has("act"):
		var ub := Button.new()
		ub.text = it.act[0]
		var f: Callable = it.act[1]
		ub.pressed.connect(func(): f.call(); _build())
		acts.add_child(ub)
	for a in ["Eat", "Give", "Drop", "Track"]:
		var b := Button.new()
		b.text = a
		b.disabled = not (a == "Eat" and (Economy.energy(it.n) > 0 or Economy.heal(it.n) > 0) and uses and uses.count(it.n) > 0)
		if a == "Eat":
			b.pressed.connect(func(): ate.emit(it.n); _build())
		acts.add_child(b)


## Settings (owner, 15 Dec 2026): the controls, and the key prompts (always on while training).
## Practice (owner, 16 Dec 2026): every new chunk of the game, opened straight from the bag for testing.
## Which build this is (the browser build writes data/build.json): shown in Practice and Settings, so a
## tester can tell a reload brought the newest one.
## How many things the bag holds: the rucksack's 24 and any pockets in what you wear (Wear).
static func slots() -> int:
	return SLOTS + Wear.pockets()


## The Wear tab: what you have on, and the clothes you own to change into (owner, 22 Dec 2026: Cotyledon's
## tunic and overalls each give 10 more bag slots). Capes, hats, boots and rings come later.
func _wear_tab() -> void:
	_label("Wear", Vector2(0, 0), GOLD, 22)
	var w: Dictionary = Wear.state()
	_label("Bag slots: %d (rucksack %d + %d from what you wear)%s" % [slots(), SLOTS, Wear.pockets(), "  ·  Fire Resistance" if Wear.resists("fire") else ""], Vector2(0, 40), INK, 15, 700)
	var y := 76.0
	for place in Wear.SLOTS:
		_label("Outfit (one at a time)" if place == "outfit" else "Pouch (worn with any outfit)", Vector2(0, y), GOLD, 15)
		y += 26
		var opts: Array = [""] + Array(w.owned).filter(func(i): return Wear.CLOTHES[i].slot == place)
		for item in opts:
			var b := Button.new()
			b.name = "Wear " + (item if item != "" else ("own clothes" if place == "outfit" else "no pouch"))
			var on: bool = Wear.worn(place) == item
			b.text = ("✓ " if on else "") + (item if item != "" else ("Your own clothes" if place == "outfit" else "No pouch")) + (("  (" + Wear.effect(item).trim_suffix(" when equipped") + ")") if item != "" else "")
			b.tooltip_text = Wear.effect(item)
			b.custom_minimum_size = Vector2(420, 38)
			b.position = Vector2(0, y)
			b.pressed.connect(func(): Wear.take_off(place) if item == "" else Wear.put_on(item); _build())
			body.add_child(b)
			y += 44
		y += 8
	if w.owned.is_empty():
		_label("Cotyledon's market sells tunics, overalls and belt pouches (each +10 bag slots); Philip Tank in Ruby sells work clothes with Fire Resistance.", Vector2(0, y), Color(1, 0.95, 0.84, 0.6), 14, 640)
		y += 44
	_label("Later: cape (with patches) · walking stick (speed) · hat · coat · boots · rings", Vector2(0, y + 10), Color(1, 0.95, 0.84, 0.5), 13, 640)


static func build_text() -> String:
	var t := FileAccess.get_file_as_string("res://data/build.json")
	var d = JSON.parse_string(t) if t != "" else null
	if d is Dictionary:
		return "Build %s, %s" % [d.get("commit", "?"), d.get("built", "?")]
	return "Local build"


## Characters (owner, 16 Dec 2026): everyone in Balance (data/characters.json, from the sheet), filtered by
## city (where they live now, or where they would thrive) and sorted by name, city or hearts.
var char_city := "All"
var char_by := "Name"
var char_where := "home"       # "home": where they live now; "best": where they would thrive
static var _chars: Array = []


static func characters() -> Array:
	if _chars.is_empty():
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/characters.json"))
		if d is Dictionary:
			_chars = d["characters"]
	return _chars


func hearts_of(n: String) -> int:
	if n == "Ken Nell":
		return Kennel.hearts()
	if people and people.data.people.has(n):
		return people.hearts(n)
	return 0


## The characters shown: the city filter, then the sort.
func character_rows() -> Array:
	var rows: Array = characters().filter(func(c): return char_city == "All" or String(c[char_where]) == char_city)
	match char_by:
		"City":
			rows.sort_custom(func(a, b): return [String(a[char_where]), String(a["name"])] < [String(b[char_where]), String(b["name"])])
		"Hearts":
			rows.sort_custom(func(a, b): return hearts_of(a["name"]) > hearts_of(b["name"]) or (hearts_of(a["name"]) == hearts_of(b["name"]) and String(a["name"]) < String(b["name"])))
		_:
			rows.sort_custom(func(a, b): return String(a["name"]) < String(b["name"]))
	return rows


func _characters_tab() -> void:
	_label("Characters", Vector2(0, 0), GOLD, 22)
	var cities := ["All"]
	for c in characters():
		var w := String(c[char_where])
		if w != "" and not cities.has(w):
			cities.append(w)
	cities.sort_custom(func(a, b): return a == "All" or (b != "All" and a < b))
	var row := HFlowContainer.new()       # the city filter
	row.position = Vector2(0, 36)
	row.size = Vector2(1000, 30)
	body.add_child(row)
	for c in cities:
		var b := Button.new()
		b.text = c
		b.name = "City " + c
		b.toggle_mode = true
		b.button_pressed = c == char_city
		b.add_theme_font_size_override("font_size", 12)
		b.pressed.connect(func(): char_city = c; _build())
		row.add_child(b)
	var opts := HBoxContainer.new()
	opts.position = Vector2(0, 108)
	body.add_child(opts)
	for w in [["home", "Lives in"], ["best", "Would thrive in"]]:
		var b := Button.new()
		b.text = w[1]
		b.toggle_mode = true
		b.button_pressed = w[0] == char_where
		b.add_theme_font_size_override("font_size", 12)
		b.pressed.connect(func(): char_where = w[0]; char_city = "All"; _build())
		opts.add_child(b)
	var sl := Label.new()
	sl.text = "    Sort:"
	opts.add_child(sl)
	for by in ["Name", "City", "Hearts"]:
		var b := Button.new()
		b.text = by
		b.name = "Sort " + by
		b.toggle_mode = true
		b.button_pressed = by == char_by
		b.add_theme_font_size_override("font_size", 12)
		b.pressed.connect(func(): char_by = by; _build())
		opts.add_child(b)
	var rows := character_rows()
	var count := Label.new()
	count.text = "    %d" % rows.size()
	opts.add_child(count)
	var sc := ScrollContainer.new()
	sc.position = Vector2(0, 146)
	sc.size = Vector2(maxf(600.0, root.size.x - 150.0), maxf(200.0, root.size.y - 180.0))
	body.add_child(sc)
	var list := VBoxContainer.new()
	list.name = "List"
	sc.add_child(list)
	for c in rows:
		var h := hearts_of(c["name"])
		var l := Label.new()
		var where := "lives in %s" % c["home"] if String(c["home"]) != "" else "not yet placed"
		if String(c["best"]) != "" and c["best"] != c["home"]:
			where += " · would thrive in %s" % c["best"]
		l.text = "%s   %s   %s%s" % [c["name"], c["skills"], where, ("   " + "♥".repeat(h)) if h > 0 else ""]
		l.add_theme_font_size_override("font_size", 14)
		l.add_theme_color_override("font_color", GOLD if h > 0 else INK)
		list.add_child(l)


var show_hidden := false


func _practice_tab() -> void:
	GameSettings.ensure_loaded()
	_label("Practice", Vector2(0, 0), GOLD, 22)
	_label(build_text(), Vector2(760, 6), Color(1, 0.95, 0.84, 0.6), 12)
	_label("Each new part of the game, ready to try. The trash hides one you have tested.", Vector2(130, 6), INK, 12)
	var sh := Button.new()
	sh.text = ("Hide the tested ones" if show_hidden else "Show the tested ones (%d)" % GameSettings.hidden.size())
	sh.name = "ShowHidden"
	sh.position = Vector2(560, 34)
	sh.add_theme_font_size_override("font_size", 12)
	sh.pressed.connect(func(): show_hidden = not show_hidden; _build())
	body.add_child(sh)
	var sc := ScrollContainer.new()
	sc.position = Vector2(0, 40)
	sc.size = Vector2(760, maxf(240.0, root.size.y - 70.0))
	body.add_child(sc)
	var col := VBoxContainer.new()
	col.name = "Entries"
	sc.add_child(col)
	for sec in Practice.ENTRIES:
		var rows: Array = (sec[1] as Array).filter(func(e): return show_hidden or not GameSettings.hidden.has(e[0]))
		if rows.is_empty():
			continue
		var head := Label.new()
		head.text = sec[0]
		head.add_theme_color_override("font_color", GOLD)
		head.add_theme_font_size_override("font_size", 17)
		col.add_child(head)
		for e in rows:
			var id: String = e[0]
			var row := HBoxContainer.new()
			col.add_child(row)
			var b := Button.new()
			b.text = e[1]
			b.name = "Try " + id.replace(":", "_")
			b.custom_minimum_size = Vector2(560, 30)
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.modulate = Color(1, 1, 1, 0.5) if GameSettings.hidden.has(id) else Color.WHITE
			b.pressed.connect(func():
				_show(false)
				Practice.start(get_tree(), id))
			row.add_child(b)
			var t := Button.new()          # owner: a trash icon, to put away a chunk once it is tested
			t.text = "↺" if GameSettings.hidden.has(id) else "🗑"
			t.tooltip_text = "Show it again" if GameSettings.hidden.has(id) else "Tested: hide it"
			t.name = "Trash " + id.replace(":", "_")
			t.custom_minimum_size = Vector2(40, 30)
			t.pressed.connect(func():
				if GameSettings.hidden.has(id):
					GameSettings.hidden.erase(id)
				else:
					GameSettings.hidden[id] = true
				GameSettings.save()
				_build())
			row.add_child(t)


## Who made what (owner, 16 Dec 2026): every sound or asset from outside the project, with its
## licence, from data/credits.json.
func _credits_tab() -> void:
	_label("Credits", Vector2(0, 0), GOLD, 22)
	var data = JSON.parse_string(FileAccess.get_file_as_string("res://data/credits.json"))
	if data == null:
		return
	var y := 44.0
	for sec in data["sections"]:
		_label(sec["title"], Vector2(0, y), GOLD, 17)
		y += 30.0
		for it in sec["items"]:
			var line := "%s, by %s" % [it["work"], it["by"]]
			if String(it["where"]) != "":
				line += " (%s)" % it["where"]
			if String(it["licence"]) != "":
				line += ". " + String(it["licence"]) + "."
			_label(it["what"], Vector2(0, y), INK, 14, 1000)
			_label(line, Vector2(20, y + 20), Color(1, 0.95, 0.84, 0.75), 13, 980)
			y += 46.0 + 20.0 * floorf(line.length() / 140.0)
		y += 10.0


func _settings_tab() -> void:
	GameSettings.ensure_loaded()
	_label("Settings", Vector2(0, 0), GOLD, 22)
	_label(build_text(), Vector2(130, 8), Color(1, 0.95, 0.84, 0.6), 12)
	var cb := CheckBox.new()
	cb.text = "Show key prompts (always shown while training)"
	cb.button_pressed = GameSettings.show_prompts
	cb.position = Vector2(0, 40)
	cb.toggled.connect(func(on): GameSettings.show_prompts = on; GameSettings.save())
	body.add_child(cb)
	var snd := CheckBox.new()
	snd.text = "Sounds"
	snd.button_pressed = GameSettings.sound
	snd.position = Vector2(470, 40)
	snd.toggled.connect(func(on): GameSettings.sound = on; GameSettings.save())
	body.add_child(snd)
	var wr := CheckBox.new()
	wr.text = "Written sounds"
	wr.button_pressed = GameSettings.written_sounds
	wr.position = Vector2(580, 40)
	wr.toggled.connect(func(on): GameSettings.written_sounds = on; GameSettings.save())
	body.add_child(wr)
	var vb := CheckBox.new()
	vb.text = "Vibration"
	vb.button_pressed = GameSettings.vibration
	vb.position = Vector2(760, 40)
	vb.toggled.connect(func(on): GameSettings.vibration = on; GameSettings.save())
	body.add_child(vb)
	var tm := CheckBox.new()          # owner (16 Dec 2026): testing an open world without the hours of play
	tm.text = "Tester mode: every prerequisite met, the rings open for fast travel (testing only)"
	tm.name = "Tester"
	tm.button_pressed = GameSettings.tester
	tm.toggled.connect(func(on):
		GameSettings.tester = on
		GameSettings.save()
		if on:
			Practice.meet_prerequisites())
	tm.position = Vector2(560, 0)
	body.add_child(tm)
	var v3 := CheckBox.new()          # owner (22 Dec 2026): the main world in 3D; the 2D view stays a choice
	v3.text = "The main world in 3D (off: the 2D view)"
	v3.name = "View3D"
	v3.button_pressed = GameSettings.view_3d
	v3.position = Vector2(560, 80)
	v3.toggled.connect(func(on):
		GameSettings.view_3d = on
		GameSettings.save()
		var m = get_tree().current_scene
		if m and m.has_method("set_view_3d"):
			m.set_view_3d(on))
	body.add_child(v3)
	var rd := CheckBox.new()
	rd.text = "Rope as a diagram (no gravity)"
	rd.button_pressed = GameSettings.rope_diagram
	rd.position = Vector2(900, 40)
	rd.toggled.connect(func(on): GameSettings.rope_diagram = on; GameSettings.save())
	body.add_child(rd)
	_label("Dogsledding controls", Vector2(0, 84), GOLD, 16)
	for v in [["keyboard", "Keyboard"], ["pad", "Controller and touch"]]:
		var vbtn := Button.new()
		vbtn.text = v[1]
		vbtn.position = Vector2(190 if v[0] == "keyboard" else 290, 80)
		vbtn.toggle_mode = true
		vbtn.button_pressed = GameSettings.controls_view == v[0]
		var which: String = v[0]
		vbtn.pressed.connect(func(): GameSettings.controls_view = which; _build())
		body.add_child(vbtn)
	var y := 116.0
	if GameSettings.controls_view == "pad":
		_label("Controller", Vector2(470, y - 4), GOLD, 13)
		_label("Touch", Vector2(680, y - 4), GOLD, 13)
		y += 22
		for row in GameSettings.PAD_CONTROLS:
			_label(row[0], Vector2(0, y), INK, 13, 460)
			_label(row[1], Vector2(470, y), GOLD, 13, 200)
			_label(row[2], Vector2(680, y), GOLD, 13, 180)
			y += 26
	else:
		for row in GameSettings.SLED_CONTROLS:
			_label(row[0], Vector2(0, y), INK, 13, 470)
			_label(row[1], Vector2(490, y), GOLD, 13)
			y += 24
	_sound_list(Vector2(860, 84))


## Every sound, each with its own play button (owner, 16 Dec 2026), to hear them one at a time.
const SOUNDS := [
	["mixkit/runners", "The runners (Mixkit sliding door; louder and higher with speed)"],
	["mixkit/team_panting_run", "The team panting, running hard"],
	["mixkit/team_panting_rest", "The team panting, slowing on the brakes"],
	["mixkit/team_stop", "The team coming to a stop: up, then away to nothing"],
	["mixkit/team_screaming", "The team screaming to go (assembled; in the game)"],
	["rec/rec_screaming", "be-steele's recording (non-commercial; for comparison)"],
	["mixkit/mixkit_growl", "An angry dog: growl"],
	["mixkit/mixkit_bark", "An angry dog: bark"],
	["freesound/yelp", "A yelp (hurt, caught)"],
	["freesound/whimper_1", "A whimper (one of three)"],
	["freesound/whimper_3", "Another whimper"],
	["mixkit/team_howl", "The team's howl (the finish, camp)"],
	["rec/rec_howl", "be-steele: a moan near a howl"],
	["rec/rec_yip", "be-steele: yips"],
	["res://assets/sounds/building/carpentry.wav", "Kept for later: building (carpentry)"],
	["res://assets/sounds/enemies/swarm_spawn.wav", "Kept for later: a swarm of small enemies spawning"],
	["res://assets/sounds/enemies/collapse.wav", "Kept for later: an enemy collapsing"],
]
var _listen: AudioStreamPlayer = null


func _sound_list(at: Vector2) -> void:
	_label("Sounds (dogsledding)", at, GOLD, 16)
	if _listen == null:
		_listen = AudioStreamPlayer.new()
		add_child(_listen)
	var y := at.y + 30
	for row in SOUNDS:
		var b := Button.new()
		b.text = "Play"
		b.position = Vector2(at.x, y - 3)
		b.custom_minimum_size = Vector2(58, 26)
		b.add_theme_font_size_override("font_size", 12)
		var file: String = row[0] if String(row[0]).begins_with("res://") else "res://assets/sounds/sled/%s.wav" % row[0]
		b.pressed.connect(func():
			if _listen.playing and _listen.stream == load(file):
				_listen.stop()      # a second press stops a long one (the loops play for a few seconds)
				return
			_listen.stream = load(file)
			_listen.play()
			var st: AudioStream = _listen.stream
			get_tree().create_timer(4.0).timeout.connect(func():   # a loop plays four seconds, then stops
				if _listen.stream == st:
					_listen.stop()))
		body.add_child(b)
		_label(row[1], Vector2(at.x + 62, y), INK, 11, 265)
		y += 27
	_label("A loop plays for four seconds; press again to stop. Who made the recordings: the Credits tab.", Vector2(at.x, y + 4), Color(1, 0.95, 0.84, 0.6), 11, 270)


## Skills: the techniques down the left (level, experience, points), the chosen technique's branches
## across. A gold skill is learned; a bright one can be learned now (tap it); a dim one says why not.
const WORKS := ["Navigation › Lodestone needle", "Navigation › Compass", "Navigation › Survey",
	"Growing › Watering can", "Edges › Strop and hone", "Weather reading › Clouds",
	"Weather reading › Red skies and halos", "Weather reading › Frost hollows", "Reading animals › Tracks",
	"Reading animals › Calm", "Reading animals › Taming", "Reading animals › Feeding signs",
	"Measuring and mixing › Standard measures", "Knots and rope › Climbing rope", "Navigation › Dip needle", "Joinery and building › Pegs and joints", "Bargaining and reading people › Haggle", "Bargaining and reading people › Appraisal"]  # the skills that already do something in the game


func _skills_tab() -> void:
	_label("Skills", Vector2(0, 0), GOLD, 22)
	_label("Use a technique to level it; each level is a point for its tree. Skills marked * already work in the game.", Vector2(110, 6), INK, 12)
	var col := VBoxContainer.new()
	col.position = Vector2(0, 40)
	col.add_theme_constant_override("separation", 3)
	body.add_child(col)
	for t in skills.techniques():
		var b := Button.new()
		var lv := int(skills.level.get(t, 0))
		b.text = "%s  %d  (%d/%d)%s" % [t, lv, int(skills.xp.get(t, 0)), Skills.need(lv), "  +%d" % skills.points(t) if skills.points(t) > 0 else ""]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(250, 28)
		b.add_theme_font_size_override("font_size", 12)
		if t == tech_sel:
			b.add_theme_color_override("font_color", GOLD)
		b.pressed.connect(func(): tech_sel = t; _build())
		col.add_child(b)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(262, 40)
	scroll.size = Vector2(get_viewport().get_visible_rect().size.x - 262 - 130, get_viewport().get_visible_rect().size.y - 70)
	body.add_child(scroll)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	scroll.add_child(row)
	var tech: Dictionary = skills.data.techniques[tech_sel]
	for br in tech.branches:
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 4)
		row.add_child(v)
		var h := Label.new()
		h.text = br
		h.add_theme_color_override("font_color", GOLD)
		v.add_child(h)
		var sk: Array = tech.branches[br]
		for i in sk.size():
			var s: Dictionary = sk[i]
			var why := skills.blocked(tech_sel, br, i)
			var b := Button.new()
			var works := WORKS.has(tech_sel + " › " + s.skill)
			b.text = "%d. %s%s" % [i + 1, s.skill, " *" if works else ""]
			b.tooltip_text = "%s\n%s%s%s" % [s.does, ("items: " + ", ".join(s.items) + "\n") if s.items else "",
				("map: " + ", ".join(s.map) + "\n") if s.map else "", "" if why == "" else "(" + why + ")"]
			b.custom_minimum_size = Vector2(190, 30)
			b.add_theme_font_size_override("font_size", 12)
			if why == "learned":
				b.add_theme_color_override("font_color", GOLD)
				b.add_theme_color_override("font_disabled_color", GOLD)
				b.disabled = true
			elif why != "":
				b.disabled = true
			b.pressed.connect(func():
				if skills.learn(tech_sel, br, i):
					learned.emit("Learned %s (%s)" % [s.skill, tech_sel])
					_build())
			v.add_child(b)
			var d := Label.new()
			d.text = s.does
			d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			d.custom_minimum_size = Vector2(190, 0)
			d.add_theme_font_size_override("font_size", 10)
			d.add_theme_color_override("font_color", Color(1, 0.95, 0.84, 0.55))
			v.add_child(d)
