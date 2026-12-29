extends Node2D

const Curse := preload("res://characters/enemies/forest_curse.gd")
const Stationary := preload("res://world/zones/sewer/stationary.gd")
const Victim := preload("res://world/zones/sewer/victim.gd")
const Props := preload("res://world/map/region_art.gd")
const Zone := preload("res://world/zones/zone.gd")
const RegionAtlas := preload("res://world/map/region_atlas.gd")
const Trail := preload("res://world/map/trail.gd")
const WORLD := preload("res://world/regions/tokyo/terrain.png")
const HEADING := preload("res://world/map/heading.png")
const PLATE := preload("res://world/map/paper.png")
const PLATE_FOCUS := preload("res://world/map/paper_focus.png")
const HEADING_RECT := Rect2(0, 0, 225, 83)
const OVERVIEW := Rect2(397, 75, 128, 36)
const CAMPUS := Rect2(535, 75, 112, 36)
const EAST := Rect2(657, 75, 130, 36)
const CAMPUS_ZOOM := 1.84
const REGION_HEADER := 36.0
const REGION_COLORS := [Color("67162b"), Color("165359")]
const WORLD_MAX_ZOOM := 3.75
const ZOOM_STEP := 0.25
const CAPTION_SMALL := 11
const CAPTION_LARGE := 14
const LIFT_SECONDS := 0.17
const INK := Color("391b22")
const WINE := Color("67162b")
const GOLD := Color("e1b26b")
const PAPER := Color("ffedc2")
const BLUE := Color("55d5ff")
const GREEN := Color("9aef50")
const AREA := Rect2(38,123,895,461)
const CONTINUE_BUTTON := Rect2(950, 594, 205, 36)
const STOP_RADIUS := 12.0
const CLOSE := Vector2(1170,30)
const TABS := [Rect2(949,124,207,51),Rect2(949,183,207,51)]
const LINKS := [Rect2(950,431,205,48), Rect2(950,479,205,48), Rect2(950,527,205,48)]
const LOCAL_ACTIONS: Array[int] = [0, 1]
const FOREST_ACTIONS: Array[int] = [0, 1, 2]

var hud: CampusHUD
var g: CampusGame:
	get: return hud.g
var world := false
var regions := RegionAtlas.new()
var zoom := 1.0
var pan := Vector2.ZERO
var pressed := Vector2.INF
var dragging := false
var hovered := -1
var hovered_stop := -1
var selected_stop := -1
var lift := PackedFloat32Array()
var footprints: Array[BitMap] = []
var trails: Array[Trail] = []
var world_areas: Array[int] = []
var art := Control.new()
var _caption_widths: Dictionary[int, PackedFloat32Array] = {}
var _symbols: Array[int] = []
var _marker_time := 0.0

func _init(owner_hud: CampusHUD) -> void:
	hud = owner_hud

func link(index: int) -> Rect2:
	if not world: return LINKS[index]
	if regions.active:
		if index not in regions.places: return Rect2()
		var rect := regions.caption(self, index)
		rect.position += AREA.position
		return rect
	var zone := g.zones[index]
	var height := (327.0 - REGION_HEADER * REGION_COLORS.size()) / world_areas.size()
	var top := 254.0 + zone.menu_row * height + REGION_HEADER * (zone.region + 1)
	return Rect2(950, top, 205, height)

func region_header(region: int) -> Rect2:
	var first := INF
	for area in world_areas:
		if g.zones[area].region == region: first = minf(first, link(area).position.y)
	return Rect2(955, first - REGION_HEADER + 3, 195, REGION_HEADER - 6)

func draw_region(region: int) -> void:
	var rect := region_header(region)
	if not rect.position.is_finite(): return
	var levels: Vector2i = Zone.REGION_LEVELS[region]
	var name := String(Zone.REGION_TITLES[region]).to_upper()
	var tier := "Cấp %d–%d" % [levels.x, levels.y]
	panel(rect, REGION_COLORS[region], GOLD, 6)
	var mid := rect.get_center()
	label(self, name, mid - Vector2(42, 0), 16, PAPER)
	draw_line(mid + Vector2(14, -8), mid + Vector2(14, 8), GOLD, 1)
	label(self, tier, mid + Vector2(55, 0), 15, Color("ffe199"))

func _ready() -> void:
	hide()
	add_child(art)
	art.position = AREA.position
	art.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	art.size = AREA.size
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.clip_contents = true
	art.draw.connect(draw_map)

