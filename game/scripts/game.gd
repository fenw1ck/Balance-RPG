extends Node
## Balance's one game state (owner, 16 Dec 2026: Crystal and the dogsledding are part of Balance, so the bag,
## the money, health and energy are the same everywhere). The main world and Crystal's scenes (Ken's yard,
## the sled runs, the vista) all use these; the save slots pack them through the main scene (Save.pack).
## Autoloaded as Game.

var uses := PlantUse.new()     # the bag (uses.bag) and the plant actions
var skills := Skills.new()
var quests := Quests.new()
var people := People.new()
var money := 0
var health := 100.0
var energy := 80.0
var day := 0                   # the calendar day, carried to Crystal and back (the world map's Grime)
var arrive := ""
var wear := {"owned": [], "worn": {}}     # clothes that do something (Wear): owned, and the one worn
var look := Appearance.default_look()   # the player's own look (owner, 16 Dec 2026: the character creator)               # fast travel (owner): the town whose ring you arrive at, or ""


## A new game: fresh state.
func reset() -> void:
	uses = PlantUse.new()
	skills = Skills.new()
	quests = Quests.new()
	people = People.new()
	money = 0
	health = 100.0
	energy = 80.0
	day = 0
	arrive = ""
	look = Appearance.default_look()
	wear = {"owned": [], "worn": {}}
	Ecology.ensure_loaded()
	Ecology.reset()
