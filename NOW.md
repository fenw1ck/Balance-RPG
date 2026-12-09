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
- 8 Dec 2026: Godot's web export is built by GitHub and played in the browser from Pages (`/play/`), as one option beside the downloaded editor. Godot is free (MIT licence).
- 9 Dec 2026: the world map wireframe (Art-Assets section 12) and the first Godot project (`game/`, the Good Road waterfront) are made.
- 8 Dec 2026: skills in three layers (abilities, shared techniques, professions); eight mechanic families (docs/mechanics.md).

## Next up (always five)

Claude lists these five at the end of every progress report (rule from the first README).

1. Relationship map builder in Art-Assets: the economy first (resources, loops, sinks, with a stock-and-flow simulation), then the quests, then the skill trees.
2. Godot: the first route chunks out of Good Road toward the Capital, from reusable pieces (switchback, ford, bridge, overlook, camp, ruin), with chunk loading.
3. Godot: art in place of the placeholder blocks (tiles and the garden infocards' footprints), and the day clock with time of day.
4. World map in Godot: the map screen from the wireframe (fog, routes, Grime by date), opened with M or a button.
5. Render the moss, willow and scene images left from the art engine.