func _prepare_world() -> void:
	trails.resize(g.zones.size())
	footprints.resize(g.zones.size())
	for zone in g.zones:
		# A side area can share its parent's landmark without adding a route stop.
		if not zone.landmark_art: continue
		world_areas.append(zone.area)
		var mask := BitMap.new()
		mask.create_from_image_alpha(zone.landmark_art.get_image(), 0.18)
		footprints[zone.area] = mask
		if zone.area == 0: continue
		var start := landmark_base(zone.destination)
		trails[zone.area] = Trail.new(start, landmark_base(zone.area), zone.trail_offsets)
		if zone.area == g.KAWASAKI:
			# The east branch spans the broad channel beyond the stream.
			var route: Trail = trails[zone.area]
			var middle := route.get_stop_position()
			var end := route.knots[-1]
			route.bridges.append(Transform2D(middle.angle_to_point(end), Vector2(2.8, 1.25), 0, middle.lerp(end, 0.44)))
	# Titles and the HUD font are fixed for the lifetime of this map.
	for size: int in [CAPTION_SMALL, CAPTION_LARGE]:
		var widths := PackedFloat32Array()
		for zone in g.zones:
			var bounds := hud.font.get_string_size(zone.title, HORIZONTAL_ALIGNMENT_LEFT, -1, size)
			widths.append(ceilf(bounds.x) + size * 2)
		_caption_widths[size] = widths

func open_map(global_view := false) -> void:
	world = global_view
	regions.active = false
	hovered = -1
	hovered_stop = -1
	selected_stop = -1
	if world and footprints.is_empty(): _prepare_world()
	lift.resize(g.zones.size())
	lift.fill(0.0)
	dragging = false
	pressed = Vector2.INF
	show()
	if world:
		regions.select(self, g.zone.region)
		return
	reset_view(false)
	refresh()

func target_symbol(actor) -> int:
	if g.map_index == 0: return 5
	if actor is Victim: return 9
	if actor is Stationary: return 10
	if actor.boss: return 4
	if actor is Curse and actor.elite: return 6
	return 3

func _prepare_symbols() -> void:
	var old := _symbols
	_symbols = [0]
	if not g.npcs.is_empty(): _symbols.append(1)
	var inquiry := g.progress.s05
	if g.map_index == inquiry.mission.area and inquiry.step == inquiry.Step.INVESTIGATE:
		for i in Props.TITLES.size():
			if not inquiry.has_clue(i):
				_symbols.append(7)
				break
	if Props.way_out(g).is_finite(): _symbols.append(8)
	var respawn: bool = not g.dungeons.active and not g.director.event and g.zone.encounter and g.zone.encounter.individual_respawn
	for actor in g.targets:
		if actor.hp <= 0 and not respawn: continue
		var kind := target_symbol(actor)
		if kind not in _symbols: _symbols.append(kind)
	if not g.dungeons.active: _symbols.append(2)
	if old != _symbols: queue_redraw()

func _set_pan(offset: Vector2) -> void:
	pan = offset.clamp(AREA.size * (1 - zoom), Vector2.ZERO)

func reset_view(focus_campus: bool) -> void:
	zoom = CAMPUS_ZOOM if focus_campus else 1.0
	pan = Vector2.ZERO
	if focus_campus:
		var center := (g.zones[g.SHRINE].landmark + g.zones[g.KAWASAKI].landmark) * 0.5 - Vector2(0.01, 0.077)
		_set_pan(AREA.size * (Vector2(0.5, 0.5) - center * zoom))

func refresh() -> void:
	if not world: _prepare_symbols()
	position = (hud.size_ui()-Vector2(1194,650))*0.5
	queue_redraw()
	art.queue_redraw()

func _process(dt: float) -> void:
	if not visible: return
	if position != (hud.size_ui() - Vector2(1194,650)) * 0.5: refresh()
	if not world:
		_prepare_symbols()
		art.queue_redraw()
		return
	if regions.active:
		_marker_time -= dt
		if _marker_time <= 0.0:
			_marker_time = 0.25
			regions.refresh_sites(g)
			queue_redraw()
			art.queue_redraw()
		return
	advance_hover(dt)

func advance_hover(dt: float) -> void:
	var changed := false
	for i in lift.size():
		var goal := 1.0 if i == hovered else 0.0
		if lift[i] == goal: continue
		lift[i] = move_toward(lift[i], goal, dt / LIFT_SECONDS)
		changed = true
	if changed: art.queue_redraw()

func update_hover(cursor: Vector2) -> void:
	var stop := -1
	var next := -1
	if world and not dragging:
		if not regions.active and AREA.has_point(cursor): stop = stop_at(cursor - AREA.position)
		next = stop if stop > 0 else zone_at(cursor)
	if next == hovered and stop == hovered_stop: return
	hovered_stop = stop
	hovered = next
	queue_redraw()
	art.queue_redraw()

