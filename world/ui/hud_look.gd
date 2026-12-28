extends RefCounted
# Shapes shared by the in-game HUD: cream rims, dark discs and slanted bars.
# Everything here is drawn, not painted, so the edges stay sharp at any window size.

const GLYPHS := preload("res://world/ui/art/glyphs.svg")
const GLOW := preload("res://world/ui/art/glow.tres")
enum Glyph { SKILLS, SHOP, BAG, CHARACTER, ENHANCE, GAMEPLAY, SETTINGS, FIST, CYCLE, PIN, ACTIVITIES, HANDBOOK }
const INK := Color("2b1510")
const DISC := Color("1c0d0a")
const LIGHT := Color("fff0c6")
const CREAM := Color("f0cf8f")
const TAN := Color("b27a42")
const AMBER := Color("ffb52e")
const HP := [Color("ff8a3c"), Color("e8400f")]
const CE := [Color("49b4ff"), Color("1269d6")]
const GREEN := [Color("b4ec4f"), Color("55ad1f")]
const BOSS := [Color("ff5d6c"), Color("b80f2c")]

static func glyph(layer: CanvasItem, id: Glyph, center: Vector2, side: float, tint := Color.WHITE) -> void:
	var cell := GLYPHS.get_height()
	layer.draw_texture_rect_region(GLYPHS, Rect2(center - Vector2.ONE * side * 0.5, Vector2.ONE * side), Rect2(cell * id, 0, cell, cell), tint)

static func ring(layer: CanvasItem, at: Vector2, radius: float, fill := DISC) -> void:
	layer.draw_circle(at, radius + 2, INK, true, -1, true)
	layer.draw_circle(at, radius, TAN, true, -1, true)
	layer.draw_circle(at - Vector2(0, 0.8), radius - 0.8, CREAM, true, -1, true)
	layer.draw_circle(at, radius - 3.5, INK, true, -1, true)
	layer.draw_circle(at, radius - 4.5, fill, true, -1, true)
	layer.draw_arc(at, radius - 1.6, PI * 1.08, PI * 1.92, 32, LIGHT, 1.6, true)

static func disc(layer: CanvasItem, at: Vector2, radius: float, hover := false) -> void:
	ring(layer, at, radius, Color("4a2415") if hover else DISC)

# The small key name on the rim of a round button. Long names have no room for a badge.
static func key(hud: CampusHUD, layer: CanvasItem, at: Vector2, label: String) -> void:
	if label.length() > 1:
		hud.text(label, at + Vector2(0, 6), 16, Color.WHITE, 5, layer)
		return
	layer.draw_circle(at, 11.5, INK, true, -1, true)
	layer.draw_circle(at, 10.5, CREAM, true, -1, true)
	layer.draw_circle(at, 8.8, DISC, true, -1, true)
	hud.text(label, at + Vector2(0, 5.5), 15, Color.WHITE, 0, layer)

static func coin(hud: CampusHUD, layer: CanvasItem, at: Vector2, radius: float, label: String) -> void:
	layer.draw_circle(at, radius + 2, INK, true, -1, true)
	layer.draw_circle(at, radius, CREAM, true, -1, true)
	layer.draw_circle(at, radius - 2.5, Color("d2690c"), true, -1, true)
	layer.draw_circle(at - Vector2(0, 1.5), radius - 4.0, Color("f9a11f"), true, -1, true)
	hud.text(label, at + Vector2(0, radius * 0.36), roundi(radius * (1.0 if label.length() < 3 else 0.8)), Color.WHITE, 5, layer)

# A box whose right side leans outwards at the bottom.
static func slant(box: Rect2, lean: float) -> PackedVector2Array:
	return PackedVector2Array([box.position, Vector2(maxf(box.position.x, box.end.x - lean), box.position.y), box.end, Vector2(box.position.x, box.end.y)])

static func _shape(layer: CanvasItem, points: PackedVector2Array, top: Color, bottom: Color) -> void:
	layer.draw_polygon(points, PackedColorArray([top, top, bottom, bottom]))

static func outline(layer: CanvasItem, points: PackedVector2Array, color: Color, width: float) -> void:
	var loop := points.duplicate()
	loop.append(points[0])
	loop.append(points[1])
	layer.draw_polyline(loop, color, width, true)

