# The game (Godot 4.7)

The first playable test: the Good Road waterfront and the first chunks of the road inland, isometric
2D (2:1 tiles, 1 tile = 1 m, chunks of 32 by 32), built from the Art-Assets wireframes. Placeholder
shapes stand in for most art; the garden peas on the fence and the nasturtium bed are the art engine's
own images, at true size.

## Play it

- **In the browser:** https://fenw1ck.github.io/Balance-RPG/play/ (built by GitHub on every push to
  main; see `.github/workflows/play.yml`).
- **In the editor:** install Godot 4.7 (free from godotengine.org), choose Import, pick this folder's
  `project.godot`, then press Play (F5).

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
- The day clock (Stardew's pace for now: 10 minutes every 7 seconds; the day ends at 2 am) and the
  light: dark blue at night, warm at dawn and dusk.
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
- `tests/walk_test.gd`: headless check, run by GitHub before each build.