func go_to(index: int) -> void:
	if world:
		_go_to_zone(index)
	elif g.dungeons.active:
		hide()
		if index == 0: g.guide.follow(g, 0)
		else: hud.dungeons.request_exit(g)
	elif index == 2 and g.map_index != g.FOREST:
		hide()
		g.request_gate(g.zone.gates[1])
	elif index == 2 and g.map_index == g.FOREST:
		hide()
		g.walk_to_zone(g.FOREST_BOSS)
	elif index == 1:
		hide()
		g.request_gate(g.zone.gates[0])
	elif g.map_index > g.FOREST_BOSS:
		hide()
		g.guide.follow(g, 0)
	elif g.director.passing:
		hide()
		g.walk_to_zone(g.onward_area())
	elif g.map_index == g.KAWASAKI:
		hide()
		g.approach(g.Npc.NITTA)
	elif g.map_index != 0:
		var nearest := g.nearest_target()
		if nearest >= 0: hud.request_walk(g.targets[nearest].position - Vector2(130, 0))
	else:
		hide()
		g.approach_npc(false)

func _go_to_zone(index: int) -> void:
	if regions.active and g.zone_locked(index):
		selected_stop = index
		refresh()
		return
	if index == g.map_index:
		open_map(false)
		return
	if g.dungeons.active:
		hud.shop.notify_player("Hãy rời phó bản trước khi chuyển khu.")
		open_map(false)
		return
	var story := g.progress.story
	if g.map_index == 0 and index == g.SHRINE:
		hide()
		if g.zone_locked(index) and g.progress.forest_complete: g.approach_npc(false)
		else: g.request_shrine()
		return
	if story.current.giver_area == 0 and index == story.current.area and story.step in [g.Story.Step.OFFER, g.Story.Step.REPORT]:
		hide()
		if g.map_index == 0: g.approach_npc(false)
		else: g.walk_to_zone(0)
		return
	if g.zone_locked(index):
		selected_stop = index
		refresh()
		return
	hide()
	g.walk_to_zone(index)

func magnify(change: float, anchor: Vector2) -> void:
	var previous := zoom
	zoom = clampf(zoom + change, 1, WORLD_MAX_ZOOM if world else 2.5)
	_set_pan(anchor - (anchor - pan) * zoom / previous)
	refresh()

func handle(e: InputEvent) -> bool:
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_M and not g.dialogue:
			if visible and world: hide()
			else: open_map(true)
			return true
		if visible and e.keycode==KEY_ESCAPE:
			hide()
			return true
	if not visible: return false
	if e is InputEventMouseMotion:
		var cursor: Vector2 = e.position / hud.scale - position
		if regions.active and regions.sliding:
			regions.slide(self, cursor.y)
			return true
		if pressed.is_finite():
			if cursor.distance_to(pressed) > 4: dragging = true
			if dragging:
				_set_pan(pan + e.relative / hud.scale)
				refresh()
		update_hover(cursor)
	elif e is InputEventMouseButton:
		var cursor: Vector2 = e.position / hud.scale - position
		if e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				_handle_press(cursor)
			elif regions.active and regions.sliding:
				regions.slide(self, cursor.y)
				regions.sliding = false
				return true
			elif pressed.is_finite():
				if not dragging and AREA.has_point(cursor): select_point(cursor - AREA.position)
				pressed = Vector2.INF
				dragging = false
		elif e.pressed and AREA.has_point(cursor) and not regions.overview:
			if e.button_index == MOUSE_BUTTON_WHEEL_UP: magnify(ZOOM_STEP, cursor - AREA.position)
			if e.button_index == MOUSE_BUTTON_WHEEL_DOWN: magnify(-ZOOM_STEP, cursor - AREA.position)
		if visible: update_hover(cursor)
	return true

func _handle_press(cursor: Vector2) -> void:
	if regions.active:
		if CAMPUS.has_point(cursor):
			regions.active = false
			selected_stop = -1
			hovered = -1
			reset_view(true)
			refresh()
		else:
			regions.press(self, cursor)
		return
	if cursor.distance_to(CLOSE) < 33:
		hide()
	elif world and RegionAtlas.TAB.has_point(cursor):
		regions.select(self, -1)
	elif world and EAST.has_point(cursor):
		regions.select(self, Zone.Region.KAWASAKI)
	elif world and (OVERVIEW.has_point(cursor) or CAMPUS.has_point(cursor)):
		reset_view(CAMPUS.has_point(cursor))
		refresh()
	elif world and selected_stop > 0 and CONTINUE_BUTTON.has_point(cursor):
		continue_route()
	elif AREA.has_point(cursor):
		pressed = cursor
		dragging = false
	elif Rect2(38, 594, 42, 40).has_point(cursor):
		magnify(-ZOOM_STEP, AREA.size / 2)
	elif Rect2(151, 594, 42, 40).has_point(cursor):
		magnify(ZOOM_STEP, AREA.size / 2)
	else:
		for i in TABS.size():
			if TABS[i].has_point(cursor):
				open_map(i == 1)
				return
		var index := _get_link_at(cursor)
		if index >= 0: go_to(index)

