extends RefCounted

# The seven regions share one coastline. Centers are in local map pixels.
const Zone := preload("res://world/zones/zone.gd")
const SEA := preload("res://world/map/atlas.png")
const AtlasPanel := preload("res://world/map/atlas_panel.gd")
const Spawn := preload("res://world/encounters/encounter_spawn.gd")
const TAB := Rect2(796, 75, 137, 36)
const CHAPTER := Rect2(730, 606, 203, 48)
const LOCAL := Rect2(380, 75, 145, 36)
const LOCATE := Rect2(657, 75, 130, 36)
const CLOSE := Vector2(927, 22)
const TRACK := Rect2(-26, 218, 44, 276)
const PLUS := Vector2(-4, 177)
const MINUS := Vector2(-4, 535)
const ISLANDS := [
	Vector2(118, 108), Vector2(333, 108), Vector2(553, 108), Vector2(772, 108),
	Vector2(739, 318), Vector2(443, 318), Vector2(164, 318)
]
# Only the painted landmark of each region gets a marker on the overview.
const LANDMARKS := [
	Vector2(99, 147), Vector2(344, 155), Vector2(532, 164), Vector2(775, 91),
	Vector2(733, 349), Vector2(443, 364), Vector2(166, 369)
]
const COAST_BENDS := {
	Vector2i(0, 1): [Vector2(154, 160), Vector2(210, 146), Vector2(281, 163)],
	Vector2i(1, 2): [Vector2(412, 143), Vector2(476, 153)],
	Vector2i(2, 3): [Vector2(613, 144), Vector2(671, 130), Vector2(711, 111)],
	Vector2i(3, 4): [Vector2(835, 84), Vector2(849, 138), Vector2(875, 205), Vector2(838, 294), Vector2(815, 337)],
	Vector2i(4, 5): [Vector2(657, 365), Vector2(564, 353), Vector2(525, 363)],
	Vector2i(5, 6): [Vector2(369, 368), Vector2(308, 350), Vector2(241, 363)]
}
# Tokyo's terrain.png is reserved for the separate, layered route diagram.
const TERRAIN := [
	"tokyo/region", "kawasaki/terrain", "kyoto/terrain", "yasohachi/terrain",
	"okinawa/terrain", "outer_shibuya/terrain", "shibuya/terrain"
]
# Feet of the painted landmarks in the 895 × 461 map frame.
const POINTS := {
	0: Vector2(413, 233), 1: Vector2(309, 375), 2: Vector2(106, 292), 3: Vector2(128, 121),
	4: Vector2(365, 81), 6: Vector2(622, 117), 5: Vector2(736, 282), 8: Vector2(538, 371),
	7: Vector2(163, 282), 9: Vector2(350, 169), 10: Vector2(560, 322), 11: Vector2(755, 165),
	12: Vector2(173, 265), 13: Vector2(449, 154), 14: Vector2(734, 333),
	15: Vector2(136, 168), 16: Vector2(341, 341), 17: Vector2(555, 128), 18: Vector2(752, 321),
	19: Vector2(153, 312), 20: Vector2(339, 154), 21: Vector2(589, 330), 22: Vector2(753, 176),
	23: Vector2(139, 201), 24: Vector2(352, 346), 25: Vector2(562, 152), 26: Vector2(733, 287),
	27: Vector2(145, 313), 28: Vector2(369, 143), 29: Vector2(575, 349), 30: Vector2(747, 157)
}
# Intermediate bends follow the terrain. Each exit has its own approach on
# either side of the border. An entry here can never create a new connection.
const BENDS := {
	Vector2i(0, 1): [Vector2(359, 240), Vector2(309, 235), Vector2(272, 277), Vector2(316, 337)],
	Vector2i(1, 2): [Vector2(260, 363), Vector2(213, 307), Vector2(167, 285)],
	Vector2i(1, 8): [Vector2(366, 383), Vector2(450, 352)],
	Vector2i(2, 3): [Vector2(40, 266), Vector2(61, 212), Vector2(43, 164), Vector2(83, 126)],
	Vector2i(3, 4): [Vector2(188, 118), Vector2(268, 87), Vector2(311, 90)],
	Vector2i(4, 6): [Vector2(455, 77), Vector2(525, 109), Vector2(570, 122)],
	Vector2i(5, 6): [Vector2(659, 251), Vector2(648, 206), Vector2(719, 155), Vector2(696, 119)],
	Vector2i(5, 7): [Vector2(821, 263), Vector2(851, 210), Vector2(784, 133)],
	Vector2i(7, 5): [Vector2(74, 289), Vector2(30, 270), Vector2(24, 189), Vector2(81, 131)],
	Vector2i(7, 9): [Vector2(216, 274), Vector2(252, 223), Vector2(242, 196), Vector2(272, 166)],
	Vector2i(9, 10): [Vector2(421, 171), Vector2(460, 201), Vector2(473, 269), Vector2(514, 311)],
	Vector2i(10, 11): [Vector2(612, 302), Vector2(649, 255), Vector2(642, 206), Vector2(677, 167)],
	Vector2i(11, 12): [Vector2(838, 170), Vector2(864, 217), Vector2(794, 306), Vector2(826, 364)],
	Vector2i(12, 11): [Vector2(77, 248), Vector2(54, 198), Vector2(111, 148)],
	Vector2i(12, 13): [Vector2(245, 247), Vector2(314, 175), Vector2(370, 159)],
	Vector2i(13, 14): [Vector2(545, 145), Vector2(589, 176), Vector2(581, 258), Vector2(643, 318)],
	Vector2i(14, 15): [Vector2(835, 314), Vector2(864, 224), Vector2(795, 139)],
	Vector2i(15, 14): [Vector2(56, 171), Vector2(31, 230), Vector2(108, 339)],
	Vector2i(15, 16): [Vector2(219, 162), Vector2(266, 191), Vector2(249, 265), Vector2(287, 326)],
	Vector2i(16, 17): [Vector2(420, 297), Vector2(435, 209), Vector2(468, 137)],
	Vector2i(17, 18): [Vector2(651, 113), Vector2(693, 154), Vector2(642, 259), Vector2(688, 310)],
	Vector2i(18, 19): [Vector2(846, 290), Vector2(865, 228), Vector2(781, 129)],
	Vector2i(19, 18): [Vector2(65, 298), Vector2(45, 236), Vector2(111, 153)],
	Vector2i(19, 20): [Vector2(206, 288), Vector2(224, 213), Vector2(263, 154)],
	Vector2i(20, 21): [Vector2(420, 146), Vector2(488, 191), Vector2(469, 259), Vector2(514, 317)],
	Vector2i(21, 22): [Vector2(651, 301), Vector2(634, 225), Vector2(681, 181)],
	Vector2i(22, 23): [Vector2(831, 171), Vector2(865, 222), Vector2(811, 285), Vector2(771, 358)],
	Vector2i(23, 22): [Vector2(58, 211), Vector2(35, 257), Vector2(123, 354)],
	Vector2i(23, 24): [Vector2(218, 188), Vector2(257, 225), Vector2(253, 308), Vector2(306, 348)],
	Vector2i(24, 25): [Vector2(431, 311), Vector2(448, 215), Vector2(479, 161)],
	Vector2i(25, 26): [Vector2(632, 143), Vector2(676, 164), Vector2(654, 251)],
	Vector2i(26, 27): [Vector2(826, 263), Vector2(858, 176), Vector2(806, 127)],
	Vector2i(27, 26): [Vector2(47, 290), Vector2(34, 216), Vector2(114, 124)],
	Vector2i(27, 28): [Vector2(210, 319), Vector2(265, 267), Vector2(343, 243), Vector2(370, 184)],
	Vector2i(28, 29): [Vector2(442, 205), Vector2(476, 201), Vector2(506, 255), Vector2(538, 290)],
	Vector2i(29, 30): [Vector2(636, 317), Vector2(737, 270), Vector2(831, 218), Vector2(829, 165)]
}
const TEAL := Color("165359")
# A hunt more than ten levels away still drops loot but no longer grants experience.
func needs_hint(g: CampusGame) -> bool:
	if g.dungeons.active or g.director.event or not g.zone.encounter: return false
	var rules := g.progress.GROWTH
	return g.zone.encounter.individual_respawn and g.level < rules.MAX_LEVEL and absi(g.level - g.zone.encounter.mob_level) > rules.LEVEL_RANGE

