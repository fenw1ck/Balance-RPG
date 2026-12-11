class_name Weather
## The day's weather (10 Dec 2026), the same for a given day every time: rain, wind and frost by
## season. Rain waters every planted crop that day. Weather reading's skills read it ahead: Clouds
## gives tomorrow's forecast each morning, Red skies and halos a second day, Frost hollows a frost warning.

const RAIN := [0.35, 0.2, 0.45, 0.4]       # chance of rain (snow in winter) by season
const WINDS := ["calm", "a breeze", "windy", "a gale"]


static func _r(day: int, k: int) -> float:
	var h := hash([day, k, 991])
	return float(absi(h) % 10007) / 10007.0


static func of(day: int) -> Dictionary:
	var season := day % 112 / 28
	var d := day % 28
	var wet: bool = _r(day, 1) < RAIN[season]
	var w := _r(day, 2)
	var wind: String = WINDS[0 if w < 0.35 else (1 if w < 0.75 else (2 if w < 0.94 else 3))]
	# frost: every winter night, early spring and late fall nights now and then
	var frost: bool = season == 3 or (season == 0 and d < 8 and _r(day, 3) < 0.5) or (season == 2 and d > 18 and _r(day, 3) < 0.5)
	return {"rain": wet and season != 3, "snow": wet and season == 3, "wind": wind, "frost": frost}


static func say(day: int) -> String:
	var w := of(day)
	var parts: Array = []
	parts.append("snow" if w.snow else ("rain" if w.rain else "dry"))
	parts.append(w.wind)
	if w.frost:
		parts.append("frost tonight")
	return ", ".join(parts)
