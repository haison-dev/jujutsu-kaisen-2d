extends "res://characters/nobara/brush.gd"

# A blade has two facets, a dark spine and a moving white edge.
func shard(root: Vector2, end: Vector2, width: float, tint: Color, shine: Color, alpha: float) -> void:
	if width < 0.6 or alpha < 0.015 or end.distance_squared_to(root) < 4: return
	var side := root.direction_to(end).orthogonal() * width
	var waist := root.lerp(end, 0.38)
	var ridge := waist + side * 0.16
	draw_colored_polygon([root, waist - side, end, ridge], Color(tint, alpha))
	draw_colored_polygon([root, ridge, end, waist + side * 0.55], Color(shine, alpha))
	draw_line(ridge, end, Color(Color.WHITE, alpha), minf(width * 0.30, 2.3), true)

# Spread outwards like the thorns on the aura. Each blade rises, breaks free and dissipates separately.
func crown(at: Vector2, t: float, reach: float, edge: Color, light: Color) -> void:
	draw_set_transform(at, 0)
	for side: int in [-1, 1]:
		for i in 8:
			var u := clampf((t - i * 0.023) * 1.22, 0.0, 1.0)
			if u <= 0.0 or u >= 1.0: continue
			var power := sin(sqrt(u) * PI)
			var angle := -1.43 + i * 0.185 + 0.14 * u
			var ray := Vector2.from_angle(angle) * Vector2(side, 1.0)
			var start := Vector2(side * (30 + i * 3), -11)
			var length := reach * (1.0 - i * 0.054) * (1.0 if i % 2 == 0 else 0.76)
			var head := start + ray * length * (1.0 - (1.0 - u) ** 5)
			var tail := start.lerp(head, u * u)
			var bow := ray.orthogonal() * side * power * (17.0 + i * 1.2)
			var curve := PackedVector2Array()
			for j in 10:
				var v := j / 9.0
				curve.append(tail.lerp(head, v) + bow * sin(PI * v) * cos(4.0 * v + i + 7.0 * u))
			if power > 0.06 and head.distance_squared_to(tail) > 4:
				trace(curve, edge, light, (8 if i % 2 == 0 else 5) * power, power * 0.65)
			halo(head.lerp(tail, 0.4), 49 * power, edge, power * 0.72)
			shard(tail, head, (10 + (i % 3) * 3) * power, edge, light, power)
			if i % 2 == 0: glint(head, (19 + i) * power, light, power, angle)
			else: shard(curve[6], head + bow * 0.9, 5 * power, light, LIGHT, power)

# The fracture and the two rims share the collision ellipse.
func shock(at: Vector2, radius: float, project: Vector2, t: float) -> void:
	if radius <= 0.0 or t >= 1.0: return
	draw_set_transform(at, 0.0, project)
	var fade := 1.0 - t
	var front := radius * (1.0 - fade ** 5)
	halo(ZERO, radius * 1.36, PLUM, fade * 0.67)
	if front > 1.0:
		bands(front / 1.09, 2.8 * t, ICE, fade)
		bands(front * 0.68, -3.1 * t, PINK, fade * 0.77)
	for i in 13:
		var dir := Vector2.from_angle(i * TAU / 13.0)
		var bend := dir.rotated(0.16 if i % 2 else -0.12)
		var tip := dir * radius * (0.72 + 0.28 * sin(i * 2.6) ** 2)
		trace([ZERO, tip * 0.33, bend * tip.length() * 0.57, tip], PLUM, ICE, 5 * fade + 1, fade)
		if i % 2: glint(tip, 23 * fade, ICE, fade, 2 * t)
