extends "res://characters/nobara/brush.gd"

const Motion := preload("res://characters/nobara/motion.gd")
const CombatTarget := preload("res://world/combat/combat_target.gd")
const VOLLEY := 3
const HAIRPIN := 4
const RESONANCE := 5
const BOOST := 6
const CHEST := Vector2(0, -88)
const TAIL := [0.49, 0.60, 0.72, 0.84]
var motion: Motion
var launch := Vector2.ZERO
var echoes: Array[Dictionary] = []
var pinned: Dictionary[CombatTarget, int] = {}

func clear() -> void:
	pinned.clear()
	echoes.clear()
	queue_redraw()

func prepare(index: int) -> void:
	pinned.clear()
	if index != HAIRPIN: return
	# Hairpin consumes the pins before the damage event. Follow moving targets by identity.
	for mob in motion.game.targets:
		if mob.nails > 0: pinned[mob] = mob.nails

func _pins() -> Dictionary[Vector2, int]:
	var counts: Dictionary[Vector2, int] = {}
	for mob in pinned:
		if is_instance_valid(mob): counts[mob.position] = pinned[mob]
	var aim := motion.game.arts.aim
	counts[aim] = mini(CombatTarget.MAX_NAILS, counts.get(aim, 0) + 1)
	pinned.clear()
	return counts

func tick() -> void:
	if not pinned.is_empty() and motion.game.arts.action == HAIRPIN:
		for mob in pinned:
			if is_instance_valid(mob): pinned[mob] = mob.nails
	for i in range(echoes.size() - 1, -1, -1):
		var hit := echoes[i]
		if motion.game.clock - hit.at >= TAIL[hit.id - VOLLEY]: echoes.remove_at(i)
	queue_redraw()

func land(index: int) -> void:
	var game := motion.game
	if index != BOOST and not game.arts.connected: return
	# Keep the actual contacts, even if the next cast selects another enemy.
	echoes.append({
		"id": index, "at": game.clock, "feet": game.hero.position,
		"from": motion.doll() if index == RESONANCE else launch,
		"pins": _pins() if index == HAIRPIN else {},
		"points": game.arts.points.duplicate(), "aim": game.arts.aim + CHEST,
	})

func _draw() -> void:
	var game := motion.game
	if game.revival.waiting: return
	var arts := game.arts
	if game.hero.buff > 0.0: _orbit(game.hero.position, game.clock, minf(1, game.hero.buff * 3))
	if arts.action >= VOLLEY and arts.elapsed < arts.impact_time():
		_windup()
	for hit in echoes:
		var t: float = (game.clock - hit.at) / TAIL[hit.id - VOLLEY]
		if t < 1.0: _afterglow(hit, t)
	draw_set_transform(ZERO, 0.0)

func _windup() -> void:
	var game := motion.game
	var arts := game.arts
	var t := arts.elapsed / arts.impact_time()
	var center := game.hero.position + CHEST
	var aim := arts.aim + CHEST
	match arts.action:
		VOLLEY:
			if arts.elapsed < arts.release_time():
				_swing(center, arts.facing, arts.elapsed / arts.release_time())
			else:
				var progress := (arts.elapsed - arts.release_time()) / (arts.impact_time() - arts.release_time())
				_fan(launch, aim, volley_points(), progress, 1.0)
		HAIRPIN:
			_prime(aim, t, _primary_count())
			for mob in game.targets:
				if mob.hp <= 0 or not mob.nails or mob.position == arts.aim: continue
				if ((mob.position - game.hero.position) / game.PROJECT).length() <= arts.DETONATION_RANGE:
					_prime(mob.position + CHEST, t, mob.nails)
		RESONANCE:
			_thread(motion.doll(), aim, t, t, 4.0)
			_seal(aim, t)
		BOOST:
			draw_set_transform(center, 0.0)
			halo(ZERO, 135, BLUE, t * 0.6)
			bands(165 - 96 * t, t * 2.7, GOLD, t)
			debris(1.0 - t, 17, 189, ICE, t)

