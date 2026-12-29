extends RefCounted

const DAY := 1440
# Checks put their own function here. It returns the fields of Time.get_datetime_dict_from_system().
static var read: Callable = Time.get_datetime_dict_from_system

static func today() -> String:
	var now: Dictionary = read.call()
	return "%04d-%02d-%02d" % [now.year, now.month, now.day]

static func minute() -> int:
	var now: Dictionary = read.call()
	return now.hour * 60 + now.minute

static func label(at: int) -> String:
	@warning_ignore("integer_division")
	return "%02d:%02d" % [at / 60 % 24, at % 60]
