extends RefCounted

const Domain := preload("res://characters/enemies/story/boss_domain.gd")
const ROOTS := preload("res://characters/enemies/skins/roots.tres")
const INK := Color("290818")
const RED := Color("ed3753")
const EDGE := Color("ff776b")
const WHITE := Color("fff2df")
const LINES := [Vector2(-0.58, -0.44), Vector2(-0.64, 0.06), Vector2(-0.60, 0.60),
	Vector2(0.73, -0.32), Vector2(0.77, 0.38)]
const PALETTES := {
	&"todo": [Color("31200e"), Color("ffb65a"), Color("fff0a9")],
	&"toji": [Color("131d29"), Color("87b9ce"), Color("eaf9ef")],
	&"hanami": [Color("252716"), Color("b2c471"), Color("eed798")],
	&"mahito": [Color("291834"), Color("ce8de2"), Color("e6d7ff")],
}
const DOMAIN_TITLES := {
	&"sukuna": "Phục Ma Ngự Trù Tử",
	&"todo": "Nhịp Đổi Chỗ",
	&"toji": "Thế Trận Chú Cụ",
	&"hanami": "Rừng Rễ Trói",
	&"mahito": "Tự Bế Viên Đốn Khỏa",
}
const HAND_OUTLINE: Array[Vector2] = [Vector2(-0.95, 0.28), Vector2(-0.86, 0.02), Vector2(-0.50, -0.23),
	Vector2(-0.26, -0.48), Vector2(-0.08, -0.43), Vector2(-0.26, -0.20), Vector2(0.09, -0.22),
	Vector2(0.54, -0.34), Vector2(0.66, -0.26), Vector2(0.30, -0.10), Vector2(0.80, -0.09),
	Vector2(0.88, 0.02), Vector2(0.35, 0.10), Vector2(0.72, 0.18), Vector2(0.66, 0.27),
	Vector2(0.26, 0.25), Vector2(0.50, 0.39), Vector2(0.32, 0.43), Vector2(-0.07, 0.31), Vector2(-0.50, 0.38)]

static func skill(layer: Node2D, opponent: StringName, center: Vector2, projection: Vector2,
		radius: float, side: float, phase: float) -> void:
	if opponent == &"sukuna":
		sukuna_cut(layer, center, projection, radius, side, phase)
		return
	var palette: Array = PALETTES[opponent]
	layer.draw_set_transform(center, 0.0, projection)
	if phase < 1.0:
		_warning(layer, radius, phase, 1.0, palette[0], palette[1], palette[2])
		_tell(layer, opponent, radius, side, phase, palette[1])
	else:
		var age := phase - 1.0
		var fade := 1.0 - smoothstep(0.14, 0.96, age)
		layer.draw_circle(Vector2.ZERO, radius, Color(palette[0], fade * 0.48), true, -1.0, true)
		_burst(layer, opponent, radius, side, age, fade, palette)
		if opponent == &"hanami": _root_sprites(layer, center, radius, age, fade)
	layer.draw_set_transform(Vector2.ZERO)

static func domain(layer: Node2D, opponent: StringName, center: Vector2, projection: Vector2,
		side: float, effect: Domain) -> void:
	if opponent == &"sukuna":
		sukuna_domain(layer, center, projection, effect.radius, effect.phase, effect.phase_progress, effect.pulse_age)
		return
	var palette: Array = PALETTES[opponent]
	var radius := effect.radius
	var progress := effect.phase_progress
	var opacity := 1.0 - progress if effect.phase == Domain.Phase.RECOVERY else 1.0
	layer.draw_set_transform(center, 0.0, projection)
	_warning(layer, radius, progress if effect.phase == Domain.Phase.WINDUP else 1.0,
		opacity, palette[0], palette[1], palette[2])
	_tell(layer, opponent, radius * 0.95, side, progress, Color(palette[1], opacity))
	if effect.phase == Domain.Phase.ACTIVE and effect.pulse_age < 0.49:
		var age := effect.pulse_age / 0.49
		var fade := 1.0 - smoothstep(0.14, 1.0, age)
		_burst(layer, opponent, radius, side, age, fade, palette)
		if opponent == &"hanami": _root_sprites(layer, center, radius, age, fade)
	layer.draw_set_transform(Vector2.ZERO)