static func bar(layer: CanvasItem, box: Rect2, ratio: float, colors: Array, lean := 13.0) -> void:
	var shape := slant(box, lean)
	_shape(layer, shape, Color("1a0f12"), Color("3a2622"))
	var width := box.size.x * clampf(ratio, 0.0, 1.0)
	if width > 1.0:
		var fill := slant(Rect2(box.position, Vector2(width, box.size.y)), lean)
		_shape(layer, fill, colors[0], colors[1])
		var shine := slant(Rect2(box.position + Vector2(0, 2.5), Vector2(maxf(1.0, width - lean * 0.8), box.size.y * 0.24)), lean * 0.24)
		_shape(layer, shine, Color(1, 1, 1, 0.42), Color(1, 1, 1, 0.16))
	outline(layer, shape, INK, 5.0)
	outline(layer, shape, CREAM, 2.0)

# A translucent strip that fades out at the chosen ends.
static func strip(layer: CanvasItem, box: Rect2, color: Color, fade_left: float, fade_right: float, line := Color.TRANSPARENT) -> void:
	var clear := Color(color, 0.0)
	var stops := [box.position.x, box.position.x + fade_left, box.end.x - fade_right, box.end.x]
	for i in 3:
		var a: float = stops[i]
		var b: float = stops[i + 1]
		if b - a < 0.5: continue
		var from := clear if i == 0 else color
		var to := clear if i == 2 else color
		layer.draw_polygon(PackedVector2Array([Vector2(a, box.position.y), Vector2(b, box.position.y), Vector2(b, box.end.y), Vector2(a, box.end.y)]), PackedColorArray([from, to, to, from]))
		if line.a == 0.0: continue
		var ends := PackedColorArray([Color(line, 0.0 if i == 0 else line.a), Color(line, 0.0 if i == 2 else line.a)])
		for y in [box.position.y, box.end.y]:
			layer.draw_polyline_colors(PackedVector2Array([Vector2(a, y), Vector2(b, y)]), ends, 2.0, true)

# Cream button with dark lettering.
static func tab(layer: CanvasItem, box: Rect2, hover := false) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("ffe9b8") if hover else Color("f1d49b")
	style.border_color = INK
	style.set_border_width_all(2)
	style.set_corner_radius_all(5)
	layer.draw_style_box(style, box)
	var sheen := StyleBoxFlat.new()
	sheen.bg_color = Color("fff3d2b0")
	sheen.set_corner_radius_all(3)
	layer.draw_style_box(sheen, Rect2(box.position + Vector2(3, 3), Vector2(box.size.x - 6, box.size.y * 0.38)))

static func chevron(layer: CanvasItem, at: Vector2, side: float, left: bool, hover := false, tint := Color.WHITE) -> void:
	var way := -1.0 if left else 1.0
	for pass_index in 2:
		for i in 2:
			var tip := at + Vector2(way * (side * 0.12 + side * 0.34 * i), 0)
			var arm := Vector2(-way * side * 0.30, side * 0.42)
			var line := PackedVector2Array([tip + Vector2(arm.x, -arm.y), tip, tip + arm])
			if pass_index == 0: layer.draw_polyline(line, INK * tint, side * 0.34, true)
			else: layer.draw_polyline(line, (LIGHT if hover else [AMBER, Color("ffd66b")][i]) * tint, side * 0.18, true)

static func arrow(layer: CanvasItem, at: Vector2, side: float, up: bool, color := INK) -> void:
	var rise := -side * 0.25 if up else side * 0.25
	layer.draw_polyline(PackedVector2Array([at + Vector2(-side * 0.5, -rise), at + Vector2(0, rise), at + Vector2(side * 0.5, -rise)]), color, side * 0.28, true)

static func shaded(layer: CanvasItem, points: PackedVector2Array, top: Color, bottom: Color) -> void:
	var low := points[0].y
	var high := points[0].y
	for point in points:
		low = minf(low, point.y)
		high = maxf(high, point.y)
	var colors := PackedColorArray()
	for point in points: colors.append(top.lerp(bottom, (point.y - low) / maxf(1.0, high - low)))
	layer.draw_polygon(points, colors)

static func corners(box: Rect2) -> PackedVector2Array:
	return PackedVector2Array([box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)])

static func chamfer(box: Rect2, cut: float) -> PackedVector2Array:
	var a := box.position
	var b := box.end
	return PackedVector2Array([Vector2(a.x + cut, a.y), Vector2(b.x - cut, a.y), Vector2(b.x, a.y + cut), Vector2(b.x, b.y - cut),
		Vector2(b.x - cut, b.y), Vector2(a.x + cut, b.y), Vector2(a.x, b.y - cut), Vector2(a.x, a.y + cut)])

