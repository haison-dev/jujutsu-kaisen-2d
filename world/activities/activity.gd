extends Resource

# One entry of the activity board, in the order of CampusGame.EVENTS.
const Clock := preload("res://world/activities/activity_clock.gd")

@export var id: StringName
@export var title: String
@export var summary: String
# Opening hours in minutes after midnight, in order and within one day.
@export var windows: Array[Vector2i] = []
# Played against other people, so it stays shut until the game has a server.
@export var needs_network := false

func valid() -> bool:
	if id.is_empty() or title.is_empty() or summary.is_empty(): return false
	var from := 0
	for window in windows:
		if window.x < from or window.y <= window.x or window.y > Clock.DAY: return false
		from = window.y
	return needs_network or not windows.is_empty()

func is_open(minute: int) -> bool:
	return windows.any(func(window: Vector2i) -> bool: return minute >= window.x and minute < window.y)

# The next start after this minute. The first one tomorrow lies past the end of the day.
func next_start(minute: int) -> int:
	for window in windows:
		if window.x > minute: return window.x
	return windows[0].x + Clock.DAY

func schedule() -> String:
	return "  ·  ".join(windows.map(func(window: Vector2i) -> String: return "%s–%s" % [Clock.label(window.x), Clock.label(window.y)]))
