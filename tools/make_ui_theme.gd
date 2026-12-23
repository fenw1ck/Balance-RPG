extends SceneTree
## Writes game/assets/ui/balance_theme.tres from scripts/ui_theme.gd (Kenney's RPG UI, CC0); the project uses
## it as its theme (project.godot: gui/theme/custom). Run after changing ui_theme.gd:
##     godot --headless --path game -s ../tools/make_ui_theme.gd
func _initialize():
	var err := ResourceSaver.save(UiTheme.build(), "res://assets/ui/balance_theme.tres")
	print("theme saved: ", err == OK)
	quit(0 if err == OK else 1)