func _afterglow(hit: Dictionary, t: float) -> void:
	match hit.id:
		VOLLEY:
			if t < 0.53: _fan(hit.from, hit.aim, hit.points, 1.0, 1.0 - t / 0.53)
			for point: Vector2 in hit.points: _pierce(point + CHEST, t)
		HAIRPIN:
			for point: Vector2 in hit.points: _explode(point + CHEST, t, hit.pins.get(point, 0))
		RESONANCE:
			for point: Vector2 in hit.points: _rupture(hit.from, point + CHEST, t)
		BOOST: _ascend(hit.feet, t)

func _swing(center: Vector2, face: float, t: float) -> void:
	draw_set_transform(center, 0, Vector2(face, 1))
	halo(Vector2(70, -12), 110, BLUE, 0.56 * t)
	var angle := -2.34 + t * 2.52
	for i in 3:
		var radius := 89 + 14 * i
		var finish := angle - 0.18 * i
		var start := finish - 1.92 * t
		draw_arc(ZERO, radius, start, finish, 32, Color(BLUE, t * 0.48), 14, true)
		draw_arc(ZERO, radius, start, finish, 32, Color(ICE, t), 4, true)
		glint(Vector2.from_angle(finish) * radius, 29, ICE, t, angle)

# Preview moving targets only during flight. Landed replaces these with actual contacts.
func volley_points() -> Array[Vector2]:
	var arts := motion.game.arts
	var branch := arts._branch()
	var radius: float = arts.VOLLEY_RADIUS * (1.0 + float(branch.get("radius_bonus", 0.0)))
	var limit: int = arts.VOLLEY_TARGETS + int(branch.get("targets", 0))
	var points: Array[Vector2] = []
	for mob in arts._around(arts.aim, radius):
		if points.size() == limit: break
		points.append(mob.position)
	return points

func _fan(start: Vector2, aim: Vector2, points: Array[Vector2], progress: float, alpha: float) -> void:
	if points.is_empty() or progress <= 0.001: return
	var angle := start.angle_to_point(aim)
	var ends: Array[Vector2] = []
	for point in points: ends.append((point + CHEST - start).rotated(-angle))
	# Spare nails converge on the primary. Sort across the shot to avoid crossing trails.
	while ends.size() < motion.game.arts.VOLLEY_TARGETS: ends.append(ends[0])
	ends.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.y < b.y)
	draw_set_transform(start, angle)
	halo(ZERO, 82, BLUE, alpha)
	for i in ends.size():
		var bend := lerpf(-95, 95, float(i) / (ends.size() - 1))
		var path := PackedVector2Array()
		for j in 17:
			var u := progress * j / 16.0
			path.append(ends[i] * u + Vector2.DOWN * sin(PI * u) * bend)
		if path[-1].distance_squared_to(path[-2]) < 0.0001: continue
		trace(path, BLUE, ICE, 11 * alpha + 1, alpha * 0.81)
		draw_polyline(path, Color(Color.WHITE, alpha), 2, true)
		var tip := path[-1]
		nail(tip, path[-2].direction_to(tip), 1.0, ICE, alpha)
		glint(tip, 19.0, ICE, alpha)
	glint(ZERO, 41, ICE, alpha, progress)

func _pierce(at: Vector2, t: float) -> void:
	draw_set_transform(at, -0.43 + sin(at.y) * 0.23)
	var fade := 1.0 - t
	halo(ZERO, 115, BLUE, fade * 0.89)
	bands(24 + 69 * (1 - fade ** 3), -t * 2.4, ICE, fade)
	for i in 8:
		var dir := Vector2.from_angle(i * PI / 4)
		var tip := dir * (120.0 if i % 2 == 0 else 64.0) * (1 - fade ** 6 * 0.67)
		spike(tip * t, tip, 14 * fade, Color(ICE, fade))
		spike(tip * t, tip, 6 * fade, Color(Color.WHITE, fade))
	glint(ZERO, 54 * fade, ICE, fade)
	debris(t, 14, 140, ICE, at.y)