# Frame of every full window: dark body, cream top edge, slanted title plate and an orange cross.
static func window(hud: CampusHUD, box: Rect2, title: String, close: Vector2) -> void:
	hud.draw_rect(Rect2(Vector2.ZERO, hud.size_ui()), Color("0a0604b4"))
	hud.draw_rect(box.grow(4), INK)
	shaded(hud, corners(box), Color("1b0f0afa"), Color("4a2d12fa"))
	var lines := PackedVector2Array()
	for y in range(int(box.position.y) + 48, int(box.end.y), 5):
		lines.append(Vector2(box.position.x, y))
		lines.append(Vector2(box.end.x, y))
	hud.draw_multiline(lines, Color("00000024"), 1.5)
	var head := Rect2(box.position, Vector2(box.size.x, 44))
	shaded(hud, corners(head), Color("5b4129"), Color("2b1a10"))
	hud.draw_line(Vector2(head.position.x, head.end.y), head.end, TAN, 2)
	hud.draw_rect(box, TAN, false, 2)
	var top := Rect2(box.position - Vector2(3, 5), Vector2(box.size.x + 6, 6))
	hud.draw_rect(top.grow(1.5), INK)
	hud.draw_rect(top, CREAM)
	hud.draw_rect(Rect2(top.position, Vector2(top.size.x, 2)), LIGHT)
	var width: float = hud.font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 27).x + 92
	var at := box.position + Vector2(-9, -10)
	var plate := PackedVector2Array([at, at + Vector2(width + 40, 0), at + Vector2(width, 56), at + Vector2(0, 56)])
	outline(hud, plate, INK, 6)
	shaded(hud, plate, Color("fff0c4"), Color("dca650"))
	hud.draw_line(plate[1], plate[2], Color("a8742f"), 3, true)
	hud.draw_line(plate[1] + Vector2(-9, 3), plate[2] + Vector2(-9, -3), LIGHT, 2, true)
	hud.text(title, at + Vector2(width * 0.5 + 4, 38), 27, Color.WHITE, 8)
	cross(hud, close, close.distance_to(hud.get_local_mouse_position()) < 24)

static func cross(layer: CanvasItem, at: Vector2, hover := false) -> void:
	for pass_index in 3:
		var arm: float = [15.0, 13.0, 11.0][pass_index]
		for side in [-1.0, 1.0]:
			var tip := Vector2(arm, arm * side)
			layer.draw_line(at - tip, at + tip, [INK, LIGHT, Color("ffb13a") if hover else Color("f28a1c")][pass_index], [15.0, 11.0, 6.5][pass_index], true)

# Filled box with cut corners. Buttons, cards and item slots only differ in colors.
static func plate(layer: CanvasItem, box: Rect2, cut: float, top: Color, bottom: Color, edge: Color, width := 2.0) -> void:
	var shape := chamfer(box, cut)
	outline(layer, shape, INK, width + 3)
	shaded(layer, shape, top, bottom)
	outline(layer, shape, edge, width)

static func button(hud: CampusHUD, box: Rect2, caption: String, primary: bool, available: bool) -> void:
	var hover := available and box.has_point(hud.get_local_mouse_position())
	var room := box.size.x - 14
	var size := 19
	while size > 12 and hud.font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > room: size -= 1
	var at := box.get_center() + Vector2(0, size * 0.35)
	if not available:
		plate(hud, box, 7, Color("4b3d34"), Color("2f2620"), Color("7d6654"))
		hud.text(caption, at, size, Color("c3b0a0"), 4)
	elif primary:
		plate(hud, box, 7, Color("ffe890") if hover else Color("ffd868"), Color("f3a52c") if hover else Color("e2901a"), LIGHT)
		hud.text(caption, at, size, INK, 0)
	else:
		plate(hud, box, 7, Color("85552b") if hover else Color("65401f"), Color("4d2d14") if hover else Color("351d0e"), Color("e2ab52"))
		hud.text(caption, at, size, LIGHT, 5)

