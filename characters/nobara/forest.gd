extends "res://characters/nobara/crystals.gd"

# Positions on the ground, back to front. Z is the rake of the shaft in radians.
const STAKES := [
	Vector3(-0.16, -0.94, -0.14), Vector3(0.41, -0.81, 0.20), Vector3(-0.58, -0.72, -0.37),
	Vector3(0.78, -0.53, 0.29), Vector3(0.13, -0.44, -0.09), Vector3(-0.86, -0.34, -0.28),
	Vector3(-0.42, -0.19, 0.13), Vector3(0.94, -0.03, 0.38), Vector3(0.50, 0.05, -0.17),
	Vector3(-0.96, 0.12, -0.39), Vector3(-0.06, 0.27, 0.18), Vector3(0.78, 0.45, 0.29),
	Vector3(-0.64, 0.59, -0.20), Vector3(0.42, 0.79, 0.32), Vector3(-0.25, 0.92, -0.29),
]
const STEEL := Color("28243f")
const RIM := Color("858bd1")
const ROSE := Color("ff68aa")
const VIOLET := Color("4b18d5")
const CORE := Color("e3faff")
const SKY := Color("30baff")
const SHAFT := [Vector2(-9, -91), Vector2(9, -91), Vector2(7, -5), Vector2(0, 17), Vector2(-7, -5)]
const CAP := [Vector2(-21, -96), Vector2(-14, -101), Vector2(9, -102), Vector2(20, -98),
	Vector2(21, -89), Vector2(11, -84), Vector2(-11, -84), Vector2(-20, -88)]
const FACE := [Vector2(-19, -96), Vector2(-12, -100), Vector2(8, -100),
	Vector2(18, -97), Vector2(10, -93), Vector2(-11, -93)]

func _steel(light: Color, pulse: float, fade: float) -> void:
	draw_colored_polygon(SHAFT, Color(INK, fade))
	draw_colored_polygon([Vector2(-7, -88), Vector2(3, -85), Vector2(-2, 7), Vector2(-6, -6)], Color(STEEL, fade))
	draw_colored_polygon([Vector2(3, -85), Vector2(7, -86), Vector2(5, -7), Vector2(-2, 8)], Color(RIM.lerp(light, pulse), fade))
	draw_line(Vector2(6, -74), Vector2(4, -19), Color(CORE, fade), 1.6, true)
	draw_line(Vector2(-7, -78), Vector2(-6, -13), Color(light, fade * 0.92), 1.8, true)
	for i in 3:
		var at := Vector2(-7, -74 + i * 6)
		draw_line(at, at + Vector2(14, 4), Color(INK, fade), 5.2, true)
		draw_line(at, at + Vector2(14, 4), Color(ROSE if i == 1 else RIM, fade), 2.5, true)
	draw_colored_polygon(CAP, Color(INK, fade))
	draw_colored_polygon(FACE, Color(RIM.lerp(CORE, pulse), fade))
	draw_line(Vector2(-11, -99), Vector2(10, -99), Color(CORE, fade), 2, true)
	draw_line(Vector2(-12, -96), Vector2(7, -96), Color(STEEL, fade), 1.6, true)
	draw_colored_polygon([Vector2(9, -92), Vector2(18, -95), Vector2(19, -90), Vector2(9, -86)], Color(light, fade))
	draw_line(Vector2(-15, -91), Vector2(8, -90), Color(light, fade * 0.8), 2.3, true)
	if pulse > 0.05:
		halo(Vector2(3, -83), 46, light, pulse * 0.46)
		spike(Vector2(2, -87), Vector2(1, -3), 5 * pulse, Color(CORE, pulse))

# Broken paving at the foot hides the point. A second wave of chips follows the initial flash.
func _socket(root: Vector2, size: float, age: float, seed: int, fade: float, light: Color) -> void:
	draw_set_transform(root, 0, Vector2(size, size * 0.41))
	halo(ZERO, 68, INK, fade * 0.79)
	halo(Vector2(16, 18), 39, STEEL, fade * 0.62)
	for i in 6:
		var dir := Vector2.from_angle(i * 1.07 + seed)
		var tip := dir * (19.0 + (seed * 13 + 7 * i) % 19)
		spike(-dir * 3, tip, 11, Color(INK, fade))
		spike(dir * 7, tip - dir * 5, 2, Color(light, fade * 0.68))
	draw_set_transform(root, 0, Vector2.ONE * size)
	for i in 4:
		var at := Vector2(i * 12 - 23, 5 + (seed * 7 + i * 13) % 8)
		var top := at + Vector2(2 + i, -(6 + (seed * 5 + i * 11) % 12))
		var edge := at + Vector2(12 + i, -2)
		var left := top + Vector2(-6, 4)
		draw_colored_polygon([at, left, top, edge], Color(INK, fade))
		var cut := at.lerp(edge, 0.64) - Vector2(0, 3)
		draw_colored_polygon([left, top, cut], Color(STEEL.lightened(0.07), fade))
		draw_colored_polygon([top, cut, edge], Color(RIM.darkened(0.32), fade))
		draw_line(top, edge, Color(light, fade * 0.77), 1.2, true)
	if age > 0.50: return
	var t := age * 2.0
	halo(Vector2(9, -16) * t, (29 + t * 47), RIM, (1.0 - t) * 0.63)
	for i in 5:
		var side := -1 if i % 2 else 1
		var pos := Vector2(side * (7 + t * (44 + i * 9)), -4.0 * t * (1.0 - t) * (29 + (seed + i * 19) % 62))
		var corner := Vector2.from_angle(seed + i * 2.1 + side * t * 7.0) * (9 - i)
		var tint := (1.0 - t * t) * fade
		draw_colored_polygon([pos - corner, pos + corner.orthogonal(), pos + corner], Color(INK, tint))
		draw_line(pos - corner, pos + corner.orthogonal(), Color(light, tint), 2, true)

