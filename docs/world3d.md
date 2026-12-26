# The main world in 3D

Owner's decision (22 Dec 2026): the main world (Good Road, the roads, the towns) moves from 2D to 3D now. It is
built from free kits rather than drawn by hand, given one look, and its views are blocked more of the time.

## Decisions (22 Dec 2026)

- **Free packs replace hand-built assets** in Balance: trees, rocks, buildings, props and wild animals. Euclid
  (the botanical growth engine) stays for now.
- **Our sled dogs stay ours** (the owner likes them). The moose stays too: no free pack has one. The free wolf
  and fox become wild animals; the Husky and Shiba from the same pack are left out unless a pet dog is wanted.
- **One look across packs:** every pack material uses `shaders/pack_toon.gdshader` (toon light, no shine) and is
  pulled onto a per-biome two-tone palette (`scripts/pack_look.gd`). Animals and buildings keep their own
  colours and take only the toon light.
- **Block the long view:** close the horizon within about 40 to 80 m most of the time; open it only at chosen
  reveals (the vista; the sea at the waterfront). The blocking mass is the 60 (dark, cool), the lit ground the
  30, the people, paths and things to use the 10.
- **Dialogue in Dialogue Manager files**, edited by the owner (see "Editing lines" below).
- **Every source goes in the Credits tab** (`game/data/credits.json`).

## Where it stands

