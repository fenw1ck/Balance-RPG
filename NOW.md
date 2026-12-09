# NOW: Balance RPG

The quick read. Read this first; open the files in `docs/` only for the part your work touches.

Updated: 9 Dec 2026 (playable in the browser at https://fenw1ck.github.io/Balance-RPG/play/)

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
- 9 Dec 2026: the game runs in the browser at `/play/` (built by GitHub on every push). Done: chunk loading and the first route pieces, the day clock and light, the world map screen, plant art at true size; the economy map and simulation in Art-Assets (Relationship maps tab).
- 9 Dec 2026: the world map wireframe (Art-Assets section 12) and the first Godot project (`game/`, the Good Road waterfront) are made.
- 9 Dec 2026: the browser build installs as an app (Godot's PWA export: standalone window, landscape, icon `game/icon*.png`, a gold balance with a green pan for life and a grey one for Grime), so the game opens from an icon like Euclid without the Godot editor.
- 9 Dec 2026: the economy map has sinks for Ally (favours become town health), items (spoil beyond about 120) and money (upkeep grows with wealth); the balanced player now scores best (Art-Assets PR 40).
- 9 Dec 2026: the day's pace: the Capital is a day's walk (20 real minutes = 6 am to 8 pm; a whole day about 29 real minutes); a marsh road later halves it (docs/world.md, Scale).
- 9 Dec 2026: the quests map is in Art-Assets (Relationship maps → Quests, PR 41). Its check finds Research Grime unreachable from Start, and Don't go South and Automation not yet in the Sheet.
- 9 Dec 2026: the interface follows Euclid: minimap upper left (tap: world map), health and energy upper right with the clock under them. The bag opens. Walking is double speed (8 tiles a second) while we develop; the pace is still measured at 4.
- 9 Dec 2026: every town's buildings look different, told apart at a glance (Art-Assets wireframes, section 14). Set by the owner: the player's home is a tinker's wagon that travels with them; Research Station is white geodesic domes; Bird is cliff dwellings; Tidal is big boats on stilts, ready for floods; Crystal is bright Norwegian-style houses behind a stone flood wall; Acorn is redwood-sized trees with spiral stairs, canopy houses and homes dug between the roots. The other towns' styles are proposals.
- 9 Dec 2026: usable plants are a living layer of their own, between the ground (permanent tile colours and meadow texture) and things (permanent buildings): they grow, are harvested, cut and replanted, and their state is saved per chunk. They are placed in forage patches, gardens, hedges and landmark trees, not on every chunk (about 10 to 30 in a wild chunk), to keep the screen calm and loading light (Art-Assets wireframes, section 13).
- 8 Dec 2026: skills in three layers (abilities, shared techniques, professions); eight mechanic families (docs/mechanics.md).

## Next up (always five)

Claude lists these five at the end of every progress report (rule from the first README).

1. Godot: the rest of the road toward the Capital from route pieces, and towns as places (Good Road's inland side, Bud's farm).
2. Owner review: the plant families and town styles (Art-Assets PR 42); approve or change the proposed styles (Good Road, Capital, Cotyledon, Basket, Ruby, Pirate's Cove, Coldspot).
3. Godot 3D view: load the art engine's glTF plants (moss, willow and the rest) into a first 3D test scene.
4. Relationship maps: the skill trees map (docs/skills.md: abilities, techniques, professions).
5. Godot: the living layer (usable plants per chunk, saved when changed) with the art engine's plant images in forage patches; ground art and Good Road's buildings in place of the blocks.