func _primary_count() -> int:
	for mob in pinned:
		if is_instance_valid(mob) and mob.position == motion.game.arts.aim:
			return mini(CombatTarget.MAX_NAILS, pinned[mob] + 1)
	return 1

func _prime(at: Vector2, t: float, count: int) -> void:
	draw_set_transform(at, -0.48)
	halo(ZERO, 108, FIRE, 0.72 * t)
	bands(92 - 58 * t, -t * 2.5, PINK, t)
	for i in count:
		var axis := Vector2.from_angle(i * TAU / count - 0.27)
		nail(axis * (76 - 72 * t), -axis, 0.82, GOLD, t)
	glint(ZERO, 43 * t, FIRE, t)

func _explode(at: Vector2, t: float, count: int) -> void:
	var fade := 1.0 - t
	var burst := 1.0 - fade ** 7
	if count == 0:
		draw_set_transform(at, 0.0)
		glint(ZERO, 42 * fade, FIRE, fade)
		debris(t, 9, 80, GOLD, at.y)
		return
	draw_set_transform(at, 0.0, Vector2.ONE * (0.74 + 0.13 * count))
	halo(ZERO, 161, INK, fade)
	halo(ZERO, 137, FIRE, fade)
	bands(31 + 86 * burst, 0.1 + t * 2.1, FIRE, fade)
	for i in 15:
		var axis := Vector2.from_angle(TAU * i / 15.0 + 0.11 * sin(i * 33.0) + at.x)
		var ray := axis * (75 + (i * 37) % 86) * (0.32 + 0.68 * burst)
		ray.y *= 1.31 if ray.y < 0 else 0.7
		var base := ray * t * 0.70
		spike(base, ray, 18 * fade, Color(INK, fade))
		spike(base, ray * 0.90, 14 * fade, Color(FIRE, fade))
		spike(base, ray * 0.72, 7 * fade, Color(GOLD, fade))
	halo(ZERO, 73 * fade, GOLD, fade)
	glint(ZERO, 62 * fade, LIGHT, fade, t)
	debris(t, 24, 167, GOLD, at.x)

func _thread(start: Vector2, end: Vector2, time: float, alpha: float, width: float) -> void:
	if start.distance_squared_to(end) < 4: return
	draw_set_transform(start, start.angle_to_point(end))
	var length := start.distance_to(end)
	for i in range(-1, 2):
		var path := PackedVector2Array()
		for j in 25:
			var u := j / 24.0
			var wave := sin(u * 7.7 + time * 6.1) * i * 35
			var shock := sin(u * 95.7 + i * 12.1 + floorf(time * 24)) * 8.4
			path.append(Vector2(length * u, (wave + shock) * sin(PI * u)))
		trace(path, PLUM if i != 0 else PINK, Color("ffdaff"), width if i == 0 else width * 0.56, alpha)
		glint(path[posmod(int(time * 30.0) + i * 8, 24)], 18, PINK, alpha)
	glint(ZERO, 32, PINK, alpha)

func _seal(at: Vector2, t: float) -> void:
	draw_set_transform(at, 0.0)
	halo(ZERO, 139, INK, 0.87 * t)
	halo(ZERO, 123, PLUM, 0.68 * t)
	bands(108 - t * 36, t * 1.7, PINK, t)
	bands(89 - t * 27, -t * 2.2, PLUM, t)
	for i in 8:
		var dir := Vector2.from_angle(TAU * i / 8.0 + t * 1.7)
		spike(dir * (113 - t * 36), dir * (132 - t * 36), 5, Color(LIGHT, t))
	# A bound straw effigy projected on the target.
	draw_set_transform(at, -0.22, Vector2.ONE * (0.5 + 0.5 * t))
	for i in [-1, 1]:
		_straw(Vector2(0, 4), Vector2(i * 17, 48), t)
		_straw(Vector2(0, -12), Vector2(i * 41, -19), t)
	_straw(Vector2(0, 23), Vector2(0, -25), t)
	draw_circle(Vector2(0, -37), 15, Color(INK, t), true, -1, true)
	draw_circle(Vector2(0, -37), 13, Color(GOLD, t), true, -1, true)
	draw_arc(Vector2(0, -37), 11, 2.7, 5.5, 13, Color(LIGHT, t), 3, true)
	nail(Vector2(0, -150 * (1 - t)), Vector2.DOWN, 1.4, PINK, t)
	glint(ZERO, 28, PINK, t, t)

