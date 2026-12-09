class_name Iso
## The isometric projection used everywhere (agreed 8 Dec 2026):
## 2:1 tiles, 64 by 32 pixels at normal zoom, 1 tile = 1 metre, 1 metre up = 32 pixels.

const TW := 64.0
const TH := 32.0
const LH := 32.0


## Tile coordinates (x east, y south, h metres up) to screen pixels.
static func to_screen(x: float, y: float, h: float = 0.0) -> Vector2:
	return Vector2((x - y) * TW / 2.0, (x + y) * TH / 2.0 - h * LH)


## Screen pixels back to tile coordinates, on the plane h metres up.
static func to_tile(p: Vector2, h: float = 0.0) -> Vector2:
	var sx := p.x / (TW / 2.0)
	var sy := (p.y + h * LH) / (TH / 2.0)
	return Vector2((sx + sy) / 2.0, (sy - sx) / 2.0)
