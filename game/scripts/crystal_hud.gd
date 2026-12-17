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


func toggle_bag() -> void:
	if bag:
		bag.toggle()


func _process(_dt: float) -> void:
	var g := GameState.g()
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