func _rip(root: Vector2, head: Vector2, power: float, edge: Color, light: Color, phase: float) -> void:
	if power <= 0.01: return
	var axis := root.direction_to(head)
	var side := axis.orthogonal()
	var path := PackedVector2Array([root])
	for i in range(1, 9):
		var t := i * 0.125
		var bend := (sin(i * 4.45 + phase) * 18 + 9 * sin(i + phase)) * sin(t * PI)
		path.append(root.lerp(head, t) + side * bend)
	for i in 8:
		var a := path[i]
		var b := path[i + 1]
		var width := (9 - i * 0.85) * power
		spike(a, a.lerp(b, 1.37), width * 1.37, Color(edge, 0.72 * power))
		spike(a, a.lerp(b, 1.12), width * 0.8, Color(light, power))
		draw_line(a, b, Color(CORE, power), width * 0.31 + 0.4, true)
	spike(path[2], path[6], 12 * power, Color(edge, power * 0.74))
	shard(path[1], head, 7 * power, light, CORE, power)
	shard(path[4], path[7] + side * 36, 6 * power, edge, CORE, power)
	halo(path[3], 67, edge, power * 0.62)

func plant(at: Vector2, radius: float, project: Vector2, t: float) -> void:
	if t < 0.54: return
	for i in STAKES.size():
		var stake: Vector3 = STAKES[i]
		var u := clampf(inverse_lerp(0.54 + (i % 4) * 0.047, 1, t), 0, 1)
		if u < 0.01: continue
		var size := _size(i)
		var root := at + _ground(i, radius, project)
		var point := root + Vector2.UP.rotated(stake.z) * (220 + i * 23 % 118) * (1.0 - u * u)
		draw_set_transform(point, stake.z, Vector2.ONE * size)
		shard(ZERO, Vector2(0, -178), u * 15, BLUE, ICE, u)
		_steel(ICE, u, u)

func _ground(i: int, radius: float, project: Vector2) -> Vector2:
	var stake: Vector3 = STAKES[i]
	return Vector2(stake.x, stake.y) * radius * project

func _size(i: int) -> float:
	return 0.90 + STAKES[i].y * 0.17 + (0.35 if i % 3 == 0 else -0.07)

# The two hand paintings overlap briefly at the apex. A continuous taper connects the sampled contacts.
func sweep(feet: Vector2, face: float, path: PackedVector2Array, u: float, head: Vector2) -> void:
	draw_set_transform(feet, 0, Vector2(face, 1))
	var fade := 1.0 - smoothstep(1.0, 1.85, u)
	var t := minf(1.0, u * u)
	var start := path[0]
	var end := path[-1]
	var bend := Vector2(134, -198)
	# Keep a smooth trail across both paintings and land exactly on the hammer face.
	var correction := head - start.bezier_interpolate(Vector2(21, -212), bend, end, t)
	var tail := maxf(0.0, u - 0.90)
	halo(head, 69, BLUE, 0.74 * fade)
	var prev := start.bezier_interpolate(Vector2(21, -212), bend, end, tail)
	var old := Vector2.ZERO
	for i in range(1, 19):
		var v := i / 18.0
		var p := start.bezier_interpolate(Vector2(21, -212), bend, end, lerpf(tail, t, v))
		p += correction * v * v * v
		if p.distance_squared_to(prev) < 0.5: continue
		var side := prev.direction_to(p).orthogonal() * fade * (4 * sin(v * 8) + 32 * sin(v * PI * 0.9)) * sqrt(t)
		draw_colored_polygon([prev - old, prev + old, p + side, p - side], Color(PLUM, fade * 0.47))
		draw_colored_polygon([prev - old * 0.49, prev + old * 0.71, p + side * 0.71, p - side * 0.49], Color(BLUE, fade * 0.92))
		draw_colored_polygon([prev + old * 0.11, prev + old * 0.67, p + side * 0.67, p + side * 0.11], Color(ICE, fade))
		draw_line(prev + old * 0.54, p + side * 0.54, Color(CORE, fade), 3, true)
		if i > 3 and i < 17: draw_line(prev + old * 1.34, p + side * 1.34, Color(ICE, fade), 2, true)
		old = side
		prev = p

