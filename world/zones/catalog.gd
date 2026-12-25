extends RefCounted

const Zone := preload("res://world/zones/zone.gd")
# Append only. Mission resources and travel use these area numbers.
# Load after script initialization so nested resources have their scripts attached.
static func load_zones() -> Array[Zone]:
	var zones: Array[Zone] = [
		load("res://world/zones/campus.tres"),
		load("res://world/zones/forest.tres"),
		load("res://world/zones/shrine.tres"),
		load("res://world/zones/roppongi.tres"),
		load("res://world/zones/eishu.tres"),
		load("res://world/zones/jogo.tres"),
		load("res://world/zones/detention_wing.tres"),
		load("res://world/zones/kawasaki.tres"),
	]
	zones.make_read_only()
	return zones

static func validation_error(yard: Rect2, zones: Array[Zone]) -> String:
	if zones.is_empty(): return "Missing zones."
	var rows: Array[int] = []
	for i in zones.size():
		var zone := zones[i]
		if not zone or zone.area != i:
			return "Missing or misplaced zone %d." % i
		if zone.menu_row < 0 or zone.menu_row >= zones.size() or zone.menu_row in rows:
			return "Invalid or duplicate menu row in zone %d." % i
		rows.append(zone.menu_row)
		var error := zone.validation_error(yard, zones.size())
		if not error.is_empty():
			return "%s: %s" % [zone.title, error]
	return ""
