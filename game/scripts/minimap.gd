extends Control
## The minimap, upper left (as in Euclid: map upper left, health upper right). Shows the ground
## around the player in the same isometric view as the game, the player as a gold dot. Tap it for
## the world map.

signal tapped

const R := 24          # tiles shown each way from the player
const PX := 2.6        # half a tile's width on the minimap, in pixels
const COL := {
	"sea": Color("2f5d78"), "turf": Color("6f8a42"), "prairie": Color("8a8a4a"), "boardwalk": Color("8a6a48"), "dock": Color("7a7268"), "alley": Color("a89a80"), "mud": Color("6a5a40"), "snow": Color("e8eef2"), "ice": Color("b8d8e8"), "sand": Color("b8a072"), "grass": Color("5f7b46"), "lane": Color("6f8a52"),
	"rise": Color("6f8a52"), "stairs": Color("8a7a5c"), "path": Color("8a7a5c"), "pier": Color("7a5c3a"),
	"river": Color("3f7896"), "stones": Color("8c8c84"), "bridge": Color("7a5c3a"), "rock": Color("8c8c84"), "field": Color("6a4e32"), "bed": Color("5a4030"),
	"cave": Color("6a6052"), "pave": Color("c9bda6"), "plaza": Color("d8c49a"), "wall": Color("141210"), "ledge": Color("7e766a"), "gravel": Color("9a9286"),
}

var world: World
var center := Vector2i.ZERO
var north := false            # Navigation › Lodestone needle: an arrow to north
var heading := Vector2.ZERO   # Navigation › Compass: the way you are going


func _ready() -> void:
	custom_minimum_size = Vector2(2 * R * PX + 8, R * PX + 8)
	size = custom_minimum_size
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP


func follow(c: Vector2i) -> void:
	if c != center:
		center = c
		queue_redraw()


func _gui_input(e: InputEvent) -> void:
	if (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT) or (e is InputEventScreenTouch and e.pressed):
		tapped.emit()
		accept_event()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.07, 0.09, 0.08, 0.82))
	var mid := size / 2.0
	# Every tile in one triangle batch (11 Dec 2026): a polygon per tile was 2,401 draw calls, most of
	# the screen's, and cost the most in the browser.
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	for dy in range(-R, R + 1):
		for dx in range(-R, R + 1):
			var x := center.x + dx
			var y := center.y + dy
			var k := world.kind(x, y) if world else ""
			if k == "":
				continue
			var c: Color = COL.get(k, Color("444"))
			c = c.lightened(0.12 * world.level(x, y))
			var p := mid + Vector2((dx - dy) * PX, (dx + dy) * PX / 2.0)
			var n := pts.size()
			pts.append_array([p + Vector2(0, -PX / 2), p + Vector2(PX, 0), p + Vector2(0, PX / 2), p + Vector2(-PX, 0)])
			cols.append_array([c, c, c, c])
			idx.append_array([n, n + 1, n + 2, n, n + 2, n + 3])
	if idx.size() > 0:
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, pts, cols)
	if north:  # north is up the tile y axis: on screen, up and to the right
		var nd := Vector2(PX, -PX / 2.0).normalized()
		var at := Vector2(size.x - 18, 18)
		draw_line(at - nd * 10, at + nd * 10, Color("fff3d6"), 2.0)
		draw_colored_polygon(PackedVector2Array([at + nd * 12, at + nd * 5 + nd.orthogonal() * 4, at + nd * 5 - nd.orthogonal() * 4]), Color("d9534f"))
		draw_string(ThemeDB.fallback_font, at + nd * 14 + Vector2(-4, -2), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("fff3d6"))
	if heading != Vector2.ZERO:  # the compass: a needle from you the way you are walking
		var hd := Vector2((heading.x - heading.y) * PX, (heading.x + heading.y) * PX / 2.0).normalized()
		draw_line(mid, mid + hd * 16, Color("ffd54a"), 2.0)
	draw_circle(mid, 3.5, Color("ffd54a"))
	draw_arc(mid, 3.5, 0, TAU, 12, Color(0, 0, 0, 0.6), 1.0)
	draw_rect(Rect2(Vector2.ZERO, size), Color("c08a2a"), false, 2.0)