func _fracture(at: Vector2, i: int, power: float, fade: float) -> void:
	var dir := at.normalized()
	var side := dir.orthogonal()
	var current := at
	var strength := fade * (0.23 + power * 0.77)
	for j in 5:
		var width := 8 + 5 * sin(j * 7.4 + i * 3.5)
		var step := (at.length() - 16) * 0.18
		var next := current - dir * step + side * (sin(j * 3.7 + i * 17.0) * step * 0.72)
		var edge := current + side * width
		var tip := next - side * width
		draw_colored_polygon([edge, current - side * width, tip, next + side * (width * 0.32)], Color(INK, fade))
		spike(current, current.lerp(next, 1.23), width * 0.64, Color(BLUE, strength))
		draw_line(edge, next + side * (width * 0.32), Color(RIM, fade * 0.71), 2, true)
		draw_line(current, next, Color(ICE, strength), 2.8, true)
		if j % 2:
			var chip := current.lerp(next, 0.52)
			var split := chip + side * width * 3.1 - dir * width * 1.71
			spike(chip, split, width * 0.72, Color(INK, fade))
			spike(chip, split, width * 0.29, Color(ICE, strength))
		current = next

func grove(at: Vector2, radius: float, project: Vector2, age: float, beat: int, fade: float) -> void:
	var power := 1.0 - smoothstep(0.0, 0.46, age)
	draw_set_transform(at, 0.0, project)
	halo(ZERO, radius * 1.19, VIOLET, fade * (0.43 + 0.4 * power))
	for i in STAKES.size():
		var root := _ground(i, radius, Vector2.ONE)
		_fracture(root, i, power, fade)
		halo(root, 77, SKY if i % 4 else PINK, fade * (0.18 + power * 0.55))
	for i in STAKES.size():
		var stake: Vector3 = STAKES[i]
		var root := at + _ground(i, radius, project)
		var light := ICE if i % 4 else ROSE
		var edge := BLUE if i % 4 else VIOLET
		var size := _size(i)
		var u := clampf((age - i % 3 * 0.022) / 0.59, 0, 1)
		var pulse := 1.0 - smoothstep(0.11, 1.0, u)
		var rake := stake.z + 0.052 * sin(age * 92.0 + i) * exp(-age * 23.0)
		draw_set_transform(root, rake, Vector2.ONE * size)
		var tip := Vector2(sin(i * 7.0 + beat) * 46, -(153 + (i * 79 + beat * 23) % 125))
		if pulse > 0.02:
			var end := tip * (0.52 + 0.48 * (1.0 - (1.0 - u) ** 7))
			_rip(end * u * u, end, pulse, edge, light, i + u * 16.0)
		_steel(light, pulse, fade)
		var glow_at := Vector2(10, -97)
		halo(glow_at, 21 + pulse * 17, light, fade * (0.58 + 0.32 * pulse))
		var ember := (age + beat + i * 0.31) * 4.4
		glint(glow_at + Vector2(14 * sin(ember), -37 * fposmod(ember * 0.36, 1)), 12, light, fade * 0.78, ember)
		_socket(root, size, age, i, fade, light)

func hammer_wave(at: Vector2, aim: Vector2, age: float) -> void:
	if age > 0.41: return
	var t := age / 0.41
	var power := 1.0 - t
	draw_set_transform(at, 0)
	var tip := aim - at
	if tip.length_squared() > 14: _rip(tip * t * t, tip, power, BLUE, ICE, 12 * t)
	halo(ZERO, 102, BLUE, power)
	for i in 6:
		var angle := 0.1 + i * 0.53
		var end := Vector2.from_angle(-angle) * (59 + (i * 79) % 99) * (1.0 - power ** 6)
		shard(end * t, end, power * 13, BLUE if i % 2 else PLUM, ICE, power)
	_socket(at, 1.31, age, 8, power, ICE)

func puncture(at: Vector2, t: float, beat: int) -> void:
	draw_set_transform(at, 0)
	var fade := 1.0 - t
	var dir := -1 if beat % 2 else 1
	var tip := Vector2(47 * dir, -188)
	var start := Vector2(-30 * dir, -11)
	var end := start.lerp(tip, 1.0 - 0.43 * fade ** 6)
	shard(start.lerp(tip, t), end, 7 * fade, PLUM, ICE, fade)
	glint(Vector2(0, -88), fade * 49, ICE, fade, t - 0.39 * dir)
	for i in 7:
		var ray := Vector2.from_angle(i * 1.01 + beat) * (63 + i * 8)
		var center := Vector2(0, -88)
		var point := center + ray * (1.0 - 0.75 * fade ** 5)
		spike(point - ray * fade * 0.4, point, 4 * fade, Color(ROSE if i % 2 else CORE, fade))
