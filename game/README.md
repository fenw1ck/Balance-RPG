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
- `scripts/ground.gd`, `scripts/thing.gd`: drawing (placeholders).
- `scripts/player.gd`: walking, collisions, paths.
- `scripts/joystick.gd`: the phone joystick.
- `scripts/main.gd`: puts it together: camera, zoom, draw order, fading, the HUD.
- `scripts/minimap.gd`: the minimap, upper left. `scripts/bag.gd`: the bag screen (I, Tab or the Bag button).
- `tests/walk_test.gd`: headless check, run by GitHub before each build.
