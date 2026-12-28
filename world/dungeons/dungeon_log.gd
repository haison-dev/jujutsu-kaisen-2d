extends RefCounted

# Runs used today, by level band. A new day fills them up again. Points stay until they are spent.
const RUNS_PER_DAY := 3
const BAND_COUNT := 6
var day := ""
var used: Dictionary[int, int] = {}
# One purse for solo runs and for party runs later.
var points := 0

static func today() -> String:
	return Time.get_date_string_from_system()

func runs_left(band: int) -> int:
	if band < 0 or band >= BAND_COUNT: return 0
	# Turning the clock back does not give the runs back.
	if today() > day: return RUNS_PER_DAY
	return RUNS_PER_DAY - used.get(band, 0)

func use(band: int) -> bool:
	if runs_left(band) <= 0: return false
	if today() > day:
		day = today()
		used.clear()
	used[band] = used.get(band, 0) + 1
	return true

func snapshot() -> Dictionary:
	return {"day": day, "used": used.duplicate(), "points": points}

func restore(data: Variant) -> bool:
	if not data is Dictionary or not data.get("day") is String or not data.get("used") is Dictionary: return false
	if not data.day.is_empty() and (data.day.length() != 10 or Time.get_unix_time_from_datetime_string(data.day) <= 0): return false
	for band in data.used:
		if not band is int or band < 0 or band >= BAND_COUNT: return false
		if not data.used[band] is int or data.used[band] < 1 or data.used[band] > RUNS_PER_DAY: return false
	# Saves from before the points have no entry.
	var saved_points = data.get("points", 0)
	if not saved_points is int or saved_points < 0: return false
	day = data.day
	used.assign(data.used)
	points = saved_points
	return true