static func _tell(layer: Node2D, opponent: StringName, radius: float, side: float, phase: float, accent: Color) -> void:
	var color := Color(accent, accent.a * (0.46 + phase * 0.38))
	match opponent:
		&"todo":
			for i in 2:
				var at := Vector2((i * 2 - 1) * radius * 0.48, 0)
				layer.draw_arc(at, radius * (0.24 + phase * 0.06), 0.0, TAU, 32, color, 3.0, true)
		&"toji":
			for i in 2:
				var angle := -0.62 + i * 1.24
				var swath := Vector2.from_angle(angle) * Vector2(side, 1.0) * radius * 0.89
				layer.draw_dashed_line(-swath, swath, color, 2.5, 14.0)
		&"hanami":
			for i in 5:
				var direction := Vector2.from_angle(i * TAU / 5.0 + 0.3)
				_vine(layer, direction, radius * (0.37 + phase * 0.48), color, 3.0)
		&"mahito":
			for i in 3:
				var toward := Vector2.from_angle(i * TAU / 3.0 + 0.27)
				var at := toward * radius * 0.76
				var span := toward.orthogonal() * radius * (0.22 + phase * 0.09)
				layer.draw_dashed_line(at - span, at + span, color, 3.0, 10.0)

static func _burst(layer: Node2D, opponent: StringName, radius: float, side: float, age: float, fade: float, palette: Array) -> void:
	match opponent:
		&"todo":
			var reach := radius * lerpf(0.20, 0.99, smoothstep(0.0, 0.55, age + 0.18))
			for i in 2:
				var s := float(i * 2 - 1)
				layer.draw_arc(Vector2.ZERO, reach * (1.0 - i * 0.22), -1.08 + s * PI / 2.0,
					1.08 + s * PI / 2.0, 32, Color(palette[1], fade), 8.0 - i * 3.0, true)
			for i in 9:
				var axis := Vector2.from_angle(i * TAU / 9.0 + 0.12) * Vector2(side, 1.0)
				var tip := axis * reach * (0.87 - float(i % 3) * 0.16)
				var base := tip * 0.53
				var half := axis.orthogonal() * (5.0 + 6.0 * fade)
				layer.draw_colored_polygon(PackedVector2Array([base - half, tip, base + half]), Color(palette[2], fade))
		&"toji":
			for i in 2:
				var axis := Vector2.from_angle(-0.64 + i * 0.9) * Vector2(side, 1.0) * radius * (0.93 - i * 0.18)
				var travel := smoothstep(0.0, 0.28, age + 0.11 - i * 0.06)
				_ribbon(layer, -axis, axis, travel, 1.36 - i * 0.80, 15.0 - i * 5.0,
					fade * (1.0 - i * 0.30), palette[0], palette[1], palette[2])
		&"hanami":
			var growth := smoothstep(0.0, 0.48, age + 0.16)
			for i in 7:
				var direction := Vector2.from_angle(i * TAU / 7.0 + 0.12)
				var step := radius * (0.38 + 0.51 * growth)
				_vine(layer, direction, step, Color(palette[0], fade), 16.0)
				_vine(layer, direction, step, Color(palette[1], fade), 5.0)
		&"mahito":
			var reach := radius * lerpf(0.59, 0.26, smoothstep(0.0, 0.57, age + 0.13))
			for i in 5:
				var aim := Vector2.from_angle(i * TAU / 5.0 + 0.27)
				_hand_shadow(layer, aim * reach, aim.angle(), radius * 0.41, fade, palette)

static func _vine(layer: Node2D, direction: Vector2, length: float, color: Color, width: float) -> void:
	var points := PackedVector2Array()
	for i in 9:
		var t := float(i) / 8.0
		points.append((direction * t + direction.orthogonal() * sin(t * TAU) * 0.12) * length)
	layer.draw_polyline(points, color, width, true)