func _link_indices() -> Array[int]:
	if regions.active: return []
	if world: return world_areas
	if g.dungeons.active: return LOCAL_ACTIONS
	var forward := g.guide.covers(g) and g.zone.gates.size() > 1
	return FOREST_ACTIONS if g.map_index == g.FOREST or forward else LOCAL_ACTIONS

func _get_link_at(cursor: Vector2) -> int:
	for i in _link_indices():
		if link(i).has_point(cursor): return i
	return -1

func select_campus_point(place: Vector2, radius: float) -> bool:
	var id := g.npc_at(place, radius)
	if id >= 0:
		hide()
		g.approach(id)
	else:
		for exit in g.zone.gates:
			if g.dungeons.active: break
			if place.distance_to(exit.at) < radius:
				hide()
				g.request_gate(exit)
				return true
		return false
	return true

func landmark_rect(i: int) -> Rect2:
	var zone := g.zones[i]
	var size: Vector2 = zone.landmark_size * AREA.size * zoom
	return Rect2(pan + zone.landmark * AREA.size * zoom - size * 0.5, size)

func raised_rect(i: int) -> Rect2:
	var icon := landmark_rect(i)
	var t := smoothstep(0.0, 1.0, lift[i])
	var extra := icon.size * (0.06 * t)
	return Rect2(icon.position - Vector2(extra.x * 0.5, extra.y + 3.0 * t * zoom), icon.size + extra)

func caption_size() -> int:
	return CAPTION_LARGE if zoom >= 1.5 else CAPTION_SMALL

func caption_rect(i: int) -> Rect2:
	var icon := landmark_rect(i)
	var size := caption_size()
	var width := _caption_widths[size][i]
	return Rect2(roundf(icon.get_center().x - width * 0.5), roundf(icon.end.y) - 4, width, size + 10)

func on_landmark(i: int, rect: Rect2, point: Vector2) -> bool:
	if not rect.has_point(point): return false
	var mask := footprints[i]
	var pixel := (point - rect.position) / rect.size * Vector2(mask.get_size())
	return mask.get_bitv(Vector2i(pixel))

func zone_at(cursor: Vector2) -> int:
	if not AREA.has_point(cursor): return _get_link_at(cursor)
	var point := cursor - AREA.position
	if regions.active: return regions.area_at(self, point)
	for i in world_areas:
		# Keep the resting footprint active while the art moves away from the mouse.
		if caption_rect(i).has_point(point) or on_landmark(i, landmark_rect(i), point): return i
		if lift[i] > 0.0 and on_landmark(i, raised_rect(i), point): return i
	return -1

func select_point(p: Vector2) -> void:
	if regions.active:
		if regions.follow_exit(self, p): return
		var area := regions.area_at(self, p)
		if area >= 0: go_to(area)
		else:
			selected_stop = -1
			refresh()
		return
	if world:
		var stop := stop_at(p)
		if stop > 0:
			selected_stop = stop
			refresh()
			return
		var index := zone_at(p + AREA.position)
		if index >= 0:
			go_to(index)
		elif selected_stop > 0:
			selected_stop = -1
			refresh()
	else:
		var pixels_per_unit := AREA.size * zoom / g.map_size
		var place := (p - pan) / pixels_per_unit
		if select_campus_point(place, 100.0 * g.zone.growth / zoom): return
		# Nearby markers can share a click radius in dense groups.
		var closest := 25.0
		var goal := place
		for actor in g.targets:
			if actor.hp <= 0: continue
			var offset: Vector2 = (actor.position - place) * pixels_per_unit
			var distance := offset.length()
			if distance < closest:
				closest = distance
				goal = actor.position - Vector2(130, 0)
		hud.request_walk(goal)

func label(node: CanvasItem,s: String,p: Vector2,sz: int,c: Color,outline:=0) -> void:
	var start := p+Vector2(-300,sz*0.34)
	if outline: node.draw_string_outline(hud.font,start,s,HORIZONTAL_ALIGNMENT_CENTER,600,sz,outline,INK)
	node.draw_string(hud.font,start,s,HORIZONTAL_ALIGNMENT_CENTER,600,sz,c)