var active := false
var selected := -1
var overview: bool:
	get: return active and selected < 0
var terrain: Texture2D
var places: Array[int] = []
var paths: Array[Vector2i] = []
var exits: Array[Vector2i] = []
var overview_markers: Dictionary[int, Vector2] = {}
var island_paths: Dictionary[Vector2i, PackedVector2Array] = {}
var _roads: Array[PackedVector2Array] = []
var sliding := false
var bosses: Dictionary[int, String] = {}
var residents: Dictionary[int, PackedStringArray] = {}
var farm_levels: Dictionary[int, int] = {}
var world_boss_area := -1
var _patches: Dictionary[int, ArrayMesh] = {}

func tab_rect(index: int) -> Rect2:
	return Rect2(961, 123 + index * 66, 270 if index == selected else 254, 59)

func tab_at(cursor: Vector2) -> int:
	for i in ISLANDS.size():
		var tab := tab_rect(i)
		var cut := 20.0 * (cursor.y - tab.position.y) / tab.size.y
		if tab.has_point(cursor) and cursor.x < tab.end.x - cut: return i
	return -1

func slide(view, y: float) -> void:
	var amount := clampf((TRACK.end.y - y) / TRACK.size.y, 0.0, 1.0)
	view.magnify(lerpf(1.0, view.max_zoom, amount) - view.zoom, view.AREA.size * 0.5)

