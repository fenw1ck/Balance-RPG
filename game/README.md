# The game (Godot 4.7)

The first playable test: the Good Road waterfront, one chunk of 32 by 32 tiles, isometric 2D
(2:1 tiles, 1 tile = 1 m), built from the Art-Assets wireframe (section 2). Placeholder shapes stand in
for art.

## Play it

- **In the browser:** https://fenw1ck.github.io/Balance-RPG/play/ (built by GitHub on every push to
  main; see `.github/workflows/play.yml`).
- **As an app (no Godot needed):** open the browser link on a phone or computer and choose **Install** (Chrome and Edge:
  the install icon in the address bar; iPhone Safari: Share, then **Add to Home Screen**). It opens in its own window,
  sideways on phones, from an icon like any app, the same way as the Euclid game (9 Dec 2026).
- **In the editor:** install Godot 4.7 (free from godotengine.org), choose Import, pick this folder's
  `project.godot`, then press Play (F5).

## Controls

| | Phone (sideways) | Browser |
|---|---|---|
| Walk | joystick, bottom left | WASD or arrow keys |
| Walk to a place | tap the ground | click the ground |
| Zoom (3 steps) | pinch, or + and − | mouse wheel, or + and − |
| Tile grid | | G |

## What it shows

- Height levels: the raised lane is level 1; its walls stop you, and only the stairs climb it.
- Draw order: things are drawn back to front by their footprints; you go in between, so you can walk
  behind a house and in front of it.
- Fading: a house or tree that hides you turns see-through.
- Tap to walk finds the shortest way (AStar2D), up the stairs if needed.
- Walking speed is 4 tiles a second, the agreed starting speed (docs/world.md, Scale).

## Files

- `scripts/iso.gd`: the projection (tile to screen and back).
- `scripts/chunk_data.gd`: a chunk's tiles, levels and things; the rules for standing and stepping.
- `scripts/ground.gd`, `scripts/thing.gd`: drawing (placeholders).
- `scripts/player.gd`: walking, collisions, paths.
- `scripts/joystick.gd`: the phone joystick.
- `scripts/main.gd`: puts it together: camera, zoom, draw order, fading, the HUD.
- `scripts/clock.gd`: the clock, calendar and day's pace (one game day = 60 real minutes) and the light over the scene.
- `tests/walk_test.gd`: headless check, run by GitHub before each build.