func _straw(a: Vector2, b: Vector2, alpha: float) -> void:
	var normal := a.direction_to(b).orthogonal()
	draw_line(a, b, Color(INK, alpha), 20, true)
	draw_line(a, b, Color(GOLD, alpha), 15, true)
	for i in [-1, 1]:
		draw_line(a + normal * i * 4, b + normal * i * 5, Color(LIGHT, alpha), 2, true)
	var tie := a.lerp(b, 0.65)
	draw_line(tie - normal * 8, tie + normal * 8, Color(PINK, alpha), 5, true)

func _rupture(start: Vector2, at: Vector2, t: float) -> void:
	var fade := 1.0 - t
	var blast := 1.0 - fade ** 6
	if t < 0.66: _thread(start, at, t, 1.0 - t / 0.66, 14 * fade)
	draw_set_transform(at, -0.31)
	halo(ZERO, 205, INK, fade)
	halo(ZERO, 161, PLUM, fade)
	bands(61 + blast * 100, t * 2.2, PLUM, fade)
	bands(51 + blast * 72, -t * 2.8, PINK, fade)
	for i in 8:
		var axis := Vector2.from_angle(i * PI / 4 + 0.33)
		var ray := axis * (216 if i % 2 else 116) * (0.54 + 0.46 * blast)
		var base := ray * t * t * 0.84
		spike(base, ray, 24 * fade, Color(INK, fade))
		spike(base, ray * 0.95, 17 * fade, Color(PINK, fade))
		spike(base, ray * 0.86, 8 * fade, Color(Color.WHITE, fade))
	debris(t, 32, 212, PINK, 0.51)
	draw_set_transform(at, 0.19)
	nail(Vector2(0, 50 * blast), Vector2.DOWN, 2.8, PINK, fade)
	glint(ZERO, 81 * fade, PINK, fade, 0.3)

func _orbit(feet: Vector2, time: float, alpha: float) -> void:
	draw_set_transform(feet, 0, Vector2(1, 0.32))
	bands(107, time * 1.6, GOLD, alpha * 0.78)
	for i in 3:
		var angle := time * 2.4 + i * TAU / 3
		var offset := Vector2(cos(angle) * 114, -97 + sin(angle) * 65)
		draw_set_transform(feet + offset, cos(angle) * 0.36)
		nail(Vector2(0, 17), Vector2.DOWN, 0.57, GOLD, alpha * 0.95)
		glint(Vector2(0, -16), 13, GOLD, alpha)

func _ascend(feet: Vector2, t: float) -> void:
	var fade := 1.0 - t
	var burst := 1.0 - fade ** 4
	draw_set_transform(feet, 0.0, Vector2(1.0, 0.36))
	bands(56 + 201 * burst, t * 2.0, ICE, fade)
	bands(56 + 144 * burst, -t * 2.3, GOLD, fade)
	draw_set_transform(feet, 0.0)
	for i in 16:
		var root := Vector2(72 + i * 17 % 82, 8 * sin(i * 1.39))
		if i % 2: root.x *= -1
		var ray := Vector2(root.x * 0.22, -134 - (i * 79) % 186) * burst
		spike(root + ray * t, root + ray, 12 * fade, Color(ICE if i % 3 else GOLD, fade))
		spike(root + ray * t, root + ray, 4 * fade, Color(Color.WHITE, fade))
		glint(root + ray, 26 * fade, GOLD, fade, t)
	for i in 2:
		var path := PackedVector2Array()
		for j in 44:
			var u := j / 43.0
			var angle := u * TAU + i * PI + t * 6
			path.append(Vector2(sin(angle) * (117 - 33 * u), -204 * u - t * 72 + cos(angle) * 21))
		trace(path, GOLD if i else BLUE, LIGHT if i else ICE, 9, fade * 0.88)
