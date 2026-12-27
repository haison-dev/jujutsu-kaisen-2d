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
		load("res://world/zones/bamboo_boss.tres"),
		load("res://world/zones/theatre.tres"),
		load("res://world/zones/sewer.tres"),
		load("res://world/zones/satozakura.tres"),
		load("res://world/zones/kyoto_school.tres"),
		load("res://world/zones/kyoto_woods.tres"),
		load("res://world/zones/kyoto_depths.tres"),
		load("res://world/zones/bridge_town.tres"),
		load("res://world/zones/stream.tres"),
		load("res://world/zones/yasohachi.tres"),
		load("res://world/zones/cavern.tres"),
		load("res://world/zones/port.tres"),
		load("res://world/zones/island.tres"),
		load("res://world/zones/lagoon.tres"),
		load("res://world/zones/star_tomb.tres"),
		load("res://world/zones/meiji_station.tres"),
		load("res://world/zones/underpass.tres"),
		load("res://world/zones/shibuya_platform.tres"),
		load("res://world/zones/shibuya_tower.tres"),
		load("res://world/zones/command_post.tres"),
		load("res://world/zones/avenue.tres"),
		load("res://world/zones/crossing.tres"),
		load("res://world/zones/crater.tres"),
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

static func validation_error(zones: Array[Zone]) -> String:
	if zones.is_empty(): return "Missing zones."
	var rows: Array[int] = []
	var regions := PackedInt32Array()
	var route := zones.filter(func(zone: Zone) -> bool: return zone and not zone.is_side_area)
	regions.resize(route.size())
	for i in zones.size():
		var zone := zones[i]
		if not zone or zone.area != i:
			return "Missing or misplaced zone %d." % i
		if not zone.is_side_area:
			if zone.menu_row < 0 or zone.menu_row >= route.size() or zone.menu_row in rows:
				return "Invalid or duplicate menu row in zone %d." % i
			rows.append(zone.menu_row)
			regions[zone.menu_row] = zone.region
		var error := zone.validation_error(zones.size())
		if not error.is_empty():
			return "%s: %s" % [zone.title, error]
	for row in range(1, regions.size()):
		if regions[row] < regions[row - 1]: return "Group map rows by region."
	route.sort_custom(func(a: Zone, b: Zone) -> bool: return a.menu_row < b.menu_row)
	for step in route.size():
		var zone: Zone = route[step]
		if (zone.area == 0) != (step == 0): return "Campus must start the route."
		# The way back comes first, then the way on, then at most one side area.
		var expected: Array[int] = []
		if step > 0: expected.append(route[step - 1].area)
		if step + 1 < route.size(): expected.append(route[step + 1].area)
		var stops: Array[int] = []
		for exit in zone.gates: stops.append(exit.destination)
		if stops.size() > expected.size() and zones[stops.back()].is_side_area: stops.pop_back()
		if stops != expected: return "Invalid route order at zone %d." % zone.area
	for zone in zones:
		if zone.is_side_area:
			if zone.gates.size() != 1: return "Side area %d needs exactly one gate." % zone.area
			var parent := zones[zone.destination]
			if parent.is_side_area or parent.region != zone.region:
				return "Side area %d needs a parent on the main route." % zone.area
		for exit in zone.gates:
			if not zones[exit.destination].gate_to(zone.area): return "Missing return gate in zone %d." % exit.destination
		if zone.area and not next_gate(zones, zone.area, 0): return "No path back to campus."
	return ""
