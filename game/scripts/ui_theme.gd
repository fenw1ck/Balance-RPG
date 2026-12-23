class_name UiTheme
## One look for the menus and buttons (owner, 22 Dec 2026: "utilize the free tools"): Kenney's UI Pack,
## RPG (Adventure) set (CC0; assets/ui/kenney), made into a Godot Theme on the root window, so every button,
## panel and tab that has no style of its own wears it: brown leather buttons and panels with light text
## (readable over the 3D scenes), the pressed button sunk, a gold edge on hover and focus (controller).
## Labels keep their own colours and outlines.

const DIR := "res://assets/ui/kenney/"
const TEXT := Color("f6ead2")
const HOVER := Color("ffd27a")
const DIM := Color("b9a98a")
static var _theme: Theme


static func box(file: String, l: int, t: int, r: int, b: int, pad := Vector4(10, 6, 10, 8)) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = load(DIR + file)
	s.texture_margin_left = l
	s.texture_margin_top = t
	s.texture_margin_right = r
	s.texture_margin_bottom = b
	s.content_margin_left = pad.x
	s.content_margin_top = pad.y
	s.content_margin_right = pad.z
	s.content_margin_bottom = pad.w
	return s


static func build() -> Theme:
	if _theme:
		return _theme
	var th := Theme.new()
	var normal := box("buttonLong_brown.png", 12, 10, 12, 14)
	var pressed := box("buttonLong_brown_pressed.png", 12, 8, 12, 10, Vector4(10, 8, 10, 6))
	var hover := normal.duplicate() as StyleBoxTexture
	hover.modulate_color = Color(1.12, 1.08, 1.0)
	var disabled := normal.duplicate() as StyleBoxTexture
	disabled.modulate_color = Color(0.7, 0.7, 0.7, 0.8)
	var focus := StyleBoxFlat.new()                # the controller's cursor: a gold edge
	focus.draw_center = false
	focus.border_color = HOVER
	focus.set_border_width_all(3)
	focus.set_corner_radius_all(8)
	for kind in ["Button", "OptionButton", "MenuButton", "CheckButton", "CheckBox"]:
		th.set_stylebox("normal", kind, normal)
		th.set_stylebox("hover", kind, hover)
		th.set_stylebox("pressed", kind, pressed)
		th.set_stylebox("hover_pressed", kind, pressed)
		th.set_stylebox("disabled", kind, disabled)
		th.set_stylebox("focus", kind, focus)
		th.set_color("font_color", kind, TEXT)
		th.set_color("font_hover_color", kind, HOVER)
		th.set_color("font_pressed_color", kind, HOVER)
		th.set_color("font_hover_pressed_color", kind, HOVER)
		th.set_color("font_focus_color", kind, TEXT)
		th.set_color("font_disabled_color", kind, DIM)
		th.set_color("font_outline_color", kind, Color(0.12, 0.07, 0.03))
		th.set_constant("outline_size", kind, 4)
	var panel := box("panel_brown.png", 16, 16, 16, 16, Vector4(14, 12, 14, 12))
	th.set_stylebox("panel", "Panel", panel)
	th.set_stylebox("panel", "PanelContainer", panel)
	th.set_stylebox("panel", "PopupPanel", panel)
	var inset := box("panelInset_brown.png", 14, 14, 14, 14, Vector4(10, 8, 10, 8))
	th.set_stylebox("panel", "TabContainer", inset)
	th.set_stylebox("tab_selected", "TabContainer", normal)
	th.set_stylebox("tab_unselected", "TabContainer", disabled)
	th.set_stylebox("tab_hovered", "TabContainer", hover)
	th.set_stylebox("tab_selected", "TabBar", normal)
	th.set_stylebox("tab_unselected", "TabBar", disabled)
	th.set_stylebox("tab_hovered", "TabBar", hover)
	for k in ["TabContainer", "TabBar"]:
		th.set_color("font_selected_color", k, HOVER)
		th.set_color("font_unselected_color", k, TEXT)
		th.set_color("font_hovered_color", k, HOVER)
	# progress bars keep Godot's plain light fill: the HUD tints each one (health red, energy gold, stamina green)
	th.set_stylebox("normal", "LineEdit", inset)
	th.set_stylebox("focus", "LineEdit", focus)
	th.set_color("font_color", "LineEdit", TEXT)
	th.set_stylebox("panel", "ItemList", inset)
	_theme = th
	return th


## Put it on the root window: every scene's controls inherit it.
static func apply(tree: SceneTree) -> void:
	if tree and tree.root:
		tree.root.theme = build()