func press(view, cursor: Vector2) -> void:
	if cursor.distance_to(CLOSE) < 30:
		view.hide()
	elif LOCAL.has_point(cursor):
		view.open_map(false)
	elif TAB.has_point(cursor):
		select(view, -1)
	elif LOCATE.has_point(cursor):
		select(view, view.g.zone.region)
		view.selected_stop = view.g.map_index
	elif active and CHAPTER.has_point(cursor):
		locate_chapter(view)
	elif view.AREA.has_point(cursor):
		if overview:
			var island := island_at(cursor - view.AREA.position)
			if island >= 0: select(view, island)
		else:
			view.pressed = cursor
			view.dragging = false
	elif not overview and TRACK.grow(8).has_point(cursor):
		sliding = true
		slide(view, cursor.y)
	elif not overview and (cursor.distance_to(PLUS) <= 24 or cursor.distance_to(MINUS) <= 24):
		view.magnify(view.ZOOM_STEP if cursor.y < TRACK.position.y else -view.ZOOM_STEP, view.AREA.size * 0.5)
	elif not view.is_route:
		var tab := tab_at(cursor)
		if tab >= 0: select(view, tab)

# Mark encounter sites, including replayable chapters. Obstacles have no boss.
func _boss_at(game: CampusGame, area: int) -> String:
	if game.dungeons.active:
		return game.dungeons.boss(game.dungeons.band) if area == game.map_index else ""
	if area == world_boss_area: return game.encounters.sukuna.boss_name
	if area == game.map_index:
		for actor in game.targets:
			if actor.boss and actor.hp > 0: return actor.boss_name
		if area not in [game.SHRINE, game.FOREST_BOSS]: return ""
	var chapter := game.progress.story.fight_at(area, true)
	if chapter == null: return game.encounters.boss_name(area)
	for spawn in chapter.fight.spawns:
		if spawn.kind not in [Spawn.Kind.FOREST_BOSS, Spawn.Kind.SHRINE_BOSS, Spawn.Kind.HOSTAGE_CURSE, Spawn.Kind.FINGER_BEARER]: continue
		if spawn.has_skin():
			return spawn.skin_title
		return spawn.title
	return ""

func live_boss(g: CampusGame, area: int) -> bool:
	return area == g.map_index and g.targets.any(func(actor) -> bool: return actor.boss and actor.hp > 0)

func side_jobs(g: CampusGame, area: int) -> PackedStringArray:
	var jobs := PackedStringArray()
	if g.dungeons.active: return jobs
	var q := g.progress.quests
	for quest in q.ALL + q.HUNTS:
		if q.paid(quest) or not q.available(quest, g.progress.forest_complete, g.progress.story): continue
		var hunt: bool = quest in q.HUNTS
		var board: int = quest.board if hunt else 0
		var title: String = "săn" if hunt else "việc phụ"
		if q.ready(quest):
			if area == board: jobs.append("Trả " + title)
		elif not q.accepted(quest):
			if area == board: jobs.append("Nhận " + title)
		elif (area in quest.areas if hunt else area == g.SHRINE):
			jobs.append(("Săn " if hunt else "Phụ ") + q.tally(quest))
	if jobs.size() == 2 and jobs[0] == jobs[1]:
		return PackedStringArray([jobs[0].replace("việc phụ", "2 việc")])
	return jobs

func needs_level(g: CampusGame) -> bool:
	var story := g.progress.story
	return g.training >= g.Progress.Tutorial.Progress.COMPLETE and story.step == story.Step.OFFER and g.level < story.current.min_level

