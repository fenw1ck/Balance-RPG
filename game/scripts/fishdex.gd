class_name Fishdex
## The fish book and Fishing proficiency (owner, 17 Dec 2026; docs/mechanics.md): every fish to catch, shown
## as a silhouette until caught; caught, it shows in full with when and where it bites. Proficiency: +5 for
## a perfect cast, +5 for any fish, +30 for a new species, +10 for a record-size catch.

static var caught := {}          # name -> {"n": count, "record": kg}
static var proficiency := 0
static var tutorial_seen := false

const PERFECT := 5
const FISH_XP := 5
const NEW_XP := 30
const RECORD_XP := 10


## Log a catch: returns {"new": bool, "record": bool, "xp": int}.
static func log_catch(n: String, kg: float) -> Dictionary:
	var first := not caught.has(n)
	var rec := first or kg > float(caught[n].record)
	if first:
		caught[n] = {"n": 0, "record": 0.0}
	caught[n].n += 1
	var xp := FISH_XP + (NEW_XP if first else 0) + (RECORD_XP if rec and not first else 0)
	if rec:
		caught[n].record = kg
	proficiency += xp
	return {"new": first, "record": rec and not first, "xp": xp}


static func pack() -> Dictionary:
	return {"caught": caught, "proficiency": proficiency, "tutorial": tutorial_seen}


static func unpack(d: Dictionary) -> void:
	caught = d.get("caught", {}).duplicate(true)
	proficiency = int(d.get("proficiency", 0))
	tutorial_seen = bool(d.get("tutorial", false))


## Where and when a fish bites, for its uncovered card.
static func where_when(n: String) -> String:
	var f := Fishing.info(n)
	if f.is_empty():
		return ""
	var seasons := ", ".join((f[2] as Array).map(func(i): return ["spring", "summer", "fall", "winter"][i]))
	var need: Array = Fishing.NEEDS.get(n, ["rod", 0])
	var water: String = {"sea": "the sea, from shore", "river": "rivers", "pond": "ponds and lakes", "boat": "the open sea, from a boat"}[f[1]]
	return "%s · %s · %s · %s" % [water, seasons, {"any": "any hour", "day": "by day", "night": "at night"}[f[3]],
		Fishing.TOOLS[need[0]][int(need[1])].to_lower()]


## A fish's picture: a body, a tail, a fin and an eye, in its colour (or black, as a silhouette).
static func draw(ci: CanvasItem, at: Vector2, size: float, n: String, shown: bool) -> void:
	var need: Array = Fishing.NEEDS.get(n, ["rod", 0, "888888"])
	var col := Color(need[2]) if shown else Color(0.08, 0.08, 0.1)
	if n == "Dungeness crab":
		ci.draw_circle(at, size * 0.32, col)
		for k in 4:
			for sd in [-1.0, 1.0]:
				ci.draw_line(at + Vector2(sd * size * 0.25, k * size * 0.06 - size * 0.05), at + Vector2(sd * size * 0.5, k * size * 0.1 + size * 0.05), col, maxf(1.0, size * 0.04))
		return
	var long := 0.5 if n in ["Burbot", "Lingcod", "Northern pike", "Eulachon"] else 0.42
	var deep := 0.16 if n in ["Burbot", "Eulachon", "Northern pike"] else (0.3 if n in ["Pacific halibut", "Great sculpin"] else 0.22)
	var pts := PackedVector2Array()
	for i in 20:
		var a := TAU * i / 20.0
		pts.append(at + Vector2(cos(a) * size * long, sin(a) * size * deep * (1.0 - 0.3 * cos(a))))
	ci.draw_colored_polygon(pts, col)
	var tail := at + Vector2(-size * long * 0.92, 0)
	ci.draw_colored_polygon(PackedVector2Array([tail, tail + Vector2(-size * 0.22, -size * 0.18), tail + Vector2(-size * 0.16, 0), tail + Vector2(-size * 0.22, size * 0.18)]), col)
	ci.draw_colored_polygon(PackedVector2Array([at + Vector2(-size * 0.05, -size * deep * 0.9), at + Vector2(size * 0.12, -size * deep * 0.9), at + Vector2(-size * 0.12, -size * deep * 1.5)]), col.darkened(0.2))
	if shown:
		ci.draw_circle(at + Vector2(size * long * 0.62, -size * deep * 0.25), maxf(1.5, size * 0.035), Color(0.05, 0.05, 0.05))
		ci.draw_line(at + Vector2(-size * long * 0.6, 0), at + Vector2(size * long * 0.5, size * deep * 0.1), col.lightened(0.35), maxf(1.0, size * 0.02))
