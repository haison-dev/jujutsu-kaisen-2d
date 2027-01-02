extends RefCounted

# The warning and the hit share the same frozen ground coordinates.
const FX := preload("res://characters/enemies/story/boss_fx.gd")
const NAMES := {
	&"sukuna": "Giải", &"todo": "Bất Nghĩa Du Hí", &"toji": "Chú cụ · Đột kích",
	&"hanami": "Rễ cây trói buộc", &"mahito": "Vô Vi Chuyển Biến"
}
const RANGE := {&"todo": 410.0, &"toji": 480.0, &"hanami": 490.0, &"mahito": 320.0}
const WIDTH := 64.0
const OVERSHOOT := 64.0
const ROOT_RADIUS := 89.0
const CLAP_RADIUS := 100.0
const SWEEP := 0.72

var who: StringName
var origin: Vector2
var target: Vector2
var axis: Vector2
var projection: Vector2
var landing: Vector2
var tip: Vector2
var roots: Array[Vector2] = []
var outline := PackedVector2Array()

func _init(id: StringName) -> void:
	who = id

func aim(at: Vector2, mark: Vector2, field) -> void:
	origin = at
	target = mark
	projection = field.projection
	axis = ((target - origin) / projection).normalized()
	if axis.is_zero_approx(): axis = Vector2.RIGHT
	landing = origin
	match who:
		&"todo":
			# Clap to the opposite flank of the marked point.
			var step := Vector2(125 if axis.x >= 0.0 else -125, 0)
			landing = field.constrain(target + step)
			if absf(landing.x - target.x) < 100: landing = field.constrain(target - step)
		&"toji":
			landing = field.constrain(target + axis * 120.0 * projection)
			var normal := axis.orthogonal() * WIDTH * projection
			tip = target + axis * OVERSHOOT * projection
			outline = PackedVector2Array([at - normal, tip - normal, tip + normal, at + normal])
		&"hanami":
			var branch := axis.orthogonal() * 156.0 * projection
			roots = [target - branch, target, target + branch]
		&"mahito":
			outline = PackedVector2Array([origin])
			for i in 25:
				outline.append(origin + axis.rotated(lerpf(-SWEEP, SWEEP, i / 24.0)) * RANGE[who] * projection)

func damage_at(point: Vector2) -> int:
	var delta := (point - origin) / projection
	match who:
		&"todo":
			if ((point - target) / projection).length() <= CLAP_RADIUS: return 24
		&"toji":
			var forward := delta.dot(axis)
			var length := ((target - origin) / projection).length()
			if forward >= 0 and forward <= length + OVERSHOOT and absf(delta.cross(axis)) <= WIDTH: return 26
		&"hanami":
			for root in roots:
				if ((point - root) / projection).length() <= ROOT_RADIUS: return 21
		&"mahito":
			if delta.length() <= RANGE[who] and absf(axis.angle_to(delta)) <= SWEEP: return 23
	return 0

func draw_ground(canvas: FX, at: Vector2, phase: float) -> void:
	var tint: Color = FX.COLORS[who][0]
	var power := 0.46 + 0.54 * phase if phase < 1.0 else 1.0 - smoothstep(1.0, 1.5, phase)
	if power <= 0.0: return
	if not outline.is_empty():
		canvas.draw_set_transform(-at)
		canvas.draw_colored_polygon(outline, Color(tint, power * 0.24))
		canvas.draw_polyline(outline, Color(FX.COLORS[who][2], power), 7.0, true)
		canvas.draw_line(outline[-1], outline[0], Color(FX.COLORS[who][2], power), 7.0, true)
		canvas.draw_polyline(outline, Color(tint, power), 3.0, true)
		canvas.draw_line(outline[-1], outline[0], Color(tint, power), 3.0, true)
		if phase > 0.0 and phase < 1.0:
			if who == &"toji":
				var advance := origin.lerp(tip, smoothstep(0.0, 1.0, phase))
				var wing := axis.orthogonal() * WIDTH * 0.43 * projection
				var tail := advance.move_toward(origin, (axis * 33.0 * projection).length())
				for i in [-1, 1]:
					canvas.streak(tail + wing * i, advance, 0, 8, tint, power)
			else:
				canvas.crescent(origin, projection * RANGE[who] * phase, axis.angle(), SWEEP * 2.0, 9, tint, power)
	elif who == &"hanami":
		for root in roots:
			_ring(canvas, root - at, ROOT_RADIUS, power, tint)
			if phase > 0.0 and phase < 1.0:
				for i in 5:
					var ray := Vector2.from_angle(i * TAU / 5 + 0.36)
					var joint := ray * ROOT_RADIUS * 0.42 * phase
					canvas.streak(Vector2.ZERO, joint, 4, 9, tint, power)
					canvas.streak(joint, ray.rotated(0.22) * ROOT_RADIUS * 0.84 * phase, -3, 6, tint, power)
	else:
		_ring(canvas, target - at, CLAP_RADIUS, power, tint)
		if phase < 1.0:
			var side := signf(landing.x - target.x)
			for i in [-1, 1]:
				canvas.crescent(Vector2.ZERO, Vector2.ONE * CLAP_RADIUS * (1.0 - 0.76 * phase),
					PI if i < 0 else 0.0, 1.6, 10, tint, power)
			# The small mark behind the victim predicts movement, not an extra hit.
			canvas.draw_set_transform(landing - at, 0.0, projection)
			canvas.crescent(Vector2.ZERO, Vector2(35, 35), 0 if side > 0 else PI, 4.4, 11, tint, power)
	canvas.draw_set_transform(Vector2.ZERO)

func _ring(canvas: FX, center: Vector2, radius: float, power: float, tint: Color) -> void:
	canvas.draw_set_transform(center, 0.0, projection)
	canvas.draw_circle(Vector2.ZERO, radius, Color(tint, power * 0.18))
	canvas.draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, Color(FX.COLORS[who][2], power), 7.0, true)
	canvas.draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, Color(tint, power), 3.0, true)