func refresh_sites(g: CampusGame) -> void:
	bosses.clear()
	farm_levels.clear()
	world_boss_area = -1
	var hunt := g.progress.sukuna
	if hunt.AREA in places and not g.dungeons.active and g.progress.story.finished("s17"):
		# A story encounter temporarily replaces the hunt. Its cooldown does not.
		if hunt.AREA != g.map_index or not g.director.event: world_boss_area = hunt.AREA
	for area in places:
		var zone := g.zones[area]
		if not g.dungeons.active and not zone.is_side_area and zone.encounter and zone.encounter.individual_respawn:
			farm_levels[area] = zone.encounter.mob_level
		var boss := _boss_at(g, area)
		if not boss.is_empty(): bosses[area] = boss
	_collect_residents(g)

func _collect_residents(game: CampusGame) -> void:
	residents.clear()
	if game.dungeons.active: return
	for npc in game.residents:
		if npc.area not in places or not npc.turns: continue
		if npc.id == game.Npc.NANAMI and not game.progress.story.completed(game.Story.JOGO): continue
		if not residents.has(npc.area): residents[npc.area] = PackedStringArray()
		residents[npc.area].append(npc.title)

func chapter_target(g: CampusGame) -> int:
	var story := g.progress.story
	if g.dungeons.active or story.step == story.Step.COMPLETE: return -1
	if g.training < g.Progress.Tutorial.Progress.COMPLETE: return 0
	return g.guide.chapter_area(g)

# A chapter remains locked until its reward has been collected at the giver.
func chapter_action(g: CampusGame, area: int) -> String:
	var story := g.progress.story
	if area != chapter_target(g) or g.training < g.Progress.Tutorial.Progress.COMPLETE: return ""
	if story.step not in [story.Step.OFFER, story.Step.REPORT] or needs_level(g): return ""
	var giver := g.Npc.TEACHER if area == 0 else (g.Npc.NANAMI if area == g.KAWASAKI else g.Npc.ENVOY)
	for npc in g.residents:
		if npc.area == area and npc.id == giver:
			var action := "Nhận thưởng" if story.step == story.Step.REPORT else "Nhận nhiệm vụ"
			return action + " · " + npc.title
	return ""

func locate_chapter(view) -> void:
	var area := chapter_target(view.g)
	if area == -1: return
	select(view, view.g.zones[area].region)
	view.selected_stop = area

func suggest(view) -> void:
	var g: CampusGame = view.g
	var area := g.guide.farm_area(g)
	var mob := g.zones[area].encounter.mob_level
	view.open_map(true)
	if absi(mob - g.level) <= g.progress.GROWTH.LEVEL_RANGE:
		select(view, g.zones[area].region)
		view.selected_stop = area
	else:
		select(view, g.zones[g.progress.story.current.giver_area].region)

func select(view, index: int) -> void:
	view.prepare_world()
	selected = index
	active = true
	sliding = false
	bosses.clear()
	places.clear()
	paths.clear()
	exits.clear()
	overview_markers.clear()
	island_paths.clear()
	_roads.clear()
	_patches.clear()
	view.selected_stop = -1
	view.reset_hover()
	view.pressed = Vector2.INF
	view.dragging = false
	view.reset_view(false)
	if overview:
		terrain = SEA
		_build_overview(view.g)
		for i in ISLANDS.size():
			_patches[i] = _build_patch(i, view.AREA.size)
	else:
		terrain = load("res://world/regions/%s.png" % TERRAIN[index])
		for zone: Zone in view.g.zones:
			if zone.region != selected: continue
			places.append(zone.area)
			_patches[zone.area] = _build_patch(zone.area, view.AREA.size)
			# Both gates describe the same road. Keep just one copy inside a region.
			for gate in zone.gates:
				var edge := Vector2i(zone.area, gate.destination)
				if view.g.zones[gate.destination].region != selected:
					exits.append(edge)
					_roads.append(_road(POINTS[edge.x], exit_rect(view, edge).get_center(), BENDS.get(edge, [])))
				elif zone.area < gate.destination:
					paths.append(edge)
					_roads.append(_road(POINTS[edge.x], POINTS[edge.y], BENDS.get(edge, [])))
	refresh_sites(view.g)
	view.refresh()

func _build_overview(game: CampusGame) -> void:
	for region in LANDMARKS.size():
		overview_markers[region] = LANDMARKS[region]
	for zone: Zone in game.zones:
		for gate in zone.gates:
			var other: Zone = game.zones[gate.destination]
			if zone.region >= other.region: continue
			var edge := Vector2i(zone.region, other.region)
			island_paths[edge] = _road(overview_markers[edge.x], overview_markers[edge.y], COAST_BENDS.get(edge, []))

