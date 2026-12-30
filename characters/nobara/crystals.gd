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

# The pressure front drives broken paving out to the edge of the hit area.
func shock(at: Vector2, radius: float, project: Vector2, t: float) -> void:
	if radius <= 0.0 or t >= 1.0: return
	draw_set_transform(at, 0.0, project)
	var fade := 1.0 - t
	var front := radius * (1.0 - fade ** 5)
	halo(ZERO, radius * 1.36, PLUM, fade * 0.67)
	if front < 1.0: return
	for i in 13:
		var dir := Vector2.from_angle(i * TAU / 13.0 + sin(i * 2.7) * 0.11)
		var tip := dir * front * (0.75 + 0.25 * sin(i * 2.6) ** 2)
		var bend := tip.rotated(0.16 if i % 2 else -0.12) * 0.58
		var crack := PackedVector2Array([ZERO, tip * 0.33, bend, tip])
		draw_polyline(crack, Color(INK, fade), 14 * fade, true)
		trace(crack, PLUM, ICE, 6 * fade + 1, fade)
		spike(bend, tip.rotated(0.31) * 0.87, 5 * fade, Color(INK, fade))
		shard(bend, tip.rotated(0.30) * 0.87, 4 * fade, BLUE, ICE, fade)
		if i % 2: glint(tip, 23 * fade, ICE, fade, 2 * t)
	for i in 21:
		var u := clampf((t - (i % 4) * 0.035) * 1.15, 0.0, 1.0)
		if u <= 0.0 or u >= 1.0: continue
		var dir := Vector2.from_angle(i * 2.4)
		var ground := at + dir * project * front * (0.66 + 0.32 * sin(i * 1.74) ** 2)
		var height := 4.0 * u * (1.0 - u) * (41 + (i * 89) % 110)
		var size := (8 + (i * 29) % 17) * (1.0 - u * u)
		draw_set_transform(ground, 0, Vector2(1.0, 0.43))
		halo(ZERO, size * 1.8, INK, fade * 0.87)
		draw_set_transform(ground, 0)
		var stone := Vector2.UP * height
		shard(ZERO, stone, 7 * fade, BLUE, ICE, fade)
		draw_set_transform(ground + stone, i * 1.76 + u * 4.5, Vector2.ONE * size)
		draw_colored_polygon([Vector2(-1, 0), Vector2(-0.4, -0.7), Vector2(0.79, -0.46), Vector2(1, 0.42), Vector2(-0.24, 0.53)], Color(INK, 1.0 - u * u))
		draw_colored_polygon([Vector2(-0.88, -0.02), Vector2(-0.39, -0.62), Vector2(0.70, -0.42), Vector2(0.09, -0.1)], Color("7871b3", fade))
		draw_colored_polygon([Vector2(0.09, -0.1), Vector2(0.70, -0.42), Vector2(0.84, 0.29)], Color(ICE, fade))

# Red corona, black core, and a short, white-hot split that travels along the channel.
func lightning(start: Vector2, end: Vector2, width: float, alpha: float, seed: float) -> void:
	if alpha <= 0.01 or start.distance_squared_to(end) < 9.0: return
	var normal := start.direction_to(end).orthogonal()
	var span := start.distance_to(end) * 0.115
	var path := PackedVector2Array([start])
	for i in range(1, 7):
		var t := i / 7.0
		var side := 1.0 if i % 2 else -1.0
		var bend := span * (side * 0.24 + sin(i * 4.75 + seed) * 1.06) * sin(PI * t)
		path.append(start.lerp(end, t) + normal * bend)
	path.append(end)
	draw_polyline(path, Color(FIRE, 0.22 * alpha), width * 2.1, true)
	for i in 7:
		var strength := width * (1.0 - i * 0.11)
		var blade := path[i].lerp(path[i + 1], 1.38)
		spike(path[i], blade, strength, Color(PINK, alpha))
		spike(path[i], blade, strength * 0.58, Color("10051b", alpha))
		draw_line(path[i], path[i + 1], Color(INK, alpha), 1.9, true)
	var index := 1 + floori(fposmod(seed, 4.0))
	var joint := path[index]
	var fork := joint.lerp(end, 0.43) + normal * span * 1.8
	spike(joint, fork, width * 0.30, Color(FIRE, alpha))
	draw_line(joint, path[index + 1], Color(LIGHT, alpha), width * 0.13, true)

