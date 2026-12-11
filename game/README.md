# The game (Godot 4.7)

The first playable test: the Good Road waterfront and the first chunks of the road inland, isometric
2D (2:1 tiles, 1 tile = 1 m, chunks of 32 by 32), built from the Art-Assets wireframes. Placeholder
shapes stand in for most art; the garden peas on the fence and the nasturtium bed are the art engine's
own images, at true size.

## Play it

- **In the browser:** https://fenw1ck.github.io/Balance-RPG/play/ (built by GitHub on every push to
  main; see `.github/workflows/play.yml`).
- **As an app (no Godot needed):** open the browser link on a phone or computer and choose **Install** (Chrome and Edge:
  the install icon in the address bar; iPhone Safari: Share, then **Add to Home Screen**). It opens in its own window,
  sideways on phones, from an icon like any app, the same way as the Euclid game (9 Dec 2026).
- **In the editor:** install Godot 4.7 (free from godotengine.org), choose Import, pick this folder's
  `project.godot`, then press Play (F5).

## Links that open a view

Add options to the address to start somewhere: `?x=19&y=209&time=11` (the Grime at the ruin),
`?x=44&y=22&zoom=2` (the meadow up close), `?time=22.5` (night), `?map=1&day=330` (the map in Year 3).
`x`, `y` are tiles, `time` an hour, `day` a day number, `zoom` 0, 1 or 2, `grid=1` shows the grid.
`?view=3d` opens the 3D test scene; `?x=40&y=40` is Bud's farm, `?x=14&y=44` Good Road's inland side.

## Controls

| | Phone (sideways) | Browser |
|---|---|---|
| Walk | joystick, bottom left | WASD or arrow keys |
| Walk to a place | tap the ground | click the ground |
| Zoom (3 steps) | pinch, or + and − | mouse wheel, or + and − |
| Tile grid | | G |
| World map | Map button | M |

## What it shows

- Height levels: the raised lane is level 1; its walls stop you, and only the stairs climb it.
- Draw order: things are drawn back to front by their footprints; you go in between, so you can walk
  behind a house and in front of it.
- Fading: a house or tree that hides you turns see-through.
- Tap to walk finds the shortest way (AStar2D), up the stairs if needed.
- Walking speed is 4 tiles a second, the agreed starting speed (docs/world.md, Scale).
- The whole road to the Capital (10 Dec 2026): 116 chunks, about 4,000 tiles of path, laid by following the shape of the Good Road to Capital road on the world map (`assets/worldmap/routes.json`) shrunk to 84 chunk rows. Where the map road drifts east or west, a bend turns the road sideways a chunk or two. After the first eight story pieces it is built from the same pieces plus woods and meadows, and it ends at the Capital's outer wall and gate (the city itself is still to build). The world map's "you are here" follows you along it.
- Towns as places: Good Road's inland side (homes of Bon Chance, Ida Knot's smithy, Quinn Tuple, Dale Ease, Hank O'Hare's ranch yard, the well, a signpost), and east along a lane, Bud's farm (farmhouse, barn, your own western field, the fenced southern field you must never enter, beehives, an orchard, peas and nasturtiums by the door).
- The 3D test (`?view=3d`, `scripts/garden_3d.gd`): the art engine's weeping willow (8.6 m; its game model is 470 KB, leaf-cluster cards with crown tufts, under the 500 KB tree budget) and haircap moss at true size from Art-Assets `art/plants/<id>/gltf/`, on a 1 m grid with a 1.7 m figure for scale. Drag to turn, wheel or pinch to zoom.
- Chunks: the road south out of the waterfront runs through route pieces (switchback, ford, overlook,
  camp, bridge, ruin, switchback, ford), with wild land either side. Only the chunks around you are
  loaded (one ring, two at the far zoom); the rest are forgotten and remade when you come back.
- The day clock at the agreed pace: the Capital is a day's walk, so 20 real minutes of walking are 6 am
  to 8 pm, and a whole day (6 am to 2 am) is about 29 real minutes. The light: dark blue at night, warm at
  dawn and dusk.
- Nature: wild ground is a mix of grasses and taiga wildflowers in drifting communities; worked
  ground (the town lane, road edges, around homes) is one short lawn; the Grime (at the ruin) is a
  single shining species in a lattice on dark ground.
- The world map (M): the travel map with roads and walking times, Bird's pilots, the towns (the ones
  you haven't visited are "?"), the Grime as of today, and "you are here".

## Files

- `scripts/iso.gd`: the projection (tile to screen and back).
- `scripts/chunk_data.gd`: a chunk's tiles, levels, stairs and things; the waterfront and the route pieces.
- `scripts/world.gd`: the chunks as one world (global tiles), the route layout, the rules for stepping.
- `scripts/worldmap.gd`: the map screen. `assets/worldmap/` comes from Art-Assets `tools/worldmap/`.
- `assets/plants/`: images from the Art-Assets art engine.
- `assets/plants3d/`: glTF models from the art engine (`art/plants/<id>/gltf/`), for the 3D view.
- `tests/`: `walk_test.gd` (stairs, walls, the whole road joined to the gate, the lane to the farm) and `garden_3d_test.gd` (the 3D scene loads the models at true size); both run on every push.
- `scripts/ground.gd`, `scripts/thing.gd`: drawing (placeholders).
- `scripts/player.gd`: walking, collisions, paths.
- `scripts/joystick.gd`: the phone joystick.
- `scripts/main.gd`: puts it together: camera, zoom, draw order, fading, the HUD.
- `scripts/minimap.gd`: the minimap, upper left. `scripts/bag.gd`: the bag screen (I, Tab or the Bag button).
- `tests/walk_test.gd`: headless check, run by GitHub before each build.
