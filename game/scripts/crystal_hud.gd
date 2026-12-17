class_name CrystalHud
extends Control
## Balance's screen layout in Crystal (owner, 16 Dec 2026: Crystal is part of Balance, so the UI is the
## same): the minimap upper left (here a map of the place from above, the player a gold dot), health and
## energy upper right (Game.health, Game.energy), the Bag button bottom right, opening the same bag as the
## main world (Game's items, skills, quests and people). The scene sets the map's marks each frame.

const MAP := Vector2(133, 71)        # the main world's minimap size (minimap.gd: 2 x 24 x 2.6 + 8)
const BAG_AT := Rect2(-92, -80, 72, 48)   # where the main world's Bag button is (main.gd's bar box)
const MAP_AT := Rect2(-170, -80, 72, 48)  # and its Map button, beside it

var map := Control.new()
var marks: Array = []          # [{p: Vector2 -1..1, c: Color, r: float}], the player's last
var lines: Array = []          # [[PackedVector2Array -1..1, Color]] (a trail, a fence)
var bars: Array = []
var bag: Bag = null
var bag_btn := Button.new()
var map_btn := Button.new()
var eat_btn := Button.new()     # quick eat (owner, 17 Dec 2026)
var alert := Label.new()        # eat when your HP is low; stop when a dog's is (the scene sets it)
var stamina := ProgressBar.new() # running behind the sled: when to stop tapping Space
var quest_hud := QuestHud.new(80.0)
signal map_pressed
signal ate(item: String)


static func below_map() -> float:
	return 12.0 + MAP.y + 6.0


func _init(with_bag := true) -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	map.position = Vector2(12, 12)
	map.size = MAP
	map.clip_contents = true
	map.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map.draw.connect(_draw_map)
	add_child(map)
	for i in 2:      # health and energy, as in the main world
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		bar.position = Vector2(-212, 16 + i * 22)
		bar.size = Vector2(196, 16)
		bar.modulate = Color("d9534f") if i == 0 else Color("e6b54a")
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(bar)
		bars.append(bar)
	if with_bag:
		bag_btn.text = "Bag"
		bag_btn.focus_mode = Control.FOCUS_NONE
		bag_btn.anchor_left = 1.0
		bag_btn.anchor_right = 1.0
		bag_btn.anchor_top = 1.0
		bag_btn.anchor_bottom = 1.0
		bag_btn.offset_left = BAG_AT.position.x
		bag_btn.offset_top = BAG_AT.position.y
		bag_btn.offset_right = BAG_AT.end.x
		bag_btn.offset_bottom = BAG_AT.end.y
		bag_btn.pressed.connect(toggle_bag)
		add_child(bag_btn)
		map_btn.text = "Map"          # the world map: click a town's ring to fast travel (owner)
		map_btn.focus_mode = Control.FOCUS_NONE
		map_btn.anchor_left = 1.0
		map_btn.anchor_right = 1.0
		map_btn.anchor_top = 1.0
		map_btn.anchor_bottom = 1.0
		map_btn.offset_left = MAP_AT.position.x
		map_btn.offset_top = MAP_AT.position.y
		map_btn.offset_right = MAP_AT.end.x
		map_btn.offset_bottom = MAP_AT.end.y
		map_btn.pressed.connect(func(): map_pressed.emit())
		add_child(map_btn)
	eat_btn.text = "Eat"
	eat_btn.focus_mode = Control.FOCUS_NONE
	eat_btn.anchor_left = 1.0
	eat_btn.anchor_right = 1.0
	eat_btn.anchor_top = 1.0
	eat_btn.anchor_bottom = 1.0
	eat_btn.offset_left = BAG_AT.position.x          # above the Bag button: free in every scene
	eat_btn.offset_top = BAG_AT.position.y - 56
	eat_btn.offset_right = BAG_AT.end.x
	eat_btn.offset_bottom = BAG_AT.position.y - 8
	eat_btn.tooltip_text = "Eat the best food in the bag [H]"
	eat_btn.pressed.connect(quick_eat)
	add_child(eat_btn)
	add_child(quest_hud)
	alert.set_anchors_preset(Control.PRESET_CENTER_TOP)
	alert.anchor_left = 0.5
	alert.anchor_right = 0.5
	alert.offset_left = -330
	alert.offset_right = 330
	alert.offset_top = 96
	alert.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	alert.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	alert.add_theme_font_size_override("font_size", 20)
	alert.add_theme_color_override("font_color", Color("ffcf6b"))
	alert.add_theme_color_override("font_outline_color", Color(0.25, 0.05, 0.05, 0.95))
	alert.add_theme_constant_override("outline_size", 6)
	alert.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(alert)
	stamina.show_percentage = false
	stamina.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	stamina.position = Vector2(-212, 60)
	stamina.size = Vector2(196, 12)
	stamina.modulate = Color("7fd6a0")
	stamina.visible = false
	stamina.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(stamina)