static func _root_sprites(layer: Node2D, center: Vector2, radius: float, age: float, fade: float) -> void:
	layer.draw_set_transform(center)
	for i in 3:
		var at := Vector2((i - 1) * radius * 0.54, -radius * 0.08 if i == 1 else radius * 0.13)
		var dest := ROOTS.frame_destination(0, at, 1.0 if i == 1 else 0.66)
		var source := Rect2(ROOTS.frame_rects[0])
		var visible := smoothstep(-0.08, 0.27, age - absf(i - 1.0) * 0.08)
		source.size.y *= visible
		dest.position.y = at.y - dest.size.y * visible
		dest.size.y *= visible
		if visible > 0.0: layer.draw_texture_rect_region(ROOTS.texture, dest, source, Color(Color.WHITE, fade))

static func _hand_shadow(layer: Node2D, at: Vector2, angle: float, size: float, fade: float, palette: Array) -> void:
	var palm := PackedVector2Array()
	var hand := Transform2D(angle + PI, Vector2.ONE * size, 0.0, at)
	for point in HAND_OUTLINE: palm.append(hand * point)
	layer.draw_colored_polygon(palm, Color(palette[0], 0.86 * fade))
	palm.append(palm[0])
	layer.draw_polyline(palm, Color(palette[1], fade), 3.0, true)

static func sukuna_cut(layer: Node2D, center: Vector2, projection: Vector2, radius: float, side: float, phase: float) -> void:
	layer.draw_set_transform(center, 0.0, projection)
	if phase < 1.0:
		_warning(layer, radius, phase, 1.0)
		for line: Vector2 in LINES:
			_chord(layer, radius * 0.96, line, side, 0.10, 0.10 + phase * 0.24)
	else:
		var age := phase - 1.0
		var fade := 1.0 - smoothstep(0.12, 1.0, age)
		layer.draw_circle(Vector2.ZERO, radius, Color(INK, 0.54 * fade), true, -1.0, true)
		for i in LINES.size():
			var travel := smoothstep(0.0, 0.24, age + 0.12 - i * 0.024)
			_chord(layer, radius, LINES[i], side, travel, fade)
		_embers(layer, radius, age, fade, 13)
	layer.draw_set_transform(Vector2.ZERO)

static func sukuna_hand(layer: Node2D, at: Vector2, side: float, phase: float) -> void:
	var charge := smoothstep(0.06, 0.85, phase)
	var fade := charge * (1.0 - smoothstep(1.02, 1.34, phase))
	if fade <= 0.0: return
	for i in 3:
		var turn := -0.75 + i * 0.72 + phase * 1.8
		var axis := Vector2.from_angle(turn) * Vector2(side, 1.0)
		var width := (9.0 + 20.0 * charge) * (1.0 + i * 0.46)
		_ribbon(layer, at - axis * width * 0.38, at + axis * width, 0.64, phase * 1.3 + i * 0.19, 7.0, fade * 0.78)
	layer.draw_circle(at, 3.0 + 4.0 * charge, Color(WHITE, fade * 0.8), true, -1.0, true)