func island_at(p: Vector2) -> int:
	for i in ISLANDS.size():
		var box := Rect2(ISLANDS[i] - Vector2(102, 90), Vector2(204, 202))
		if box.has_point(p): return i
	return -1

func _patch_rect(id: int) -> Rect2:
	if overview:
		var half := Vector2(110, 90) if id < 4 else Vector2(137, 87)
		return Rect2(ISLANDS[id] - half - Vector2(0, 12), half * 2)
	var radius := Vector2(120, 90) if selected == Zone.Region.TOKYO else Vector2(148, 111)
	return Rect2(POINTS[id] - Vector2(0, 40) - radius, radius * 2)

# A feathered edge blends the moving landmark into its surroundings. Build once
# per selection. Both the shadow and the painting reuse this normalized mesh.
func _build_patch(id: int, canvas: Vector2) -> ArrayMesh:
	const SEGMENTS := 40
	var source := _patch_rect(id)
	var vertices := PackedVector2Array([Vector2(0.5, 0.5)])
	var colors := PackedColorArray([Color.WHITE])
	var indices := PackedInt32Array()
	var solid := 0.74 if overview else 0.62
	for i in SEGMENTS:
		var ray := Vector2.from_angle(TAU * i / SEGMENTS)
		if overview:
			# A wider shoulder keeps the bridge and the station's platform intact.
			ray /= pow(pow(ray.x, 4) + pow(ray.y, 4), 0.25)
		ray *= 0.5
		vertices.append(vertices[0] + ray * solid)
		vertices.append(vertices[0] + ray)
		colors.append(Color.WHITE)
		colors.append(Color(Color.WHITE, 0))
		var a := 1 + i * 2
		var b := 1 + ((i + 1) % SEGMENTS) * 2
		indices.append_array([0, a, b, a, a + 1, b, b, a + 1, b + 1])
	var uvs := PackedVector2Array()
	for p in vertices:
		uvs.append((source.position + p * source.size) / canvas)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var patch := ArrayMesh.new()
	patch.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return patch

func raised_rect(view, id: int) -> Rect2:
	var rect := _patch_rect(id)
	var amount := smoothstep(0.0, 1.0, view.lift[id])
	var extra := rect.size * (0.06 * amount)
	var height := (6.0 + 2.5 * sin(view.hover_time * 5.0)) * amount
	var at: Vector2 = view.pan + rect.position * view.zoom - extra * 0.5 - Vector2(0, height)
	return Rect2(at, rect.size * view.zoom + extra)

func paint_hover(view, layer: Control) -> void:
	for id in _patches:
		if view.lift[id] == 0.0: continue
		var patch := _patches[id]
		var base := _patch_rect(id)
		var shade := Transform2D(0, base.size * view.zoom, 0, view.pan + base.position * view.zoom)
		layer.draw_mesh(patch, null, shade, Color(0.07, 0.06, 0.09, 0.24 * view.lift[id]))
		var raised := raised_rect(view, id)
		layer.draw_mesh(patch, terrain, Transform2D(0, raised.size, 0, raised.position))

func point(view, area: int) -> Vector2:
	return view.pan + POINTS[area] * view.zoom

func exit_rect(view, edge: Vector2i) -> Rect2:
	var left: bool = view.g.zones[edge.y].region < selected
	var at := Vector2(95 if left else 800, 56 if POINTS[edge.x].y >= 230 else 400)
	var center: Vector2 = view.pan + at * view.zoom
	return Rect2(center - Vector2(83, 19), Vector2(166, 38))

func follow_exit(view, p: Vector2) -> bool:
	for edge in exits:
		if exit_rect(view, edge).has_point(p):
			select(view, view.g.zones[edge.y].region)
			view.selected_stop = edge.y
			return true
	return false

# Drawing and hit testing share the same bounds, even after dragging and zooming.
func caption(view, area: int) -> Rect2:
	var text: String = view.g.zones[area].title
	var width := maxf(110, view.hud.font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 40)
	var center := point(view, area) + Vector2.DOWN * 32
	# Keep the diagonal boulevard visible on the approach to Shibuya Crossing.
	if area == 28: center.x -= width * 0.5 + 12
	return Rect2(center - Vector2(width * 0.5, 15), Vector2(width, 30))