## The bag: the same one as the main world's (it lives on the scene, above the HUD).
func attach_bag(b: Bag) -> void:
	bag = b
	var g := GameState.g()
	bag.uses = g.uses
	bag.skills = g.skills
	bag.quests = g.quests
	bag.people = g.people
	if not bag.ate.is_connected(_ate):
		bag.ate.connect(_ate)


## Eating from the bag in Crystal: the item used, health and energy up (Balance's one state).
func _ate(item: String) -> void:
	var g := GameState.g()
	g.uses.give(item, "", -1)
	g.health = minf(100.0, g.health + Economy.heal(item))
	g.energy = minf(100.0, g.energy + Economy.energy(item))
	ate.emit(item)


## The best food in the bag for what you need now: the most HP when hurt, else the most energy.
static func best_food() -> String:
	var g := GameState.g()
	var best := ""
	var score := 0.0
	for it in g.uses.bag:
		var n: String = it.n
		if g.uses.count(n) <= 0:
			continue
		var hp := Economy.heal(n)
		var en := Economy.energy(n)
		var v := float(hp) * (2.0 if g.health < 60.0 else 0.5) + float(en) * (2.0 if g.energy < 40.0 else 0.3)
		if (hp > 0 or en > 0) and v > score:
			score = v
			best = n
	return best


func quick_eat() -> void:
	var f := best_food()
	if f == "":
		alert_for("Nothing to eat in the bag.", 2.5)
		return
	_ate(f)


var alert_left := 0.0


## A prompt that stays a while (the scene's own alerts are set each frame with set_alert).
func alert_for(t: String, secs: float) -> void:
	alert.text = t
	alert_left = secs


func set_alert(t: String) -> void:
	if alert_left <= 0.0:
		alert.text = t


func show_stamina(on: bool, v: float) -> void:
	stamina.visible = on
	stamina.value = v * 100.0
	stamina.modulate = Color("7fd6a0") if v > 0.3 else Color("e86a5a")


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_H:
		quick_eat()
		get_viewport().set_input_as_handled()


func toggle_bag() -> void:
	if bag:
		bag.toggle()


func _process(_dt: float) -> void:
	var g := GameState.g()
	alert_left = maxf(0.0, alert_left - _dt)
	eat_btn.disabled = best_food() == ""
	(bars[0] as ProgressBar).value = g.health
	(bars[1] as ProgressBar).value = g.energy
	map.queue_redraw()


func _draw_map() -> void:
	map.draw_rect(Rect2(Vector2.ZERO, MAP), Color(0.88, 0.9, 0.96))            # snow
	map.draw_rect(Rect2(Vector2.ZERO, MAP), Color(0.2, 0.18, 0.3, 0.9), false, 2.0)
	var half := MAP / 2.0
	for ln in lines:
		var pts := PackedVector2Array()
		for p in (ln[0] as PackedVector2Array):
			pts.append(half + p * (half - Vector2(4, 4)))
		if pts.size() >= 2:
			map.draw_polyline(pts, ln[1], 2.0)
	for m in marks:
		map.draw_circle(half + (m["p"] as Vector2) * (half - Vector2(4, 4)), float(m.get("r", 2.5)), m["c"])