func panel(r: Rect2,c: Color,edge:=GOLD,radius:=7) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = c
	box.border_color = edge
	box.set_border_width_all(2)
	box.set_corner_radius_all(radius)
	draw_style_box(box,r)

const MARK_COLORS := [BLUE, GREEN, PAPER, Color("ff5549"), Color("ff40ae"), Color("ffa13b"), Color("ffd04f"),
	Color("ffe54a"), Color("47ecc1"), Color("ffaece"), Color("ac8aff")]
const MARK_NAMES := ["Bản thân", "NPC", "Cổng", "Nguyền hồn", "Boss", "Người rơm", "Tinh anh",
	"Dấu vết", "Lối thoát", "Nạn nhân", "Vật cản"]

func mark(node: CanvasItem,p: Vector2,kind: int,r: float) -> void:
	if kind==2:
		for i in 4: node.draw_circle(p,r*(1.2-i*0.24),[INK,GOLD,PAPER,Color("b37819")][i])
		return
	for i in 3:
		var x := Vector2(r*(1-i*0.16),0)
		var y := Vector2(0,x.x*1.42)
		node.draw_colored_polygon([p-y,p+x,p+y,p-x],[INK,Color.WHITE,MARK_COLORS[kind]][i])

func local_marks(node: CanvasItem,r: Rect2,mini: bool) -> void:
	var pixels_per_unit := r.size / g.map_size
	var inquiry := g.progress.s05
	if g.map_index == inquiry.mission.area and inquiry.step == inquiry.Step.INVESTIGATE:
		for i in Props.TITLES.size():
			if inquiry.has_clue(i): continue
			var at := r.position + inquiry.mission.clue_positions[i] * pixels_per_unit
			mark(node, at, 7, 6 if mini else 12)
			if not mini: label(node, Props.TITLES[i], at - Vector2(0, 43), 18, GOLD, 5)
	var way_out := Props.way_out(g)
	if way_out.is_finite():
		var stairs := r.position + way_out * pixels_per_unit
		mark(node, stairs, 8, 6 if mini else 12)
		if not mini: label(node, "Lối thoát", stairs + Vector2(0, 47), 18, GOLD, 5)
	var previous_label := Rect2()
	for id in g.npcs:
		var resident := g.npcs[id]
		var spot := r.position + resident.feet * pixels_per_unit
		mark(node, spot, 1, 6 if mini else 13)
		if mini: continue
		var size := hud.font.get_string_size(resident.title, HORIZONTAL_ALIGNMENT_LEFT, -1, 18) + Vector2(12, 6)
		var box := Rect2(spot - Vector2(0, 33) - size * 0.5, size)
		if box.intersects(previous_label): box.position.y -= size.y
		label(node, resident.title, box.get_center(), 18, Color.WHITE, 5)
		previous_label = box
	for exit in g.zone.gates:
		if g.dungeons.active: break
		var at := r.position + exit.at * pixels_per_unit
		mark(node, at, 2, 6 if mini else 13)
		if not mini:
			var caption := at + Vector2(0, 36 if exit.bottom_edge else -33)
			if g.map_index == inquiry.mission.area: caption.y = at.y + 61
			var text := zone_title(exit.destination)
			var limit := hud.font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x * 0.5 + 9
			caption.x = clampf(caption.x, r.position.x + limit, r.end.x - limit)
			label(node, text, caption, 18, Color.WHITE, 5)
	for actor in g.targets:
		if actor.hp <= 0: continue
		var at: Vector2 = r.position + actor.position * pixels_per_unit
		var kind := target_symbol(actor)
		if mini and kind == 3 and not actor.selected:
			node.draw_circle(at, 3.2, INK)
			node.draw_circle(at, 2.0, MARK_COLORS[kind])
			continue
		if actor.selected:
			node.draw_arc(at, 11 if mini else 22, 0, TAU, 32, INK, 4, true)
			node.draw_arc(at, 11 if mini else 22, 0, TAU, 32, GOLD, 2, true)
		var radius := 8 if actor.boss else (6 if kind == 6 else 4)
		mark(node, at, kind, radius if mini else radius * 2)
		if not mini and actor.boss: label(node,actor.boss_name,at-Vector2(0,33),18,Color.WHITE,5)
	var player := r.position + g.hero.position * pixels_per_unit
	if mini: node.draw_circle(player, 9, Color("13182dcc"))
	mark(node, player, 0, 6 if mini else 13)
	if not mini:
		label(node, g.player_name, player + Vector2(0,32), 18, Color.WHITE, 5)