# One entry of a strip of filters.
static func filter(hud: CampusHUD, box: Rect2, caption: String, active: bool) -> void:
	var hover := box.has_point(hud.get_local_mouse_position())
	shaded(hud, corners(box), Color("4a2a10") if active else Color("120a06e6"), Color("d38a20") if active else (Color("3a2413e6") if hover else Color("1d110ae6")))
	hud.draw_line(Vector2(box.position.x, box.end.y), box.end, AMBER if active else Color("6b4a2a"), 3 if active else 2)
	hud.text(caption, box.get_center() + Vector2(0, 7), 20, Color.WHITE if active else Color("e8d3b0"), 6)

# Tab on the right side of a window.
static func side(hud: CampusHUD, box: Rect2, caption: String, active: bool) -> void:
	var shape := PackedVector2Array([box.position, Vector2(box.end.x, box.position.y), Vector2(box.end.x - 18, box.end.y), Vector2(box.position.x, box.end.y)])
	var hover := box.has_point(hud.get_local_mouse_position())
	outline(hud, shape, INK, 6)
	if active: shaded(hud, shape, Color("ffb648"), Color("d9691a"))
	else: shaded(hud, shape, Color("5a3a20") if hover else Color("3a2416"), Color("1f120b"))
	hud.draw_line(shape[1], shape[2], LIGHT if active else AMBER, 3.5, true)
	hud.draw_line(shape[0], shape[1], LIGHT if active else TAN, 2, true)
	hud.text(caption, box.get_center() + Vector2(-8, 7), 20, Color.WHITE, 6)

static func panel(layer: CanvasItem, box: Rect2, edge := TAN) -> void:
	layer.draw_rect(box.grow(1.5), INK)
	shaded(layer, corners(box), Color("190e09f2"), Color("38220ff2"))
	layer.draw_rect(box, edge, false, 1.5)

static func card(layer: CanvasItem, box: Rect2, chosen := false) -> void:
	plate(layer, box, 6, Color("6e431a") if chosen else Color("2a190f"), Color("3b210e") if chosen else Color("42290f"), AMBER if chosen else TAN, 2.5 if chosen else 1.5)

# Square for one item. Its rarity colors the rim and the glow at the bottom.
static func slot(layer: CanvasItem, box: Rect2, tint := TAN, filled := false) -> void:
	plate(layer, box, 5, Color("1c110c"), Color("1c110c").lerp(tint, 0.55 if filled else 0.16), tint if filled else Color("a5702f"), 2.5 if filled else 2.0)

static func lock(layer: CanvasItem, at: Vector2, side: float) -> void:
	for pass_index in 2:
		var color := [INK, Color("ffd66b")][pass_index] as Color
		var grow := side * 0.09 * (1 - pass_index)
		layer.draw_arc(at - Vector2(0, side * 0.10), side * 0.22, PI, TAU, 16, color, side * 0.11 + grow * 2, true)
		layer.draw_rect(Rect2(at + Vector2(-side * 0.34, -side * 0.10), Vector2(side * 0.68, side * 0.50)).grow(grow), color)
	layer.draw_circle(at + Vector2(0, side * 0.13), side * 0.08, INK, true, -1, true)

static func check(layer: CanvasItem, at: Vector2, side: float) -> void:
	var line := PackedVector2Array([at + Vector2(-side * 0.42, 0), at + Vector2(-side * 0.1, side * 0.32), at + Vector2(side * 0.45, -side * 0.36)])
	layer.draw_polyline(line, INK, side * 0.46, true)
	layer.draw_polyline(line, Color("7dff6a"), side * 0.24, true)

static func arrow_right(layer: CanvasItem, at: Vector2, side: float) -> void:
	layer.draw_colored_polygon(PackedVector2Array([at + Vector2(-side * 0.5, -side * 0.55), at + Vector2(side * 0.55, 0), at + Vector2(-side * 0.5, side * 0.55)]), AMBER)

# Red mark on a button that has something new.
static func dot(layer: CanvasItem, at: Vector2) -> void:
	layer.draw_circle(at, 7, INK, true, -1, true)
	layer.draw_circle(at, 5.5, LIGHT, true, -1, true)
	layer.draw_circle(at, 4.5, Color("f0341c"), true, -1, true)

# Light on the ground under the character. The bright line marks the edge of the floor.
static func stage(layer: CanvasItem, box: Rect2) -> void:
	layer.draw_texture_rect(GLOW, box, false, Color("ffa42e"))
	layer.draw_texture_rect(GLOW, Rect2(box.position.x, box.position.y + box.size.y * 0.3, box.size.x, 4), false, LIGHT)
