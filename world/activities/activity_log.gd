extends RefCounted

# Runs and goals of the hunting contest today, the own records, and the run under way.
const Clock := preload("res://world/activities/activity_clock.gd")
const Rules := preload("res://world/activities/hunt_rules.gd")
const RECORD_COUNT := 5
const RUN_FIELDS := ["band", "score", "kills", "streak"]
const RECORD_FIELDS := ["score", "kills", "streak"]

var day := ""
var used := 0
# Those of the used runs that started outside the opening hours.
var extra_used := 0
# Goals paid today. They are paid in order, whatever the band.
var goals_paid := 0
# The best runs of each band, best first.
var records: Dictionary[int, Array] = {}
# Saved with every kill, so a closed game loses nothing. Empty between runs.
var current: Dictionary = {}

# Turning the clock back does not give anything back.
func is_new_day() -> bool:
	return Clock.today() > day

func runs_left(rules: Rules) -> int:
	return rules.runs_per_day if is_new_day() else maxi(0, rules.runs_per_day - used)

func extra_left(rules: Rules) -> int:
	return rules.extra_runs if is_new_day() else mini(runs_left(rules), maxi(0, rules.extra_runs - extra_used))

func paid_today() -> int:
	return 0 if is_new_day() else goals_paid

func begin(band: int, is_extra: bool) -> void:
	if is_new_day():
		day = Clock.today()
		used = 0
		extra_used = 0
		goals_paid = 0
	used += 1
	extra_used += int(is_extra)
	current = {"band": band, "score": 0, "kills": 0, "streak": 0, "extra": is_extra}

func add_kill(points: int, streak: int) -> void:
	current.score += points
	current.kills += 1
	current.streak = maxi(current.streak, streak)

# Closes the run and returns its place among the records, or zero. Without a kill the run is given back.
func finish() -> int:
	var run := current
	current = {}
	if run.kills == 0:
		used = maxi(0, used - 1)
		extra_used = maxi(0, extra_used - int(run.extra))
		return 0
	var list: Array = records.get_or_add(run.band, [])
	var place := 0
	while place < list.size() and list[place].score >= run.score: place += 1
	if place >= RECORD_COUNT: return 0
	list.insert(place, {"score": run.score, "kills": run.kills, "streak": run.streak, "day": day})
	if list.size() > RECORD_COUNT: list.resize(RECORD_COUNT)
	return place + 1

func snapshot() -> Dictionary:
	return {"day": day, "used": used, "extra_used": extra_used, "goals_paid": goals_paid,
		"records": records.duplicate(true), "current": current.duplicate()}

func restore(data: Variant) -> bool:
	if not data is Dictionary or not data.get("day") is String or not data.get("records") is Dictionary or not data.get("current") is Dictionary: return false
	if not data.day.is_empty() and not _is_day(data.day): return false
	if not _has_counts(data, ["used", "extra_used", "goals_paid"]): return false
	for band in data.records:
		if not band is int or band < 0 or not data.records[band] is Array or data.records[band].size() > RECORD_COUNT: return false
		for row in data.records[band]:
			if not row is Dictionary or not _has_counts(row, RECORD_FIELDS) or not row.get("day") is String or not _is_day(row.day): return false
	if not data.current.is_empty() and (not _has_counts(data.current, RUN_FIELDS) or not data.current.get("extra") is bool): return false
	day = data.day
	used = data.used
	extra_used = data.extra_used
	goals_paid = data.goals_paid
	records.assign(data.records.duplicate(true))
	# A run without its day cannot be placed among the records.
	current = {} if day.is_empty() else data.current.duplicate()
	return true

func _has_counts(data: Dictionary, fields: Array) -> bool:
	return fields.all(func(field: String) -> bool: return data.get(field) is int and data[field] >= 0)

func _is_day(text: String) -> bool:
	return text.length() == 10 and Time.get_unix_time_from_datetime_string(text) > 0
