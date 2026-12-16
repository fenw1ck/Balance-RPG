class_name GameState
extends RefCounted
## Balance's one state (the Game autoload, scripts/game.gd) for class scripts: they reach it through here,
## because they can be compiled before the autoload's name is known (headless test scripts).


static func g() -> Node:
	return (Engine.get_main_loop() as SceneTree).root.get_node("Game")


static func uses() -> PlantUse:
	return g().uses
