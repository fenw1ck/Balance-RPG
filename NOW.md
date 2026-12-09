# NOW: Balance RPG

The quick read. Read this first; open the files in `docs/` only for the part your work touches.

Updated: 8 Dec 2026 (scale decided; wireframes, world map v3)

## Goal

An open-world RPG where Magic is technology and every use of it makes Grime. Players balance conflicting needs. Long term: playable on any platform, with a Steam release when it is good enough. A second goal, through Art-Assets: tools good enough that a layperson could build their own game with them, in the spirit of RPG Maker.

## Rules

- Structure before story: build the systems (world, chunks, inventory, saves, interface) as general cases for any open-world RPG, then hang the story on them.
- Everything reusable: art, wireframes and engine parts are made in Art-Assets as general pieces; this repository holds this game's design and, later, its code.
- Design pillars (details in `docs/rules.md`): Magic always makes Grime, never zero; humor is never at someone's expense; scenes use the 60/30/10 colour rule.
- Keep README.md short: what the project is and where things are. Details go in `docs/`.

## Decisions

- 8 Dec 2026: one world, two views: a single world description (terrain, biomes, placements, chunks) read by both a 2D isometric view and, later, a 3D view.
- 8 Dec 2026: isometric view first: 2:1 tiles, 1 tile = 1 m, fixed camera (rotation is on the wishlist), height levels like Stardew Valley (raised areas reached by stairs, front walls block walking up), time of day and weather.
- 8 Dec 2026: start with one chunk of one biome, in mobile and browser layouts; the 3D section starts as diagrams, then a live demo.
- 8 Dec 2026: every art infocard carries a footprint (tiles covered, how many per tile, blocks movement, hides the player).
- 8 Dec 2026: eight interlacing systems agreed (economy.md); the systems and their depth are released a piece at a time. The inventory uses tabs within tabs, as in Stardew, with a ledger of where each item can go.
- 8 Dec 2026: Coldspot starts empty; retaking it is the climax of the main story.
- 8 Dec 2026: the game engine is **Godot**.
- 8 Dec 2026: scale: distances are shrunk like Skyrim's, with switchbacks and climbs making routes feel longer, and travel is part of play (ships, Bird's pilots, lighthouse routes, later portals). Once the path is open, walking Capital to Good Road without stopping takes about 20 minutes; with the things a player stops for, about 40 (docs/world.md, Scale).
- 8 Dec 2026: Cotyledon is an irrigated river valley like the Nile (the climate model puts it in a rain shadow).
- 8 Dec 2026: Godot's web export will be built by GitHub and played in the browser from Pages, as one option beside the downloaded editor.
- 8 Dec 2026: skills in three layers (abilities, shared techniques, professions); eight mechanic families (docs/mechanics.md).

## Next up (always five)

Claude lists these five at the end of every progress report (rule from the first README).

1. World map wireframe in Art-Assets: zoom levels, cities, routes drawn to the agreed scale, the Grime's spread, fog over unexplored places, the summer passage and lighthouses.
2. Scale in numbers: walking speed, route lengths in chunks for Capital to Good Road, town sizes, and what fills a route (switchbacks, climbs, stops).
3. Relationship map builder in Art-Assets: the economy first (resources, loops, sinks, with a stock-and-flow simulation), then the quests, then the skill trees.
4. Godot: set up the project (isometric tile map, the Good Road chunk, joystick and tap to walk).
5. Godot web build: GitHub builds the browser version on every push and puts it on Pages.