func _is_focused(index: int) -> bool:
	return hovered == index or selected_stop == index

func draw_map() -> void:
	if regions.active:
		regions.paint(self)
		return
	var r := Rect2(pan, AREA.size * zoom)
	if not world:
		g.draw_ground(art, r)
		local_marks(art, r, false)
		return
	art.draw_texture_rect(WORLD, r, false)
	var camera := Transform2D(0, r.size / Trail.SIZE, 0, pan)
	for i in world_areas:
		if i > 0: trails[i].draw_trail(art, camera, _is_focused(i))
	for i in world_areas:
		draw_landmark(i)
	for i in world_areas:
		var rect := caption_rect(i)
		var is_focused := _is_focused(i)
		art.draw_texture_rect(PLATE_FOCUS if is_focused else PLATE, rect.grow(3), false)
		label(art, g.zones[i].title, rect.get_center() + Vector2.UP, caption_size(), Color("902b20") if is_focused else Color("1d1a1b"))
	for i in world_areas:
		if i > 0: draw_stop(i)
	if can_show_heading():
		art.draw_texture_rect(HEADING, HEADING_RECT, false)

func can_show_heading() -> bool:
	# Reserve room for the lift before hover so the heading stays stable.
	for i in world_areas:
		if HEADING_RECT.intersects(landmark_rect(i).grow(10 * zoom)): return false
		if HEADING_RECT.intersects(caption_rect(i)): return false
		if i > 0 and HEADING_RECT.grow(STOP_RADIUS).has_point(stop_center(i)): return false
	return true

func landmark_base(i: int) -> Vector2:
	var zone := g.zones[i]
	return (zone.landmark + Vector2(0, zone.landmark_size.y * 0.5)) * Trail.SIZE

func stop_center(i: int) -> Vector2:
	return pan + trails[i].get_stop_position() / Trail.SIZE * AREA.size * zoom

func stop_at(point: Vector2) -> int:
	for i in world_areas:
		if i > 0 and stop_center(i).distance_squared_to(point) <= STOP_RADIUS * STOP_RADIUS: return i
	return -1

func draw_stop(i: int) -> void:
	var center := stop_center(i)
	var is_active := _is_focused(i)
	var radius := clampf(zoom * 4.2, 6.5, 11.0)
	if is_active:
		radius += 1
		art.draw_circle(center, radius + 2, PAPER, true, -1, true)
	art.draw_circle(center + Vector2.DOWN, radius + 1, Color("10243759"), true, -1, true)
	art.draw_circle(center, radius, Color("171c29"), true, -1, true)
	art.draw_circle(center, radius * 0.86, Color("ffd076") if is_active else Color("ffe1a2"), true, -1, true)
	art.draw_circle(center, radius * 0.66, Color("a2331f") if is_active else Color("64402b"), true, -1, true)
	var x := Vector2.RIGHT * radius * 0.34
	var y := Vector2.DOWN * radius * 0.44
	art.draw_colored_polygon([center-y, center+x, center+y, center-x], PAPER)

func route_requirement(i: int) -> String:
	if not g.zone_locked(i): return ""
	if i > g.FOREST_BOSS:
		var place := g.zones[i]
		var story := g.progress.story
		if not place.opens_after.is_empty(): return "Hoàn thành " + place.opens_after.to_upper()
		if place.opens_with == "s05" and place.encounter: return "Tìm đủ hai dấu vết ở rạp phim"
		var chapter := story.index_of(place.opens_with)
		if chapter >= 0:
			var mission := story.chapters[chapter]
			return "Cấp %d   ·   Nhận %s tại %s" % [mission.min_level, mission.id.to_upper(), g.zones[mission.giver_area].title]
		return "Tiếp tục nhiệm vụ chính"
	if i == g.KAWASAKI: return "Nhận thưởng S04 từ Gojo"
	if i == g.DETENTION_WING: return "Nhận thưởng Eishu từ Gojo"
	if i == g.SHRINE:
		return "Gặp Gojo nhận nhiệm vụ" if g.progress.forest_complete else "Hoàn thành Rừng trúc"
	if i == g.progress.story.current.area:
		if g.progress.story.step == g.Story.Step.REPORT: return "Gặp Gojo nhận thưởng"
		return "Gặp Gojo nhận nhiệm vụ"
	return "Hoàn thành Eishu" if i == g.Story.JOGO else "Hoàn thành Roppongi"

func continue_route() -> void:
	if selected_stop < 0: return
	var target := g.zone.destination if selected_stop == g.map_index else selected_stop
	if not g.zone_locked(target): go_to(target)

