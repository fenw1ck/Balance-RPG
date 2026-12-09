class_name Clock
extends RefCounted
## The game's clock and calendar (9 Dec 2026). One place for the day's pace, so it can be tuned.
##
## Pace: a game day lasts REAL_MINUTES_PER_DAY real minutes (60, so time runs 24 times faster
## than real time). The yardstick walk, Capital to Good Road without stopping, takes 20 real
## minutes = 8 game hours: set out at dawn, arrive by mid-afternoon. A player who stops for what
## they find (about 40 real minutes) takes 16 game hours: dawn to bedtime. At 4 tiles a second
## the road is about 4,800 tiles (4.8 km, 150 chunks), the shrunk distance (docs/world.md, Scale).
##
## The waking day runs from 6:00 am to 2:00 am (20 hours = 50 real minutes); sleeping skips to
## 6:00 am. Seasons are DAYS_PER_SEASON days (28, as in Stardew; the Grime dates fall on day 13).

const REAL_MINUTES_PER_DAY := 60.0
const GAME_MINUTES_PER_REAL_SECOND := 24.0 * 60.0 / (REAL_MINUTES_PER_DAY * 60.0)  # 0.4
const DAY_START := 6 * 60      # minutes after midnight
const DAY_END := 26 * 60       # 2:00 am the next morning: the player passes out if still awake
const DAYS_PER_SEASON := 28
const SEASONS := ["Spring", "Summer", "Fall", "Winter"]

var minute := float(DAY_START)  # minutes since midnight of the current day (may pass 24 * 60)
var day := 1                    # 1 .. DAYS_PER_SEASON
var season := 0
var year := 1


## Advance by real seconds. Returns true when the waking day ran out (2:00 am).
func tick(real_seconds: float) -> bool:
	minute += real_seconds * GAME_MINUTES_PER_REAL_SECOND
	if minute >= DAY_END:
		sleep()
		return true
	return false


## Sleep: the next morning at 6:00 am.
func sleep() -> void:
	minute = DAY_START
	day += 1
	if day > DAYS_PER_SEASON:
		day = 1
		season += 1
		if season >= SEASONS.size():
			season = 0
			year += 1


## Days since Year 1, Spring 1 (0 on the first day): for the Grime's advance and the economy.
func days_elapsed() -> int:
	return ((year - 1) * SEASONS.size() + season) * DAYS_PER_SEASON + day - 1


## Real seconds a walk takes, in game minutes: how much of the day a route uses.
static func game_minutes(real_seconds: float) -> float:
	return real_seconds * GAME_MINUTES_PER_REAL_SECOND


static func time_text(m: float) -> String:
	var t := int(m) % (24 * 60)
	var h := t / 60
	var mm := t % 60
	var ap := "am" if h < 12 else "pm"
	var h12 := h % 12
	if h12 == 0:
		h12 = 12
	return "%d:%02d %s" % [h12, mm - mm % 10, ap]  # shown in steps of ten minutes, as in Stardew


func text() -> String:
	return "Year %d, %s %d · %s" % [year, SEASONS[season], day, time_text(minute)]


## The light over the scene at this minute: night blue, dawn and dusk warm, day white.
static func light(m: float) -> Color:
	var h := fmod(m / 60.0, 24.0)
	var keys := [[0.0, Color(0.35, 0.4, 0.6)], [5.0, Color(0.38, 0.42, 0.62)], [6.5, Color(1.0, 0.82, 0.7)],
		[9.0, Color(1, 1, 1)], [17.0, Color(1, 1, 1)], [19.0, Color(1.0, 0.78, 0.62)],
		[21.0, Color(0.42, 0.45, 0.66)], [24.0, Color(0.35, 0.4, 0.6)]]
	for i in keys.size() - 1:
		if h <= keys[i + 1][0]:
			var f: float = (h - keys[i][0]) / (keys[i + 1][0] - keys[i][0])
			return (keys[i][1] as Color).lerp(keys[i + 1][1], f)
	return keys[0][1]
