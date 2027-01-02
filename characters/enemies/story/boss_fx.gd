extends "res://characters/figure/energy_stroke.gd"

const Domain := preload("res://characters/enemies/story/boss_domain.gd")
const Rig := preload("res://characters/enemies/story/layers/motion.gd")
const Melee := preload("res://characters/enemies/story/melee_fx.gd")
const ROOTS := preload("res://characters/enemies/skins/roots.tres")
const PULSE_SECONDS := 0.46
const CHEST := Vector2(0, -87)
const COLORS := {
	&"sukuna": [Color("ff4554"), Color("b70024"), Color("300617")],
	&"todo": [Color("ffd462"), Color("f27014"), Color("452016")],
	&"toji": [Color("ceefff"), Color("6296be"), Color("12233c")],
	&"hanami": [Color("dcf981"), Color("639b2a"), Color("372515")],
	&"mahito": [Color("e3a2ff"), Color("8636cb"), Color("280f3f")],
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

var _is_front: bool
var _palm := PackedVector2Array(HAND_OUTLINE)

func _init(front: bool) -> void:
	_is_front = front
	z_as_relative = false
	z_index = 2 if front else -2
	_palm.append(_palm[0])

func _ready() -> void:
	super()
	for palette: Array in COLORS.values(): prepare_stroke(palette[0], palette[1])

func melee(rig: Rig, phase: float, kick: bool, hit := Vector2.INF, blink := false) -> void:
	Melee.draw(self, rig, phase, kick, hit, blink, _is_front, COLORS[rig.who][0])

# Dismantle covers the whole locked strip on one beat, including its near end.
static func dismantle_source(rig: Rig) -> Vector2:
	# Keep the spinning strokes clear of the raised finger on either side.
	return rig.cast_tip() + rig.transform.basis_xform(Vector2(47, -38))

func dismantle(rig: Rig, end: Vector2, projection: Vector2, half_width: float, phase: float) -> void:
	var palette: Array = COLORS[rig.who]
	var tint: Color = palette[0]
	var normal := (end / projection).normalized().orthogonal() * half_width * projection
	if phase < 1.0:
		if _is_front:
			_charge(rig, dismantle_source(rig), phase, tint)
		else:
			var pinch := 1.0 - smoothstep(0.42, 1.0, phase)
			for i in [-1, 1]:
				streak(normal * i * pinch, end + normal * i * pinch, 0, 6, tint, 1.0 - pinch)
		return
	var age := phase - 1.0
	var fade := 1.0 - smoothstep(0.06, 0.76, age)
	if fade <= 0.0: return
	var side := signf(rig.scale.x)
	if _is_front:
		var offset := CHEST + Vector2.UP * 36.0 * age
		_slash(offset, end + offset, -7.0 * side, 24.0, fade, palette)
		for i in 4:
			var center := offset + end * (0.21 + i * 0.24)
			var cross := Vector2(32 * side, -47) * (0.72 + age)
			streak(center - cross, center + cross, 0, 10.0 * fade, tint, fade)
		return
	for i in 3:
		var start := normal * (i - 1) * (0.35 + 0.72 * age)
		var finish := end - start
		draw_line(start, finish, Color(palette[2], fade), 10.0 * fade, true)
		streak(start, finish, 0, 8.0, tint, fade)

# Aimed attacks travel to the locked point, even when the victim has moved.
func skill(rig: Rig, center: Vector2, projection: Vector2, radius: float, phase: float) -> void:
	var palette: Array = COLORS[rig.who]
	var side := signf(rig.scale.x)
	if _is_front:
		if phase < 1.18:
			_launch(rig, center, phase, palette[0])
		if phase >= 1.0:
			_impact(rig.who, center, CHEST, radius, side, phase - 1.0, palette)
	elif phase >= 1.0:
		_spread(rig.who, center, projection, radius, side, phase - 1.0, palette)

func signature_skill(rig: Rig, skill, at: Vector2, phase: float) -> void:
	var palette: Array = COLORS[rig.who]
	var side := signf(rig.scale.x)
	var origin: Vector2 = skill.origin - at
	var target: Vector2 = skill.target - at
	if phase < 1.0:
		if not _is_front: return
		var source := rig.cast_tip()
		_charge(rig, source, phase, palette[0])
		if rig.who == &"todo":
			var close := smoothstep(0.67, 1.0, phase)
			for i in [-1, 1]:
				var palm := source + Vector2(i * (60 - 46 * close), 0)
				crescent(palm, Vector2(12, 40), 0 if i < 0 else PI, PI, 8.0, palette[0], close)
		return
	var age := phase - 1.0
	var fade := 1.0 - smoothstep(0.04, 0.68, age)
	if rig.who == &"hanami":
		for root: Vector2 in skill.roots:
			if _is_front: _leaves(root - at, skill.ROOT_RADIUS, age, palette)
			else: _spread(rig.who, root - at, skill.projection, skill.ROOT_RADIUS, side, age, palette)
		return
	if fade <= 0.0: return
	match rig.who:
		&"todo":
			if _is_front:
				_impact(rig.who, target, CHEST, skill.CLAP_RADIUS, side, age, palette)
			else:
				var size := Vector2(86, 30) * (1.0 + age)
				crescent(Vector2.ZERO, size, age * TAU, 5.2, 13.0 * fade, palette[0], fade)
				if not origin.is_zero_approx():
					crescent(origin, size, -age * TAU, 5.2, 13.0 * fade, palette[0], fade)
				var palm := target + CHEST
				for i in 3:
					var ring := Vector2(18, 49) * (1.0 + 0.46 * i + age)
					crescent(palm + Vector2(side * (i + 1) * 26, 0), ring, 0 if side > 0 else PI,
						PI, 9.0 * fade, palette[0], fade)
		&"toji":
			var tip: Vector2 = skill.tip - at
			if _is_front:
				_slash(origin + Vector2(0, -52), tip + Vector2(0, -147), -25, 23, fade, palette)
				flare(target + CHEST, skill.axis.angle(), 34, palette[0], age)
			else:
				var normal: Vector2 = skill.axis.orthogonal() * skill.projection
				for i in 5:
					var drift := normal * (i - 2) * 24.0
					var start := origin.lerp(tip, age + 0.06 * (i % 3))
					streak(start + drift, tip + drift * 0.55, 0, 12 - i, palette[0], fade)
		&"mahito":
			var angle: float = skill.axis.angle()
			var radius: float = skill.RANGE[rig.who]
			var sweep: float = skill.SWEEP * side
			if _is_front:
				crescent(origin + CHEST, skill.projection * radius, angle, 2.0 * sweep, 28.0 * fade, palette[0], fade)
				var arm := Vector2.from_angle(angle + sweep * lerpf(-1, 1, smoothstep(0.0, 0.38, age)))
				var blade: Vector2 = arm * skill.projection * radius + origin + CHEST
				if rig.active == rig.release:
					streak(rig.cast_tip(), blade, -24.0 * side, 29.0 * fade, palette[0], fade)
			else:
				for i in 3:
					var direction := Vector2.from_angle(angle + sweep * (i - 1) * 0.65)
					var grasp: Vector2 = origin + direction * skill.projection * radius * (0.59 + age * 0.34)
					_hand(grasp, direction.angle(), 49.0, fade, palette)

func domain(rig: Rig, effect: Domain, center: Vector2, projection: Vector2) -> void:
	var palette: Array = COLORS[rig.who]
	var progress := effect.phase_progress
	var side := signf(rig.scale.x)
	var winding := effect.phase == Domain.Phase.WINDUP
	var recovery := effect.phase == Domain.Phase.RECOVERY
	var pulse := effect.pulse_age / PULSE_SECONDS
	# Keep a single direction throughout each cut, then reverse on the next beat.
	var beat := 0
	if pulse < 1.0:
		var elapsed: float = (1.0 if recovery else progress) * effect.rules.seconds[1]
		beat = effect.rules.beats.bsearch(elapsed, false)
	if beat > 0 and beat % 2 == 0: side = -side
	# Draw the buildup behind the seal so both hands stay visible.
	if rig.who == &"sukuna" and (winding or is_inf(pulse)):
		if _is_front: return
		_charge(rig, rig.seal_center(), progress if winding else 1.0, palette[0])
	if _is_front:
		if winding or is_inf(pulse):
			_charge(rig, rig.cast_tip(), progress if winding else 1.0, palette[0])
		elif pulse < 1.0:
			var offset := Vector2(0, -52) if center.is_zero_approx() else CHEST
			_impact(rig.who, center, offset, effect.impact_radius, side, pulse, palette)
		return
	var strength := smoothstep(0.0, 0.65, progress) if winding else 1.0
	if recovery: strength = 1.0 - smoothstep(0.0, 0.85, progress)
	_residue(rig, center, projection, effect.impact_radius, strength, palette)
	if pulse < 1.0:
		_spread(rig.who, center, projection, effect.impact_radius, side, pulse, palette, beat * 0.21)

func _charge(rig: Rig, source: Vector2, phase: float, tint: Color) -> void:
	var power := smoothstep(0.0, 0.75, phase)
	var size := (19.0 + 25.0 * power) * (1.0 + 0.12 * sin(rig.time * 24.0))
	if rig.who == &"toji":
		# Light catches the edge of the tool.
		var shine := pow(absf(sin(phase * PI * 1.5)), 6.0) * power
		var edge := Vector2(signf(rig.scale.x), -0.18) * size
		streak(source - edge, source + edge * 1.8, 0, 5, tint, shine)
		streak(source + Vector2.UP * size, source + Vector2.DOWN * size, 0, 7, tint, shine)
		return
	glow(source, Vector2.ONE * size * 1.9, tint, power * 0.7)
	for i in 3:
		var angle := rig.time * 6.0 + i * TAU / 3.0
		var ray := Vector2.from_angle(angle) * size
		streak(source - ray * 1.25, source + ray, size * (0.27 + 0.16 * i), size * 0.31, tint, power)
	glow(source, Vector2.ONE * size * 0.6, HOT, power)

static func shot_position(source: Vector2, mark: Vector2, phase: float) -> Vector2:
	return source.lerp(mark + CHEST, smoothstep(0.74, 1.0, phase))

func _launch(rig: Rig, mark: Vector2, phase: float, tint: Color) -> void:
	var source := rig.cast_tip()
	if phase < 1.0: _charge(rig, source, phase, tint)
	if phase < 0.74: return
	var tip := shot_position(source, mark, phase)
	var start := source.lerp(tip, smoothstep(0.89, 1.18, phase))
	if tip.distance_squared_to(start) < 1.0: return
	var normal := source.direction_to(tip).orthogonal()
	var fade := 1.0 - smoothstep(1.0, 1.18, phase)
	if rig.who == &"toji":
		streak(start, tip, 13, 10, tint, fade)
		streak(start + normal * 9, tip, 18, 4, tint, fade)
		return
	glow(tip, Vector2(49, 40), tint, fade * 0.68)
	streak(start, tip, 0, 23, tint, fade)
	for i in [-1.0, 1.0]:
		streak(start + normal * i * 12.0, tip, i * 12.0, 8.0, tint, fade)
		streak(start + normal * i * 20.0, tip + normal * i * 6.0, i * 5.0, 3.0, tint, fade)

# Only the short contact and flying fragments pass in front of the actors.
func _impact(who: StringName, at: Vector2, offset: Vector2, radius: float, side: float, age: float, palette: Array) -> void:
	var tint: Color = palette[0]
	var fade := 1.0 - smoothstep(0.06, 0.72, age)
	var reach := radius * (1.0 - 0.46 * pow(1.0 - age, 6.0))
	var contact := at + offset
	if who != &"hanami": flare(contact, -0.37 * side, 47.0, tint, age)
	match who:
		&"sukuna":
			for i in 3:
				var direction := Vector2.from_angle(-0.59 if i < 2 else 0.74) * Vector2(side, 1.0)
				var middle := contact + Vector2.UP * (i - 1) * 37.0
				var span := direction * Vector2(reach, minf(116.0, reach))
				var end := middle + span * smoothstep(0.0, 0.23, age + 0.15 - i * 0.06)
				_slash(middle - span, end, 8.0, 20.0 - i * 3, fade, palette)
		&"toji":
			for i in 2:
				var axis := Vector2(side, -0.40 if i == 0 else 0.34) * reach
				var end := contact + axis * smoothstep(0.0, 0.28, age + 0.15 - i * 0.09)
				_slash(contact - axis, end, side * (56.0 - i * 88.0), 25.0 - i * 11, fade, palette)
		&"todo":
			for i in 10:
				var ray := Vector2.from_angle(i * 2.4) * Vector2(side, 0.70)
				var end := contact + ray * reach * (1.0 - 0.11 * (i % 4))
				streak(contact.lerp(end, age), end, 4, (21 - i) * fade, tint, fade)
			streak(contact - Vector2(side * reach, -37), contact + Vector2(side * reach, 0), -side * 39, 35 * fade, tint, fade)
		&"hanami":
			_leaves(at, radius, age, palette)
		&"mahito":
			for i in 2:
				var axis := Vector2.from_angle(0.4 + i * PI - age * 0.55)
				_hand(contact + axis * reach * 0.69, axis.angle(), 76.0, fade, palette)

func _slash(start: Vector2, end: Vector2, bend: float, width: float, fade: float, palette: Array) -> void:
	var offset := start.direction_to(end).orthogonal() * 6.0
	streak(start - offset, end, bend - 4.0, width * 1.8, palette[0], 0.36 * fade)
	streak(start, end, bend, width * fade, palette[0], fade)
	streak(start + offset * 2.4, end + offset * 0.6, bend * 1.2, 5.0, palette[0], fade * 0.8)

# Drifting embers, splinters or wisps between pulses. No fixed outline on the ground.
func _residue(rig: Rig, at: Vector2, projection: Vector2, radius: float, strength: float, palette: Array) -> void:
	if strength <= 0.0: return
	var tint: Color = palette[0]
	var time := rig.time
	glow(at, projection * radius * 1.18, palette[2], strength * 0.79)
	for i in 18:
		var u := fposmod(time * (0.68 + (i % 3) * 0.17) + i * 0.618, 1.0)
		var axis := Vector2.from_angle(i * 2.4) * projection
		var spot := at + axis * radius * (0.27 + 0.58 * fposmod(i * 0.385, 1.0))
		var drift := Vector2(sin(time * 3.0 + i) * 12.0, -65.0 * u)
		var alpha := sin(u * PI) * strength
		var length := 13.0 + i % 3 * 9.0
		if rig.who == &"sukuna":
			drift.x += u * 42
			streak(spot, spot + Vector2(1, -0.52) * length * 2.0, 0, 4.0, tint, alpha)
		elif rig.who == &"toji":
			drift = axis * u * 39.0
		var tip := spot + drift
		glow(tip, Vector2.ONE * length * 1.5, tint, alpha * 0.4)
		streak(tip, tip + drift.normalized() * length, sin(time * 4.0 + i) * 3.0, 5.0, tint, alpha)

func _spread(who: StringName, at: Vector2, projection: Vector2, radius: float, side: float,
		age: float, palette: Array, turn := 0.0) -> void:
	var tint: Color = palette[0]
	var fade := 1.0 - smoothstep(0.15, 1.0, age)
	var reach := radius * (1.0 - 0.55 * pow(1.0 - age, 7.0))
	glow(at, projection * radius * 1.16, palette[1], 0.68 * fade)
	match who:
		&"sukuna":
			for i in 7:
				var angle := (-0.58 if i < 4 else 0.80) + 0.21 * sin(turn * 5) + sin(i * 4.7) * 0.06
				var axis := Vector2.from_angle(angle) * Vector2(side, 1.0)
				var offset := (i - 1.5) * 0.43 if i < 4 else (5 - i) * 0.52
				var origin := at + axis.orthogonal() * projection * radius * offset
				var span := axis * projection * reach * sqrt(1.0 - offset * offset)
				var travel := smoothstep(0.0, 0.22, age + 0.13 - i % 4 * 0.04)
				var tip := origin + span * travel
				_slash(origin - span, tip, (i - 3) * 2.0, 22.0 - (i % 4) * 3.4, fade, palette)
				var chip := axis.rotated(0.48 - i % 2) * (12.0 + age * 48.0)
				streak(tip + chip * 0.16, tip + chip, 1.5, 5.0, tint, fade)
		&"todo", &"toji":
			for i in 9:
				var axis := Vector2.from_angle(i * 2.4) * Vector2(side, 1.0) * projection
				var point := at + axis * reach * (0.74 + 0.12 * (i % 3))
				var start := at.lerp(point, 0.21 + age * 0.66)
				streak(start, point, side * (15 - i), 16.0 * fade, tint, fade)
				streak(start + Vector2.UP * 8, point, 15.0, 5.0 * fade, tint, fade)
		&"hanami":
			_thorns(at, projection, reach, age, fade, palette, turn)
		&"mahito":
			for i in 5:
				var axis := Vector2.from_angle(i * TAU / 5.0 + 0.47 - age * 0.23 + turn)
				var point := at + axis * projection * radius * lerpf(0.69, 0.34, smoothstep(0.0, 0.66, age))
				glow(point, Vector2.ONE * radius * 0.47, tint, 0.62 * fade)
				_hand(point, axis.angle(), radius * 0.40, fade, palette)

func _hand(at: Vector2, angle: float, size: float, fade: float, palette: Array) -> void:
	var palm := Transform2D(angle + PI, Vector2.ONE * size, 0.0, at)
	for i in HAND_OUTLINE.size(): _palm[i] = palm * HAND_OUTLINE[i]
	_palm[-1] = _palm[0]
	draw_colored_polygon(_palm, Color(palette[2], fade * 0.88))
	draw_polyline(_palm, Color(palette[1], fade), 7.0, true)
	draw_polyline(_palm, Color(palette[0], fade), 2.2, true)
	streak(_palm[1], _palm[6], -size * 0.07, 7.0, palette[0], fade)

func _thorns(at: Vector2, projection: Vector2, reach: float, age: float, fade: float, palette: Array, turn: float) -> void:
	for i in 7:
		var axis := Vector2.from_angle(i * TAU / 7.0 + 0.22 + turn) * projection
		var end := at + axis * reach * (1.0 - (i % 3) * 0.08)
		var width := axis.orthogonal() * (9 + i % 3 * 3)
		var joint := at.lerp(end, 0.48) + axis.orthogonal() * reach * 0.10
		draw_colored_polygon([at - width, joint - width * 0.64, end, joint + width * 0.63, at + width], Color(palette[2], fade))
		var thorn := end + Vector2(axis.x * 24, -42 - i % 3 * 19) * (1.0 - age)
		draw_colored_polygon([end - Vector2(12, 0), thorn, end + Vector2(12, 0)], Color(palette[2], fade))
		streak(end, thorn, axis.x * 4, 9.0, palette[0], fade)
		streak(at, joint, 3, 10.0, palette[0], fade)
		streak(joint, end, -2, 7.0, palette[0], fade)
		streak(joint, joint + axis.rotated(0.52) * reach * 0.39, -9, 7.0, palette[0], fade)
	for i in 3:
		var base := at + Vector2((i - 1) * reach * 0.61, -reach * 0.12 if i == 1 else reach * 0.13)
		var dest := ROOTS.frame_destination(0, base, 1.0 if i == 1 else 0.72)
		var source := Rect2(ROOTS.frame_rects[0])
		var growth := smoothstep(-0.10, 0.25, age - absf(i - 1.0) * 0.08)
		source.size.y *= growth
		dest.position.y = base.y - dest.size.y * growth
		dest.size.y *= growth
		draw_texture_rect_region(ROOTS.texture, dest, source, Color(Color.WHITE, fade))

func _leaves(at: Vector2, radius: float, age: float, palette: Array) -> void:
	for i in 13:
		var axis := Vector2.from_angle(i * 2.4 + age * 0.53)
		var height := sin(PI * (0.14 + age * 0.86)) * (67 + i % 5 * 31)
		var tip := at + axis * Vector2(1, 0.48) * radius * (0.23 + age * 0.67) + Vector2.UP * height
		var blade := Vector2.from_angle(i + age * 7.0) * (9.0 + i % 4 * 3.0)
		streak(tip - blade, tip + blade, 5.0, 11.0, palette[0], 1.0 - age)
