# NOW: Balance RPG

The quick read. Read this first; open the files in `docs/` only for the part your work touches.

Updated: 10 Dec 2026 (playable in the browser at https://fenw1ck.github.io/Balance-RPG/play/)

## Goal

An open-world RPG where Magic is technology and every use of it makes Grime. Players balance conflicting needs. Long term: playable on any platform, with a Steam release when it is good enough. A second goal, through Art-Assets: tools good enough that a layperson could build their own game with them, in the spirit of RPG Maker.

## Rules

- 10 Dec 2026: Reading animals in play. Getting near an animal the first time gives experience. Tracks: animals leave fading footprints. Calm: they flee from half as far. Taming: a Befriend button near a rabbit, deer, heron, gull or raven; one visit a day, three days and it trusts you (a heart; it no longer flees; remembered when the land unloads). Feeding signs: rings on the water by gulls and herons where fish feed (fishing is still to come). Link option learn=<technique> learns a whole tree for trying it.
- 10 Dec 2026: the seven art-engine vegetables are crops at Bud's farm (carrot, parsnip, kohlrabi, celeriac, cauliflower, broccoli, romanesco): seasons and growth by watered days as for the others, broccoli picks again (side shoots), drawn from the engine's sprites by stage (assets/crops/<id>/, from Art-Assets engine/game_sprites.py) at 2.6 times true size, and the harvested item shows its harvest-stage picture in the bag. Bud's seed box: two of each; the Seed button chooses which to plant. Link option demo=crops plants each at three stages.
- 10 Dec 2026: Good Road now follows its town style (Art-Assets wireframes section 14, towns4.js shackHouse), as the owner pointed out: patched walls of mismatched boards with stuffing in the gaps, sod banked against the end wall, a porthole, a boarded window and a crooked door, a thick sagging seaweed thatch held by a rope and stone weights, a tarp patch, a leaning chimney with a tin cap and smoke; tarred black net sheds; a shingle beach; trodden shingle paths; a pier with missing planks. (The first pass used turf roofs from the notes, not section 14.) Rule: every town's buildings come from its section 14 style.
- 10 Dec 2026: weather (scripts/weather.gd). Each day's rain, wind and frost come from the day and season (rain most in fall, snow in winter, frost in winter and at the ends of spring and fall). Rain waters every planted crop (no watering needed that day) and shows as streaks over a darker screen; snow falls slowly. Each morning a line gives today's weather; Weather reading skills read ahead: Clouds (tomorrow), Red skies and halos (the day after), Frost hollows (frost within three days). Mornings give Weather reading experience.
- 10 Dec 2026: skills in the game. Bag › Skills lists the 14 techniques (level, experience, points) and each one's branches (data/techniques.json, exported from Art-Assets by tools/trees-json.js). Using a technique earns experience: walking new land (Navigation), planting, watering, harvesting and sampling (Growing), chopping (Edges); 10, 20, 30 ... per level, one point each, level cap 10. Five skills work so far: Lodestone needle (north arrow on the minimap), Compass (your heading on the minimap), Survey (the road you've walked is drawn on the world map), Watering can (waters three in a row), Strop and hone (a birch falls in two strokes). Link options bag=Skills and xp=40 for trying them. Test: tests/skills_test.gd.
- 10 Dec 2026: chopping is a timing bar (strike in the gold zone; outside is a glancing blow that still costs energy). Planted crops grow only on watered days (the starter kit has a watering can; watered soil shows dark). Seasons: 28 days each from Spring 1; peas grow in spring and fall, carrots spring to fall, blueberries fruit in summer and fall, nasturtiums in summer and fall; planted crops die at winter (Clear them). Rain will water when weather comes.
- 10 Dec 2026: wild plants and animals as objects. Each wild chunk gets up to 70 flower clumps placed by Nature.community (wetland plants only near water, clonal stands, scattered singles; none on worked ground, things or in front of trees), drawn once per chunk in one batch, and up to 4 animals where they belong: rabbits in dry meadow, deer by woods, herons and frogs at water, gulls on sand, ravens. Animals idle, wander a little and flee the player. Towns and the farm get none (planned spaces). Ford on the software renderer: 38 fps.
- 10 Dec 2026: buildings and ground at Good Road and Bud's farm. Houses drawn by style: Good Road "turf" (an old fishing village built for warmth: thick walls, small deep windows, turf roofs over birch bark, stone chimneys), the farmhouse with shingles and bigger windows, the barn red with a gambrel roof, braced doors and a hay door. Damaged houses show a roof hole and boarded windows. Euclid art reused: chest, firewood, kindling, cauldron, campfire, the iron axe (Art-Assets tools/game-props.py → assets/props), and the oak and limestone palettes of floors.js for piers and village paving; dirt roads elsewhere. Apple trees, beehives and the well drawn. No door vines (owner). Software renderer at the harbour: 31 fps.
- 10 Dec 2026: the ground is plain grass (owner): abundance and magic come from object-layer plants and animals, not the base layer. 4-5 fps → plain grass ran in the 50s for the owner. Grime blooms stay (a warning). `Nature.community()` still says which wild plants belong where, for placing object plants.
- 10 Dec 2026: plant actions at Bud's farm (Art-Assets wireframes section 18). A Use button names the action: Forage (wild blueberries; keeps half, regrows in 4 days), Harvest (pea and nasturtium pick again; carrots once; a row in one sweep; past crops give half), Chop (birches; needs the axe; 3 strokes; stump resprouts in 28 days), Plant (seed packets on the western field), Take a sample (the codex, once per species). Rings: gold wanted by the codex, green ready, grey growing. Bud's starter kit: axe, 6 carrot seeds, 3 pea seeds. Keys E/Space use, F sample. Each plant's saved state is under 128 bytes. Test: tests/plant_use_test.gd. Still to come: the chop timing bar, watering, seasons.
- 10 Dec 2026: meadow speed. The user saw 2 fps on the Good Road harbour stairs. A meadow chunk drew 20,000 triangles and 32,000 lines; grass tufts are now one thin triangle each (fewer of them), flower heads use 3 discs, discs are diamonds, and lines are thin primitive lines. Same spot on the software renderer: 12–16 fps → 22–26 fps; the ground went from ~50 ms to ~15 ms a frame.
- 10 Dec 2026: planting rules in the game. Beds by tier and colour scheme (Quinn's bed, Bud's farm bed); wild flowers in clumps and drifts; marsh marigold, sedge and cattail mark water. See docs/world.md Planting.
- 10 Dec 2026: skills. Jeweler stays its own profession; docs/skills.md has where points go (technique ladders, ability ranks).
- Structure before story: build the systems (world, chunks, inventory, saves, interface) as general cases for any open-world RPG, then hang the story on them.
- Everything reusable: art, wireframes and engine parts are made in Art-Assets as general pieces; this repository holds this game's design and, later, its code.
- Design pillars (details in `docs/rules.md`): Magic always makes Grime, never zero; humor is never at someone's expense; scenes use the 60/30/10 colour rule.
- Keep README.md short: what the project is and where things are. Details go in `docs/`.