func draw_route_choice() -> void:
	var i := selected_stop if selected_stop > 0 else hovered_stop
	if i < 0:
		label(self, "Cấp vùng chỉ để gợi ý  •  Bấm để đi bộ  •  Cuộn để thu phóng  •  M / Esc đóng", Vector2(655, 612), 17, INK)
		return
	var target := g.zone.destination if i == g.map_index else i
	var caption: String = g.zones[i].stop_name + "   →   " + g.zones[target].title
	var action := "Đi tiếp"
	var requirement := route_requirement(target)
	if not requirement.is_empty():
		action = "Chưa mở"
		caption += "   ·   " + requirement
	elif target == g.progress.story.current.area and g.progress.story.step == g.Story.Step.REPORT:
		action = "Trả nhiệm vụ"
	label(self, caption, Vector2(575, 612), 17, INK)
	if selected_stop < 0: return
	panel(CONTINUE_BUTTON, Color("554959") if not requirement.is_empty() else WINE, GOLD, 9)
	label(self, action, CONTINUE_BUTTON.get_center(), 18, PAPER)

func draw_landmark(i: int) -> void:
	var icon := landmark_rect(i)
	var t := smoothstep(0.0, 1.0, lift[i])
	var foot := icon.get_center() + Vector2(0, icon.size.y * 0.416)
	art.draw_set_transform(foot, 0, Vector2(1, 0.14))
	for layer in 3:
		var radius := icon.size.x * (0.51 - 0.07 * layer - 0.04 * t)
		art.draw_circle(Vector2.ZERO, radius, Color(0.055, 0.11, 0.15, 0.11 + t * 0.04))
	art.draw_set_transform(Vector2.ZERO)
	var tint := Color.WHITE.lerp(Color(1.12, 1.08, 1.06), t)
	art.draw_texture_rect(g.zones[i].landmark_art, raised_rect(i), false, tint)

func draw_destination(node: CanvasItem, rect: Rect2, i: int) -> void:
	var shared := not regions.active and g.map_index == g.FOREST_BOSS
	var here := i == (g.zone.destination if shared else g.map_index)
	var locked := not here and g.zone_locked(i)
	var is_focused := _is_focused(i)
	var center := rect.get_center()
	var color := PAPER if here else Color("fffbeb")
	var box := StyleBoxFlat.new()
	box.bg_color = WINE if here else Color("202535f5")
	if locked:
		box.bg_color = Color("323444ed")
		color = Color("d6dce6")
	box.border_color = GOLD if selected_stop == i else (PAPER if is_focused else (GOLD if here else Color("101928cf")))
	box.set_border_width_all(2 if here or is_focused else 1)
	box.set_corner_radius_all(6)
	box.shadow_color = Color("10152663")
	box.shadow_offset = Vector2(0, 2)
	box.shadow_size = 2
	node.draw_style_box(box, rect)
	var icon := Vector2(rect.position.x + 16, roundf(center.y))
	if locked:
		node.draw_arc(icon + Vector2.UP * 2, 4, PI, TAU, 12, color, 2, true)
		node.draw_rect(Rect2(icon - Vector2(6, 2), Vector2(12, 9)), color)
		node.draw_rect(Rect2(icon + Vector2(-1, 1), Vector2(2, 4)), box.bg_color)
	elif here:
		node.draw_colored_polygon([icon + Vector2(-6,-7), icon + Vector2(7,0), icon + Vector2(-6,7)], GOLD)
	if here or locked: center.x += 9
	var title := g.zones[i].title
	if i == g.DETENTION_WING and not regions.active: title += "  ·  15–30"
	var pixels := 17
	while pixels > 11 and hud.font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels).x > rect.size.x - 36:
		pixels -= 1
	label(node, title, center, pixels, color)

func zone_title(i: int) -> String:
	if g.zone_locked(i): return g.zones[i].title + " · Khóa"
	return g.zones[i].title

func draw_view_button(rect: Rect2, title: String, selected: bool, accent: Color) -> void:
	panel(rect, accent if selected else PAPER, INK, 10)
	label(self, title, rect.get_center(), 17, PAPER if selected else INK)