# Jagged afterimages stretch out behind the leap, then collapse into the hammer.
func rush(from: Vector2, to: Vector2, face: float, progress: float, age: float) -> void:
	if progress <= 0.0 or age >= 0.83: return
	draw_set_transform(from, 0.0, Vector2(face, 1))
	var delta := (to - from) * Vector2(face, 1)
	var fade := 1.0 - smoothstep(0.0, 0.83, age)
	var power := smoothstep(0.0, 0.39, progress) * fade
	var center := delta + Vector2.UP * (94 + 31 * sin(PI * progress))
	var tail := clampf(1.0 - progress + age, 0.0, 1.0)
	halo(center, 217, FIRE, 0.66 * power)
	halo(center, 161, INK, 0.86 * power)
	for i in 7:
		var start := Vector2(-47 - (i * 79) % 124, -34 - i * 44 + 32 * cos(3.6 * i))
		var offset := Vector2(-12, (3 - i) * 16)
		var tip := center + offset
		var root := start.lerp(tip, tail)
		var middle := root.lerp(tip, 0.62) + Vector2(0, -21 - 27 * sin(i + progress * 9))
		var edge := FIRE if i % 2 else PINK
		var width := (13 + (i * 13) % 22) * power
		shard(tip, root, width, INK, edge, 0.91 * power)
		shard(tip, middle, 0.47 * width, edge, LIGHT, power)
		if i % 2 == 0:
			lightning(tip, root, 11, power, 11 * progress + i * 2.7)
			glint(middle, 23 * power, edge, power, i + progress * 4)

func black_flash(at: Vector2, face: float, t: float) -> void:
	if t >= 1.0: return
	draw_set_transform(at, 0.0, Vector2(face, 1))
	var fade := 1.0 - t
	var burst := 1.0 - fade ** 7
	halo(ZERO, 223, FIRE, 0.84 * fade)
	halo(ZERO, 130, INK, fade)
	for i in 12:
		var ray := Vector2.from_angle(-PI * (i + 0.30) / 12.0 + sin(i * 1.8) * 0.21)
		var tip := ray * (195 + 134 * sin(i * 3.8) ** 2) * burst
		if i % 2 == 0:
			halo(tip * 0.62, 93, PINK, 0.7 * fade)
			spike(tip * 0.27, tip * 1.16, 13 * fade, Color(FIRE, 0.75 * fade))
			spike(tip * 0.34, tip * 1.06, 4 * fade, Color(LIGHT, fade))
		lightning(tip * t * t, tip, fade * 16 + 2, fade, 11 * t + i * 2.4)
		var splinter := tip + ray.orthogonal() * 17.0 * sin(i * 9.8)
		shard(tip.lerp(ZERO, 0.48 * fade), splinter, 7 * fade, INK, FIRE, fade)

# Tension pulls the two waving strands straight and raises thorns in their wake.
func braid(start: Vector2, end: Vector2, age: float, edge: Color, shine: Color, strength := 1.0) -> void:
	var distance := start.distance_to(end)
	if distance < 3.0 or age >= 0.83: return
	draw_set_transform(start, start.angle_to_point(end))
	var wave := minf(34.0, distance * 0.18) * (1.0 - smoothstep(0.0, 0.49, age))
	var fade := 1.0 - smoothstep(0.17, 0.83, age)
	for side: int in [-1, 1]:
		var path := PackedVector2Array()
		for i in 25:
			var u := i / 24.0
			var lift := sin(PI * u) * side
			var mark := Vector2(distance * u, lift * (wave * sin(u * 12.0 - age * 19.0) + 2.0))
			path.append(mark)
			if i % 4 != 0 or i == 0 or i == 24: continue
			var bloom := sin(PI * clampf((age - 0.12 * u) * 1.6, 0, 1))
			var tip := mark + Vector2(minf(50, distance * 0.19), lift * 66) * bloom
			shard(mark, tip, 8 * bloom, edge, shine, fade)
		trace(path, edge, LIGHT, 7 * strength * fade + 1, 0.85 * fade)
		glint(path[mini(24, roundi(age * 74.0))], 21 * fade, shine, fade)

func thorns(at: Vector2, age: float, edge: Color, shine: Color) -> void:
	draw_set_transform(at, 0)
	var fade := 1.0 - age
	halo(ZERO, 172, edge, fade * 0.72)
	for i in 11:
		var u := clampf((age - (i % 3) * 0.046) * 1.2, 0.0, 1.0)
		if u <= 0 or u >= 1.0: continue
		var angle := TAU * i / 11.0 - 0.47 + 0.18 * u
		var ray := Vector2.from_angle(angle) * (101 + 101 * sin(i * 2.4) ** 2)
		ray.y *= 1.51 if ray.y < 0 else 0.54
		var end := ray * (1.0 - (1.0 - u) ** 7)
		var root := end * u * u
		var size := fade * (12 + i % 3 * 5)
		var branch := root.lerp(end, 0.53)
		var tip := branch + (end - branch).rotated(0.68) * 0.82
		halo(branch, size * 3.7, shine, 0.85 * fade)
		shard(root, end, size, edge, shine, fade)
		shard(branch, tip, size * 0.51, shine, LIGHT, fade)
		if i % 2: glint(end, 31 * fade, shine, fade, u * 4)
