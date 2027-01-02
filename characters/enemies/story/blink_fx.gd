extends RefCounted

const BossFX := preload("res://characters/enemies/story/boss_fx.gd")
# Offset across the motion, length, brush width and tail behind the body.
const STREAKS: Array[Vector4] = [
	Vector4(-83, 0.62, 5, 32), Vector4(-53, 0.94, 13, 67), Vector4(-42, 0.55, 4, 51),
	Vector4(4, 1.0, 15, 84), Vector4(39, 0.72, 8, 17), Vector4(68, 0.91, 5, 43)
]

static func draw(canvas: BossFX, origin: Vector2, landing: Vector2, projection: Vector2,
		who: StringName, phase: float) -> void:
	if phase >= 2.0: return
	var palette: Array = BossFX.COLORS[who]
	if phase < 1.0:
		_draw_mark(canvas, landing, projection, palette, phase)
		var gather := smoothstep(0.18, 1.0, phase)
		if gather > 0.0 and not origin.is_equal_approx(landing):
			var axis := origin.direction_to(landing)
			for i in 4:
				var aft := origin + Vector2.UP * (35 + 44 * i)
				var tip := aft - axis * (26.0 + (1.0 - gather) * 44.0)
				var tail := tip - axis * (32.0 + i * 11.0)
				canvas.streak(tail, tip, 2.0 * i, 5.0 + i, palette[0], gather)
		return
	_draw_wake(canvas, origin, landing, projection, palette[0], phase - 1.0)

static func _draw_mark(canvas: BossFX, at: Vector2, projection: Vector2, palette: Array, phase: float) -> void:
	var tint: Color = palette[0]
	var focus := smoothstep(0.0, 1.0, phase)
	var size := Vector2(68, 39) * projection * (1.0 - 0.36 * focus)
	canvas.glow(at, size * 1.4, palette[2], 0.85)
	canvas.glow(at, size, tint, 0.36 + 0.48 * focus)
	for i in 4:
		var axis := Vector2.from_angle(i * PI * 0.5) * projection
		var point := at + axis * (85.0 - 36.0 * focus)
		canvas.streak(point + axis * 24.0, point, 0.0, 8.0, tint, 0.72 + 0.28 * focus)
	for i in 2:
		canvas.crescent(at, size, i * PI + 2.4 * phase, 2.65, 9.0 + 4.0 * focus, tint, 1.0)
	var shaft := Vector2(16, -92) * (1.0 - 0.52 * focus)
	canvas.streak(at + shaft, at, 2.0, 8.0 + 7.0 * focus, tint, 1.0)
	canvas.streak(at - Vector2(34, 0), at + Vector2(34, 0), 0.0, 5.0, tint, 1.0)

static func _draw_wake(canvas: BossFX, origin: Vector2, landing: Vector2, projection: Vector2,
		tint: Color, age: float) -> void:
	var fade := 1.0 - smoothstep(0.0, 0.95, age)
	if fade <= 0.0: return
	var axis := origin.direction_to(landing)
	var across := axis.orthogonal()
	var reach := minf(170.0, origin.distance_to(landing) * 0.46)
	var size := Vector2(77, 39) * projection * (1.0 + 0.55 * age)
	canvas.crescent(landing, size, PI * 0.5, 4.8, 16.0 * fade, tint, fade)
	for i in 6:
		var spoke := Vector2.from_angle(i * TAU / 6.0 + 0.31) * projection
		var dust := landing + spoke * (46.0 + 66.0 * age)
		var rise := Vector2.UP * sin(age * PI) * (18 + (i % 3) * 14)
		canvas.streak(dust + rise, dust + rise + spoke * 26.0, 2.0, 8.0 * fade, tint, fade)
	if reach < 1.0: return
	canvas.crescent(origin, size, -PI * 0.5, 4.8, 10.0 * fade, tint, fade)
	# Leave a gap between the two bursts so the path never reads as a ranged hit.
	for stroke in STREAKS:
		var offset := Vector2(0, -115) + across * stroke.x
		var span := axis * reach * stroke.y
		var width := stroke.z * fade
		var start := origin + offset - axis * stroke.w
		var end := landing + offset + axis * 26.0
		var drift := span * (1.0 - fade)
		var sweep := across * stroke.x * 0.26
		canvas.streak(start + drift, origin + offset + span - sweep, 2.0, width, tint, fade)
		canvas.streak(landing + offset - span + drift + sweep, end, -2.0, width, tint, fade)