func _draw() -> void:
	draw_rect(Rect2(-position,hud.size_ui()),Color("100914ad"))
	if regions.active:
		regions.draw_panel(self)
		return
	panel(Rect2(-5,5,1204,648),INK,INK,22)
	panel(Rect2(0,9,1194,634),Color("bd854c"),GOLD,19)
	panel(Rect2(11,21,1172,611),Color("edcb91"),INK,15)
	panel(Rect2(-8,2,1210,54),Color("251b26"),GOLD,22)
	draw_line(Vector2(40,31),Vector2(1150,31),GOLD,2)
	for x in [65,400,795,1100]:
		for i in 4:
			var v := Vector2.from_angle(i*PI/2+PI/4)*7
			draw_circle(Vector2(x,31)+v,5,GOLD)
			draw_circle(Vector2(x,31)+v,3,WINE)
		draw_circle(Vector2(x,31),4,PAPER)
	panel(Rect2(445,-5,304,71),WINE,GOLD,22)
	label(self,"BẢN ĐỒ",Vector2(597,31),28,PAPER)
	draw_circle(CLOSE,24,WINE)
	for side in [-1,1]:
		var d := Vector2(12,side*12)
		draw_line(CLOSE-d,CLOSE+d,PAPER,5,true)
	panel(Rect2(32,73,340,40),WINE,GOLD,18)
	var heading := "Bản đồ thế giới" if world else g.zone.title
	if not world and not g.zone.is_side_area and not g.dungeons.active: heading += "   •   Khu %d" % (g.map_index + 1)
	label(self, heading, Vector2(202, 93), 20, PAPER)
	if world:
		draw_view_button(OVERVIEW, "Toàn cảnh", zoom == 1, INK)
		draw_view_button(CAMPUS, Zone.REGION_TITLES[Zone.Region.TOKYO], zoom == CAMPUS_ZOOM, WINE)
		draw_view_button(EAST, Zone.REGION_TITLES[Zone.Region.KAWASAKI], false, REGION_COLORS[Zone.Region.KAWASAKI])
		draw_view_button(RegionAtlas.TAB, "Bảy vùng", false, WINE)
		label(self, g.zone.title, Vector2(1053, 93), 16, INK)
	else:
		label(self, "Nhấn vào sân để di chuyển", Vector2(750, 93), 17, INK)
	panel(AREA.grow(4),INK,GOLD)
	panel(Rect2(949,251,207,333),PAPER,INK)
	var actor := g.npcs[g.Npc.TEACHER].title if g.map_index == 0 else "quái gần nhất"
	if g.map_index == g.FOREST_BOSS: actor = g.forest_boss_name()
	if g.map_index == g.KAWASAKI: actor = g.npcs[g.Npc.NITTA].title
	if g.director.passing: actor = g.zones[g.onward_area()].title
	if world:
		for region in REGION_COLORS.size(): draw_region(region)
	else:
		label(self, "KÝ HIỆU", Vector2(1053,278),17,WINE)
		draw_line(Vector2(969,299),Vector2(1136,299),GOLD,2)
		for i in _symbols.size():
			var y := 316 + i * 25
			var kind := _symbols[i]
			var title: String = "Dịch vụ" if kind == 1 and g.zone.is_haven else MARK_NAMES[kind]
			mark(self, Vector2(978, y), kind, 8)
			label(self, title, Vector2(1065, y), 17, INK)
	for i in 2:
		var active := i==int(world)
		panel(TABS[i],WINE if active else Color("fae3b5"),INK,12)
		label(self,["Khu hiện tại","Thế giới"][i],TABS[i].get_center(),20,PAPER if active else INK)
	for i in _link_indices():
		if world:
			draw_destination(self, link(i).grow(-4), i)
		else:
			panel(link(i).grow(-4), WINE if i == 2 else INK, GOLD, 10)
			var action := ("Đến " if g.director.passing else "Tìm ") + actor
			if i == 1: action = "Cổng " + g.zones[g.zone.destination].title
			if i == 2:
				var next := g.FOREST_BOSS if g.map_index == g.FOREST else g.zone.gates[1].destination
				action = "Tới " + g.zones[next].title
			if i == 0 and g.map_index > g.FOREST_BOSS: action = "Theo nhiệm vụ"
			if g.dungeons.active: action = "Theo mục tiêu" if i == 0 else "Rời phó bản"
			var size := 17
			while size > 12 and hud.font.get_string_size(action, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > link(i).size.x - 18:
				size -= 1
			label(self, action, link(i).get_center(), size, PAPER)
	for i in 2:
		var center := Vector2(59+i*113,612)
		draw_circle(center,17,INK)
		label(self,["−","+"][i],center,21,PAPER)
	label(self,"%d%%" % roundi(zoom * (40 if world else 100)),Vector2(115,612),17,INK)
	if world:
		draw_route_choice()
	else:
		label(self,"Cuộn để thu phóng   •   Kéo để xem   •   M mở thế giới   •   Esc đóng",Vector2(605,612),17,INK)