| Step | State |
| --- | --- |
| Free packs converted for the browser (Art-Assets `engine/packs/convert.py`) | Done: Quaternius nature and animals, KayKit houses, props and hills |
| Shared toon finish and biome palettes | Done: arctic, station, temperate |
| Views blocked in the 3D scenes | Done: spurs on the sled trail, backdrops at Ken's yard and the station |
| Waterfront and inland chunks in 3D (Practice: "The main world in 3D") | First step: ground, houses, props, trees, backdrop, walking |
| People in the 3D world | Done for Good Road: figures from the creator's kit, looks proposed (for the owner), where the story puts them |
| Talking and quests in 3D | Talking done (the same lines and quest steps as the 2D world, Shift or the Talk button); the boat, the farm and the road scenes still play in 2D |
| Fishing, farming in 3D | Done (22 Dec 2026): your crops stand at their stage (the art engine's crop pictures, facing the camera); the float sits where you cast and dips at a bite |
| The whole world in 3D, chunk by chunk as you walk (Good Road, the roads, the towns) | Done: built from scripts/world.gd's chunks; off the road the land is wooded, the world's edges walled with rock and hills |
| The game itself in 3D | Done: the main game shows the world in 3D (main.gd's View3D); its rules, quests, talk, bag, saves and clock are the same; Settings has "The main world in 3D" (on), and ?view=2d shows the 2D view |
| The opening night, Lee's boat, the day and night | In 3D: the night light and the glow, the boat with Lee in it, the clock's light |
| What still draws in 2D only | The chop timing marks (their screens and menus work) |
| Towns in their own style (Acorn's canopy houses, Ruby's cone, Cotyledon's gardens, the Capital) | Acorn done (22 Dec 2026; scripts/acorn3d.gd, from the owner's notes): the great tree with five root-cellar doors (mushrooms, stores, Walter's workshop, a seed and rope shop), a spiral stair to its railed platform with three canopy houses and an upper platform, firs with tree houses on bare old-growth trunks, rope bridges joining them all, lanterns on the small branches, the zip line from the upper platform; Acorn's people in tree and high-vis colours with vine straps and garlands. A picture for now: you walk the ground (climbing comes later). Ruby done (22 Dec 2026; scripts/ruby3d.gd, chunk_data.gd ruby()): the cone rebuilt with three real ledge heights (levels 1 to 3, shown 2.6 times taller in 3D so the lanes are steep), wobbling bands and stalagmites making little sections, steep stair lanes from the floor to the top ledge, homes cut into the rock faces on all three heights plus the bunkhouse and forge on the floor, roads coming in over the rim, gravel flank outside, a tall rim at the far side and a low one near, three glowing lava tubes and three boarded, the mine's head, bioluminescence in the rock, Philip in Ruby's work clothes. Cotyledon done (22 Dec 2026; scripts/cotyledon3d.gd): stucco houses with hanging gardens (planted roofs with shrubs, flowers and a small tree, a flower box at every window on all four walls, vines down the front and back) turned to face the square; the market's six striped stalls round the square and a fountain; wheat standing over the fields; pens and hay beside the dairy; Cotyledon's people in tunics with pockets or in overalls (the tunic's +10 item slots is decided but not built yet). The Capital done (23 Dec 2026; scripts/capital3d.gd): whitewashed houses with terracotta roofs, bright doors and fanlights, iron-barred windows and iron balconies with flowerpots, turned to their street; concentric walls; the castle with round towers and banners; the museum and university with two spired towers, a rose window and three arched doors (no religious signs); the arcade market, fountain, lamps and bunting on the main square; masks on Ella Gant's shop; people in Edwardian, flamenco or kimono-inspired dress. The Capital's camera drawn back 1.7 times (owner, 23 Dec 2026: pull it back, keep the tall houses), and its castle and museum towers step aside like houses. Good Road done (23 Dec 2026; scripts/goodroad3d.gd): homes of mismatched boards with stuffing in the gaps, a crooked door, a boarded window and a salvaged porthole, sod banked on the end walls, very thick seaweed thatch sagging in the middle and held by rope and stones, a tin lean-to and a tarp patch; tarred net sheds roofed with upturned boats; lobster pots and a fish-drying rack. Crystal done (23 Dec 2026; scripts/crystal3d.gd, chunk_data.gd crystal()): the sea, the stone flood wall with a ladder, and a row of A-frames in bright Norwegian colours along it (snow on the roofs, a big lit glazed gable, a balcony, a chimney smoking, a sled by the door). Bird, Tidal and Basket built (23 Dec 2026; scripts/bird3d.gd, tidal3d.gd, basket3d.gd) and shown on their own to look round (Practice: view:bird, view:tidal, view:basket; scripts/town_view.gd) until the eastern continent is on the map: Bird's six carved apartments, ledge paths and rope walkways, tourist stairs, ladders to the moor and one to the waterline, four moor houses with alleys, the dock's home and fish shop with four boats, puffins and bonsai pines, people in goggles, waterproofs and climbing shoes; Tidal's five ships lived in on stilts (keel, rudder, copper bottom, masts with furled sails and shrouds, a deck house, laundry, plants, a skiff on davits, sea-glass portholes, the weed line), a boardwalk and landing, reeds and a heron, people in bathing suits with wraps or linen; Basket's four porch houses far apart (wraparound porch, arches between turned posts, rocking chairs, cross-gable and dormers, a windmill pump each) along a dusty track and fence line, and the store street (general store, saloon, assay office, hotel) with boardwalks, a hitching rail, a horse and the water tower. The eastern continent and the islands on the map (23 Dec 2026; world.gd, chunk_data.gd basket(), bird(), tidal(), coldspot(), research_station(), pirates_cove()): Bird, Tidal and Basket walkable in the world (Bird restyled: whimsical and natural); Coldspot (scripts/coldspot3d.gd: the glacier's ice, the great front with its columns, pediment, tholos and doors, ice homes with dogleg entrances, the blast's crater, wide skirts with aprons and ribbons), the Research Station from outside (scripts/station3d.gd: domes with rings, the greenhouse glazed, corridors between them), Pirate's Cove (scripts/cove3d.gd: the harbour cave with sea-glass windows, huts on stilts, stilt boats, the crow's nest, palms, a sea-glass fence, the classic pirate). The Capital's castle and museum step aside whole when they stand between the camera and you. Next: the town interiors and the islands' sea crossings |
| The 2D world retired | When nothing is left that only the 2D view shows |

## How a chunk becomes 3D

`scripts/world3d.gd` reads the same `ChunkData` the 2D world draws. Tiles become ground at their level (0.7 m a
level), with faces down to lower neighbours; sea and river tiles sit low and block. Houses become KayKit
buildings sized to their footprint (by name: the grocery is the market, net sheds the lumber mill); props and
crates are sized to their height; trees are Quaternius pines; plants use Euclid's models. The land sides close
with `PackLook.ring` (rock and spruce) and KayKit hills; the sea side stays open.

## Editing lines

People's lines are plain text in `game/dialogue/`:

- `game/dialogue/bess.dialogue`: Bess Friend.
- `game/dialogue/ken.dialogue`: Ken Nell.
- `game/dialogue/good_road.dialogue`: Good Road and the road to the Capital (Bud, Lee, Bon, Quinn, Ida, Dale, Hank, Carrie). "You:" is the player; `{{player}}` is the player's name.
- `game/dialogue/station.dialogue`: the Research Station's people, grimed and cured.
- `game/dialogue/towns.dialogue`: the sellers on the roads (Walter Log, Philip Tank).

Each block starts with a cue (`~ meet`), the moment the lines are said, then one line per speech
(`Bess: You've got to help me!`), and ends with `=> END`. Change the text after the name; keep the cue names.
Edit them on GitHub (open the file, then the pencil icon) or in Godot (the Dialogue tab, which the add-on adds).
Choices (the buttons at the end of a talk) and the story's logic stay in the code. Still to move: the gift replies.

## The look and the camera (22 Dec 2026)

- Buttons, panels and tabs everywhere use Kenney's RPG UI (CC0) through one theme (`assets/ui/balance_theme.tres`, made by `tools/make_ui_theme.gd` from `scripts/ui_theme.gd`).
- The 3D world's camera is two Phantom Camera shots (MIT): the street shot follows you; on the pier the sea shot takes over, the waterfront's reveal (the far shore and the glow on the horizon).

## Where to play

- https://fenw1ck.github.io/Balance-RPG/ opens the game (bookmark it). New game and Continue are in 3D (22 Dec 2026); the title page's separate 3D button is gone, because that view (Practice › world3d) has no bag, saves or HUD. Esc opens the bag; Saves is a tab in it (owner, 22 Dec 2026).
- https://fenw1ck.github.io/Balance-RPG/?practice=world3d:waterfront opens the 3D waterfront view on its own, for looking around (no bag or saves).
- For the links to stay up after every merge, Pages must publish from GitHub Actions only (Settings, Pages, Source: "GitHub Actions"). With "Deploy from a branch" a second job publishes the readme alone and the game is missing until the game's build finishes.