func area_at(view, p: Vector2) -> int:
	for area in places:
		if caption(view, area).has_point(p): return area
	for area in places:
		var delta: Vector2 = (p - point(view, area)) / view.zoom + Vector2(0, 36)
		delta /= Vector2(83, 67)
		if delta.length_squared() <= 1.0: return area
	return -1

func paint(view) -> void:
	if overview:
		_paint_islands(view)
		return
	var art: Control = view.art
	art.draw_set_transform(view.pan, 0.0, Vector2.ONE * view.zoom)
	for road in _roads:
		_trail(art, road, 6.0 / view.zoom)
	art.draw_set_transform(Vector2.ZERO)
	for edge in exits:
		var rect := exit_rect(view, edge)
		var region: int = view.g.zones[edge.y].region
		var title: String = Zone.REGION_TITLES[region]
		art.draw_style_box(_exit_style(), rect)
		view.label(art, "‹  " + title if region < selected else title + "  ›", rect.get_center(), 16, view.PAPER)
	var objective := chapter_target(view.g)
	for i in places:
		var pos := point(view, i)
		var focus: bool = view.hovered == i or view.selected_stop == i
		if focus: art.draw_circle(pos, 17, Color("ffdf9155"), true, -1, true)
		AtlasPanel.draw_site(view, pos, i, objective, focus)

func _exit_style() -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = TEAL
	box.border_color = Color("ffdd89")
	box.set_border_width_all(2)
	box.set_corner_radius_all(18)
	return box

func _road(start: Vector2, finish: Vector2, bends: Array, dash := 6.0) -> PackedVector2Array:
	var knots := PackedVector2Array([start])
	knots.append_array(PackedVector2Array(bends))
	knots.append(finish)
	var curve := Curve2D.new()
	curve.bake_interval = 2.0
	for i in knots.size():
		var previous := knots[maxi(i - 1, 0)]
		var next := knots[mini(i + 1, knots.size() - 1)]
		var tangent := previous.direction_to(next) * 0.34
		curve.add_point(knots[i], -tangent * previous.distance_to(knots[i]), tangent * knots[i].distance_to(next))
	return _sample_route(curve, dash)

# Each pair forms one dash. The continuous track and dashes share both endpoints.
func _sample_route(curve: Curve2D, dash: float) -> PackedVector2Array:
	var length := curve.get_baked_length()
	var pairs := maxi(1, ceili(length / (dash * 2.0)))
	var points := PackedVector2Array()
	for i in pairs * 2:
		points.append(curve.sample_baked(length * i / (pairs * 2 - 1)))
	return points

func _trail(art: Control, path: PackedVector2Array, width: float) -> void:
	art.draw_polyline(path, Color("51351a77"), width, true)
	art.draw_polyline(path, Color("ffeab2ea"), width * 0.74, true)
	art.draw_multiline(path, Color("b85f24"), width * 0.44, true)

func _paint_islands(view) -> void:
	var art: Control = view.art
	for edge in island_paths:
		_trail(art, island_paths[edge], 5.0)
	for i in Zone.REGION_TITLES.size():
		var spot := overview_markers[i]
		var here: bool = i == view.g.zone.region
		var radius := 7.5 if here or view.hovered == i else 6.0
		art.draw_circle(spot, radius + 1.5, Color("633d25"), true, -1, true)
		art.draw_circle(spot, radius, view.PAPER, true, -1, true)
		art.draw_circle(spot, radius - 2.0, Color("f99b27") if here else Color("6da646"), true, -1, true)
		var center: Vector2 = ISLANDS[i] + Vector2(0, 89)
		var title: String = Zone.REGION_TITLES[i]
		var width := maxf(116, view.hud.font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 26)
		var levels: Vector2i = Zone.REGION_LEVELS[i]
		var box: StyleBoxFlat = view.destination_style(here, false, i)
		art.draw_style_box(box, Rect2(center - Vector2(width * 0.5, 23), Vector2(width, 46)))
		view.label(art, title, center - Vector2(0, 10), 18, view.PAPER)
		view.label(art, "Cấp %d–%d" % [levels.x, levels.y], center + Vector2(0, 10), 15, view.GOLD)

func preview_area(view) -> int:
	if overview: return view.g.map_index
	if view.hovered in places: return view.hovered
	if view.selected_stop in places: return view.selected_stop
	if view.g.map_index in places: return view.g.map_index
	return places[0]

func draw_panel(view) -> void:
	AtlasPanel.draw(view)
