extends RefCounted

const Rig := preload("res://characters/enemies/story/layers/motion.gd")
const Brush := preload("res://characters/figure/energy_stroke.gd")

static func draw(canvas: Brush, rig: Rig, phase: float, kick: bool, hit: Vector2,
		blink: bool, front: bool, tint: Color) -> void:
	if phase < 0.0 or phase >= 1.86: return
	var side := signf(rig.scale.x)
	var point := rig.contact(kick)
	var age := maxf(0.0, phase - 1.0)
	var drive := rig.combat.hit
	var fade := drive * (1.0 - smoothstep(0.0, 0.34, age))
	if front:
		if fade > 0.0:
			canvas.glow(point, Vector2(26, 23) * rig.size, tint, 0.38 * fade)
		if phase >= 1.0 and hit.is_finite():
			# Freeze at contact height when the limb folds back. Ground Y is depth.
			var x := move_toward(hit.x, side * rig.contact_reach(kick), 32.0 * rig.size)
			var center := Vector2(x, rig.contact_height(kick) + hit.y * 0.5)
			_burst(canvas, center, side, tint, age, kick, blink)
		return
	if phase < 1.0:
		var power := (rig.combat.lift if kick else rig.combat.wind) * (1.0 - drive)
		var radius := (35.0 - 14.0 * power) * rig.size
		canvas.crescent(point, Vector2.ONE * radius, PI * phase * side, 4.6, 6.0, tint, power)
	if fade <= 0.0: return
	var reach := (167.0 if blink else 121.0) * rig.size * drive * (1.0 - age * 2.0)
	var tail := point + Vector2(-side, 0.66 if kick else 0.09) * reach
	var bend := side * (28.0 if kick else -5.0) * rig.size * drive
	for i in 3:
		var offset := Vector2.DOWN * (i - 1) * 17.0 * rig.size * drive
		var base := tail.lerp(point, 0.13 * i) + offset * 1.6
		canvas.streak(base, point + offset * 0.45, bend, 16.0 if i == 1 else 6.0, tint, fade)

static func _burst(canvas: Brush, center: Vector2, side: float, tint: Color,
		age: float, kick: bool, blink: bool) -> void:
	var power := 1.0 - smoothstep(0.03, 0.78, age)
	var radius := 33.0 if blink else (29.0 if kick else 23.0)
	var angle := -0.53 if kick else -0.12
	canvas.flare(center, angle * side, radius, tint, age)
	var size := Vector2(0.45, 1.0) * radius * (0.75 + age * 2.4)
	canvas.crescent(center, size, 0.0 if side > 0 else PI, 3.8, 8.0 * power, tint, power)
	for i in 5:
		var ray := Vector2.from_angle(angle + (i - 2) * 0.41) * Vector2(side, 1.0)
		var end := center + ray * radius * (1.5 + age * 2.0 + (i % 2) * 0.74)
		canvas.streak(center.lerp(end, age), end, 2.0 * side, 8.0 * power, tint, power)