## Decisions

- 10 Dec 2026: the whole road to the Capital is in the game (116 chunks following the map road, ending at the Capital's gate); Good Road's inland side and Bud's farm are places; a first 3D test scene (`?view=3d`) shows the art engine's willow and moss at true size.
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
- 9 Dec 2026: every town's buildings look different; plants are interactable, so the plant families get wireframes first.
- 10 Dec 2026: every town's buildings now set (Capital, Good Road, Crystal, Acorn, Research Station, Bird, the wagon; Coldspot redone like Petra); Basket's prairie-dog tunnels dropped; Ruby's lava-tube rules and the Capital's always-open shops recorded (docs/world.md). Drawings: Art-Assets PR 44.
- 9 Dec 2026: the owner set the buildings for Tidal, Cotyledon, Basket, Ruby and Coldspot (docs/world.md, Buildings); drawn in Art-Assets PR 44.
- 8 Dec 2026: skills in three layers (abilities, shared techniques, professions); eight mechanic families (docs/mechanics.md).

## Next up (always five)

Claude lists these five at the end of every progress report (rule from the first README).

1. Godot: the plant actions from Art-Assets section 18 (forage, harvest, cut, plant, archive) at Bud's farm, with every plant drawn within its game-model budget.
2. Godot: art for the ground and each town's buildings in place of the placeholder blocks, starting with Good Road and Bud's farm, reusing Euclid art where it fits (item icons, tools, chests, vines over doors).
3. Skill trees: the owner's review (Jeweler as Cutter's gem branch? the point ladders), then docs/skills.md updated to match.
4. Godot 3D view: more plants as budgeted models (the garden plants; moss under 100 KB) and the 3D chunk from the same world description as the 2D view.
5. Art engine: game models for pea and nasturtium (climber and trailing budgets), checked in the 3D scene.
