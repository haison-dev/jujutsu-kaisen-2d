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

# Breadth-first search from the destination gives the next gate at the origin.
static func next_gate(zones: Array[Zone], origin: int, goal: int) -> Zone.Gate:
	if origin == goal or goal < 0 or goal >= zones.size(): return null
	var frontier: Array[int] = [goal]
	var visited := {goal: true}
	while not frontier.is_empty():
		var area: int = frontier.pop_front()
		for exit in zones[area].gates:
			if exit.destination == origin: return zones[origin].gate_to(area)
			if visited.has(exit.destination): continue
			visited[exit.destination] = true
			frontier.append(exit.destination)
	return null

static func validation_error(yard: Rect2, zones: Array[Zone]) -> String:
	if zones.is_empty(): return "Missing zones."
	var rows: Array[int] = []
	var regions := PackedInt32Array()
	regions.resize(zones.size())
	for i in zones.size():
		var zone := zones[i]
		if not zone or zone.area != i:
			return "Missing or misplaced zone %d." % i
		if zone.gates.size() < 1 or zone.gates.size() > 2:
			return "Expected one or two gates in zone %d." % i
		if zone.menu_row < 0 or zone.menu_row >= zones.size() or zone.menu_row in rows:
			return "Invalid or duplicate menu row in zone %d." % i
		rows.append(zone.menu_row)
		regions[zone.menu_row] = zone.region
		var error := zone.validation_error(yard, zones.size())
		if not error.is_empty():
			return "%s: %s" % [zone.title, error]
	for row in range(1, regions.size()):
		if regions[row] < regions[row - 1]: return "Group map rows by region."
	for zone in zones:
		var row := zone.menu_row
		if (zone.area == 0) != (row == 0): return "Campus must start the route."
		var expected := 1 if row == 0 or row == zones.size() - 1 else 2
		if zone.gates.size() != expected: return "Invalid route length at zone %d." % zone.area
		for exit in zone.gates:
			var offset := -1 if row > 0 and exit == zone.gates[0] else 1
			if zones[exit.destination].menu_row != row + offset: return "Invalid route order at zone %d." % zone.area
			if not zones[exit.destination].gate_to(zone.area): return "Missing return gate in zone %d." % exit.destination
		if zone.area and not next_gate(zones, zone.area, 0): return "No path back to campus."
	return ""