static func sukuna_domain(layer: Node2D, center: Vector2, projection: Vector2, radius: float,
		phase: Domain.Phase, progress: float, pulse_age: float) -> void:
	if phase == Domain.Phase.IDLE: return
	layer.draw_set_transform(center, 0.0, projection)
	if phase == Domain.Phase.WINDUP:
		_warning(layer, radius, progress, 1.0)
		var inner := radius * lerpf(0.24, 0.94, smoothstep(0.0, 1.0, progress))
		layer.draw_arc(Vector2.ZERO, inner, 0.0, TAU, 72, Color(RED, 0.48), 2.5, true)
		for i in 8:
			var angle := TAU * i / 8.0
			layer.draw_arc(Vector2.ZERO, radius * 0.93, angle - 0.04, angle + 0.04, 5, Color(EDGE, 0.74), 4.0, true)
	else:
		var opacity := 1.0 if phase == Domain.Phase.ACTIVE else 1.0 - smoothstep(0.0, 1.0, progress)
		var hit := 1.0 - smoothstep(0.04, 0.34, pulse_age)
		layer.draw_circle(Vector2.ZERO, radius, Color(INK, (0.48 + hit * 0.14) * opacity), true, -1.0, true)
		layer.draw_arc(Vector2.ZERO, radius, 0.0, TAU, 88, Color(EDGE, opacity), 4.0, true)
		layer.draw_arc(Vector2.ZERO, radius * 0.97, 0.0, TAU, 88, Color(RED, 0.35 * opacity), 2.0, true)
		var turn := progress * 0.40 if phase == Domain.Phase.ACTIVE else 0.0
		for i in 9:
			var line := Vector2((-0.63 if i < 5 else 0.75) + turn, (i % 5 - 2.0) * 0.38)
			var travel := smoothstep(0.0, 0.12, pulse_age + 0.055 - (i % 3) * 0.018)
			_chord(layer, radius, line, 1.0, travel, hit * opacity)
		var drift := 0.5 - 0.5 * cos(progress * TAU * 2.0)
		_embers(layer, radius, drift, opacity * (0.30 + 0.7 * hit), 24)
	layer.draw_set_transform(Vector2.ZERO)

static func _warning(layer: Node2D, radius: float, progress: float, opacity: float,
		shade := INK, rim := EDGE, fill := WHITE) -> void:
	layer.draw_circle(Vector2.ZERO, radius, Color(shade, (0.30 + 0.18 * progress) * opacity), true, -1.0, true)
	layer.draw_arc(Vector2.ZERO, radius, 0.0, TAU, 80, Color(shade, opacity), 8.0, true)
	layer.draw_arc(Vector2.ZERO, radius, 0.0, TAU, 80, Color(rim, 0.94 * opacity), 4.0, true)
	if progress > 0.0:
		layer.draw_arc(Vector2.ZERO, radius, -PI / 2.0, -PI / 2.0 + TAU * progress, 64, Color(fill, opacity), 3.0, true)

static func _chord(layer: Node2D, radius: float, line: Vector2, side: float, travel: float, opacity: float) -> void:
	if travel <= 0.0 or opacity <= 0.0: return
	var y := radius * line.y
	var half := sqrt(radius * radius - y * y)
	var mirror := Vector2(side, 1.0)
	var start := Vector2(-half, y).rotated(line.x) * mirror
	var end := Vector2(half, y).rotated(line.x) * mirror
	_ribbon(layer, start, end, travel, line.y + 0.47, 12.0, opacity)

static func _ribbon(layer: Node2D, start: Vector2, end: Vector2, travel: float, bend: float, width: float,
		opacity: float, shade := INK, outer := RED, inner := WHITE) -> void:
	var along := end - start
	var normal := along.orthogonal().normalized()
	var upper := PackedVector2Array()
	var lower := PackedVector2Array()
	var core := PackedVector2Array()
	for i in 13:
		var ratio := float(i) / 12.0
		var u := ratio * travel
		var point := start + along * u + normal * sin(u * PI) * bend * width
		var taper := pow(maxf(0.0, sin(ratio * PI)), 0.62) * width
		upper.append(point + normal * taper * 0.55)
		lower.append(point - normal * taper * 0.45)
		core.append(point)
	lower.reverse()
	upper.append_array(lower)
	layer.draw_colored_polygon(upper, Color(shade, opacity))
	layer.draw_polyline(core, Color(outer, 0.90 * opacity), width * 0.53, true)
	layer.draw_polyline(core, Color(inner, opacity), maxf(1.0, width * 0.20), true)

static func _embers(layer: Node2D, radius: float, age: float, opacity: float, count: int) -> void:
	for i in count:
		var heading := Vector2.from_angle(i * 2.399963)
		var spread := 0.27 + 0.65 * fposmod(i * 0.618, 1.0)
		var spot := heading * radius * spread * (0.75 + 0.25 * age)
		var length := lerpf(18.0, 3.0, age) * (1.0 + i % 3 * 0.27)
		layer.draw_line(spot, spot + heading * length, Color(EDGE, opacity * 0.56), 1.8, true)
