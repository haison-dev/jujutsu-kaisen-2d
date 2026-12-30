extends RefCounted

# Energy paths behind the body and a short highlight over the striking hand.
# Use the animation clock so an impact pause also holds the travelling light.
const Paint := preload("res://characters/yuji/skill_fx.gd")
const Moves := preload("res://characters/yuji/moves.gd")
const RED := Color("ff1032")
const HOT := Color("ffc2a4")
const INK := Color("15061a")
const BLUE := Color("1454ef")
const ICE := Color("4ae6ff")
const SECTIONS := 10
var _line := PackedVector2Array()

func _init() -> void:
	_line.resize(SECTIONS + 1)

# A tapered lightning channel with a smooth large bend and a jagged inner core.
func _arc(layer: Node2D, start: Vector2, end: Vector2, curve: float, clock: float, size: float, fade: float, dark: bool) -> void:
	if fade < 0.025 or start.distance_squared_to(end) < 20: return
	var side := start.direction_to(end).orthogonal()
	for j in SECTIONS + 1:
		var u := float(j) / SECTIONS
		var lightning := (sin(2.68 * j + clock) + 0.78 * sin(4.47 * j - 0.32 * clock)) * (6.6 + 0.08 * absf(curve))
		_line[j] = start.lerp(end, u) + side * sin(PI * u) * (curve + lightning)
	var rim := RED if dark else BLUE
	var color := INK if dark else ICE
	if size <= 3.3:
		layer.draw_polyline(_line, Color(rim, fade), size * 1.68, true)
		layer.draw_polyline(_line, Color(color, fade), size, true)
		return
	_ribbon(layer, side, size * 1.65, Color(rim, fade * 0.22), clock)
	_ribbon(layer, side, size * 0.95, Color(rim, fade), clock)
	_ribbon(layer, side, size * 0.51, Color(color, fade), clock)
	layer.queue_streak(_line[1] + side * size, _line[3] + side * size, 1.6, Color(HOT if dark else Color.WHITE, fade))
	var fork := _line[4] + (end - start) * 0.28 - side * (36 + 16 * cos(clock))
	layer.queue_streak(_line[4], fork, size * 0.47, Color(rim, fade))
	layer.queue_streak(_line[4], fork, size * 0.20, Color(color, fade))

# Each strip tapers to a fine point. All the strips share the actor's existing
# triangle batch, even when the last blow lights several branches at once.
func _ribbon(hero: Node2D, side: Vector2, width: float, color: Color, clock: float, taper_start := false) -> void:
	var prev := Vector2.ZERO if taper_start else side * width
	for j in range(1, SECTIONS + 1):
		var u := float(j) / SECTIONS
		var next := side * width * (1.0 - u) * (1.25 + 0.42 * sin(2.1 * j + clock))
		if taper_start: next *= smoothstep(0.0, 0.28, u)
		var a := _line[j - 1]
		var b := _line[j]
		hero._queue_fx_quad(a - prev, a + prev, b + next, b - next, color)
		prev = next

func black_chain(hero: Node2D, elapsed: float, index: int, fist: Vector2) -> void:
	var wind: Vector2 = Moves.FLASH_BEATS[index]
	var gather := smoothstep(wind.x - 0.15, wind.x, elapsed)
	var release := smoothstep(wind.x, wind.y, elapsed)
	var fade := gather * (1.0 - smoothstep(0.0, 0.095, elapsed - wind.y))
	if fade <= 0.0: return
	var force := 0.65 + 0.12 * index
	var time := elapsed * 25.0
	_crescent(hero, index, gather, release, fade, time)
	hero.glow(fist, Vector2(127, 92) * force, Color(RED, 0.48 * fade))
	hero.glow(fist, Vector2(81, 63), Color(INK, 0.89 * fade))
	hero.glow(Vector2(0, -6), Vector2(139, 18), Color(RED, fade * 0.71))
	for i in 3:
		var edge := Vector2(-124 - 16 * i, -44 - 106 * i + 14 * sin(time + 2.0 * i))
		var root := Vector2(-54 - 25 * i, -4).lerp(edge, 0.70 + 0.3 * gather)
		var bow := 83.0 * (i - 1) + 9 * cos(time + 1.2 * i)
		_arc(hero, fist, root, -bow, time + i, 5.5 * force, fade, true)
		var tip := root + Vector2(36 * sin(i + time), -38 - 9 * i)
		hero.queue_streak(root, tip, force * 6.0, Color(RED, fade))
		hero.queue_streak(root, tip + Vector2(5, 0), force * 2.2, Color(HOT, fade))
	hero.draw_streaks()

# Alternate the charge above and below the rear shoulder, then open the full
# crescent behind the last cross. Both ends taper as the current fans out.
func _crescent(hero: Node2D, beat: int, gather: float, release: float, fade: float, clock: float) -> void:
	var lift: float = [-0.67, 0.6, -0.32, 0.0][beat]
	var center := Vector2(-24, -111)
	var radius := Vector2(106 + 14 * beat, 118 + 9 * beat) * (0.71 + gather * 0.29 + release * 0.09)
	var spread := (0.73 + 0.26 * beat) * (0.5 + gather * 0.5)
	var turn := PI + lift * (1.0 - release * 0.52)
	hero.glow(center + Vector2.from_angle(turn) * radius, Vector2(102, 116), Color(RED, 0.56 * fade))
	var prev := Vector2.ZERO
	var width := Vector2.ZERO
	for i in 21:
		var u := i / 20.0
		var axis := Vector2.from_angle(turn + (u * 2.0 - 1.0) * spread)
		var at := center + axis * radius
		var edge := axis * sin(PI * u) * (8.1 + 1.9 * beat + 2.5 * sin(clock + i * 2.5))
		if i > 0:
			hero._queue_fx_quad(prev - width, prev + width, at + edge, at - edge, Color(RED, fade))
			hero._queue_fx_quad(prev - width * 0.82, prev + width * 0.69, at + edge * 0.69, at - edge * 0.82, Color(INK, fade))
			if i % 4 == 2:
				hero.queue_streak(at + edge, at + edge * 2.4 + axis.orthogonal() * 13, 3.6, Color(HOT, fade))
		prev = at
		width = edge

# Each blow has a unique angle. The game already draws the final spread from
# the splash signal. This layer stays on the one reported victim.
func black_impact(hero: Node2D, target: Vector2, age: float, beat: int) -> void:
	var t := age / (0.39 if beat == 3 else 0.205)
	if t < 0.0 or t >= 1.0: return
	var fade := 1.0 - smoothstep(0.43, 1.0, t)
	var launch := 1.0 - pow(1.0 - t, 4.0)
	var force := 0.57 + 0.16 * beat
	var turn: float = [0.14, 0.42, -0.64, -0.09][beat]
	var reach := Vector2(580, 465) * force * (0.63 + 0.55 * launch)
	hero.glow(target, Vector2(194, 145) * force, Color(RED, fade * 0.38))
	# Let the target's recoil and the warning below it show through the widest cel.
	var ink := 0.69 if beat == 3 else 0.86
	Paint._paint(hero, 8 + mini(3, int(t * 5.0)), target, reach, ink * fade, turn)
	for ray in 4 + beat:
		var a := turn + ray * TAU / (4.0 + beat) + 0.23 * cos(ray * 4.2 + beat)
		var line := Vector2.from_angle(a) * reach * (0.38 + 0.11 * sin(ray * 1.37))
		var at := target + line * t * t * 0.71
		var tip := target + line
		var bend := 36.0 * sin(3.6 * ray + beat)
		hero.glow(at.lerp(tip, 0.64), Vector2(84, 80), Color(RED, 0.32 * fade))
		_arc(hero, at, tip, bend, ray + t * 7.0, force * (10.8 - 5 * t), fade, true)
		hero.queue_streak(tip, tip + line * (0.15 - t * 0.10), 4 * fade, Color(HOT, fade))
	hero.draw_streaks()
	hero.sparks(target, t, 228 * force, RED, 12 + beat * 3, 0.28)
	hero.sparks(target, t, 201 * force, INK, 9 + beat * 2, 0.52)

func flash_hand(layer: Node2D, fist: Vector2, elbow: Vector2, elapsed: float, index: int) -> void:
	var timing: Vector2 = Moves.FLASH_BEATS[index]
	var age := elapsed - timing.y
	var fade := smoothstep(timing.x - 0.10, timing.x, elapsed) * (1.0 - smoothstep(0.0, 0.095, age))
	if fade <= 0.0: return
	var power := 0.67 + 0.11 * index
	var across := elbow.direction_to(fist).orthogonal()
	for side: int in [-1, 1]:
		var edge := across * side
		_arc(layer, elbow + edge * 8, fist + edge * 10, 5 * side, 26 * elapsed * side, 2.7 * power, fade, true)
	Paint._paint(layer, 8, fist, Vector2(91, 82) * power, fade * 0.40, (fist - elbow).angle())


# A broad, painted current follows the release. Only the last few pixels
# cross in front of the hand or the shoe. Keep the floor clear of false rings.
func wake(hero: Node2D, slot: int, time: float, point: Vector2, beat: int, aura: bool) -> void:
	var wind := Vector2.ZERO
	var life := 0.27
	var echo := false
	match slot:
		1: wind = Vector2(hero.VANISH, hero.CUT_IMPACT)
		2:
			var first: float = hero.impact_time()
			echo = time > first + 0.065
			wind = Vector2(0.13, first)
			if echo: wind = Vector2(first + 0.055, first + hero.ECHO_DELAY)
			life = hero.ECHO_DELAY
		3: wind = Vector2(0.18, hero.impact_time())
		5: wind = Vector2(0.16, hero.impact_time())
		6:
			wind = Moves.FLURRY_BEATS[beat]
			life = 0.17 if beat == 4 else 0.10
		7:
			wind = Vector2(0.24, hero.impact_time())
			life = 0.40
		_: return
	var lead := 0.065 if slot == 6 else 0.16
	var age := time - wind.y
	var progress := smoothstep(wind.x, wind.y, time)
	var opacity := smoothstep(wind.x - lead, wind.y, time) * (1.0 - smoothstep(0.0, life, age))
	if opacity < 0.012: return
	var fade := opacity * (0.74 if aura else 1.0)
	var dark := slot == 3
	var rim := RED if dark else BLUE
	var light := HOT if dark else ICE
	var wave := Vector2(125, -113) if echo else point
	var clock := time * 27.0
	var back := Vector2(-41, -119)
	if slot == 1:
		back = Vector2(-119, -97)
	elif slot == 7:
		back = Vector2(-64, -109)
	hero.glow(back, Vector2(151, 165), Color(rim, 0.87 * fade))
	var spill := 0.36 if slot == 7 else 0.72
	hero.glow(back.lerp(wave, 0.46), Vector2(242, 112), Color(light, spill * fade))
	hero.glow(Vector2(0, -4), Vector2(129, 15), Color(light, 0.86 * fade))
	if not dark and not aura:
		var source := Vector2(-55, 12) if slot == 7 else Vector2(0, 12)
		Paint._paint(hero, 12 + int(time * 13.0) % 4, source, Vector2(302, 315), 0.78 * fade)
		hero.glow(back, Vector2(180, 184), Color(ICE, 0.68 * fade))
	match slot:
		1:
			for i in 3:
				var start := Vector2(-254 + i * 44, -224 + 106 * i)
				_arc(hero, wave, start, 40.0 - i * 43.0, clock + i, 8, fade, false)
		2:
			var turn := -1.0 if echo else 1.0
			for i in 2:
				var spine := Vector2(-90 + 46 * i, -107 + i * 29)
				_arc(hero, wave, spine, turn * (241 * i - 135), clock + i, 9.8, fade, false)
		3:
			for i in 4:
				var end := Vector2(-146 + 71 * i, -262 - 42 * sin(i * 1.09))
				_arc(hero, wave, end, -56 + 46 * i, clock + i, 8.5, fade, true)
				hero.glow(end, Vector2(69, 47), Color(RED, fade * 0.67))
		5:
			_sweep(hero, point, time, fade)
		6:
			_flurry(hero, wave, beat, clock, age, fade)
		7:
			for i in 3:
				var top := Vector2(-117 + 126 * i, -284 + 48 * sin(clock * 0.34 + i))
				var path := top.lerp(point, 0.30 * progress * (1.0 - smoothstep(0.0, 0.1, age)))
				_arc(hero, point, path, -41 + 41 * i, clock - i, 7.3, fade, false)
	var direction := -1 if slot == 7 else 1
	for i in 17:
		var u := fposmod(0.672 * i + 2.8 * time, 1.0)
		var shift := 141.0 * cos(i * 3.11) + (35 + 12 * sin(i)) * sin(8 * time + i)
		var tip := Vector2(shift - 9 + direction * u * 67, -285 * u)
		var tail := tip + Vector2(-15 * direction, 19 + 33 * absf(sin(i)))
		var alpha := fade * sin(PI * u)
		hero.queue_streak(tail, tip, 4.8, Color(rim, alpha))
		hero.queue_streak(tail.lerp(tip, 0.35), tip, 2.0, Color(light, alpha))
	hero.draw_streaks()

# The first pairs alternate high and low. The last punch fans out behind the fighter.
func _flurry(hero: Node2D, fist: Vector2, beat: int, clock: float, age: float, fade: float) -> void:
	var side := 1 if beat % 2 == 0 else -1
	if beat == 4:
		var open := smoothstep(-0.04, 0.06, age)
		for i in 5:
			var lane := float(i - 2)
			var tail := Vector2(-166 - 92 * open + absf(lane) * 36, -122 + lane * (41 + 42 * open))
			_arc(hero, fist, tail, 22 * lane, clock + i, 7.6, fade, false)
			hero.queue_streak(tail, tail + Vector2(-52, lane * 18), 2.7, Color(ICE, fade))
		Paint._paint(hero, 2, fist, Vector2(420, 317), fade)
		return
	var arc := 81.0 * side
	_arc(hero, Vector2(-133, -103 - side * 89), fist, arc, clock, 8.2, fade, false)
	_arc(hero, Vector2(-88, -101 + 89 * side), fist, -arc, clock + 0.6, 5.7, fade, false)
	Paint._paint(hero, beat % 2, fist, Vector2(362, 278), 0.91 * fade, -0.18 * side)

# The punch discharges through the target. The foot of the bolt stays on the arena floor.
func impact_line(hero: Node2D, fist: Vector2, ground: Vector2, age: float) -> void:
	if age < 0.0 or age >= 0.32: return
	var fade := 1.0 - smoothstep(0.04, 0.32, age)
	Paint._paint(hero, 12 + mini(3, int(age * 13.0)), ground, Vector2(341, 136), 0.86 * fade)
	var flash := 1.0 - smoothstep(0.027, 0.14, age)
	if flash <= 0.0: return
	var speed := age * 58.0
	hero.glow(ground, Vector2(130, 28), Color(ICE, flash))
	hero.glow(fist, Vector2(74, 55), Color(Color.WHITE, flash))
	_arc(hero, fist, ground, 3, speed, 12.0, flash, false)
	_arc(hero, ground, fist, -30, speed + 1.0, 3.3, flash, false)
	_arc(hero, ground, fist, 37, speed + 2.0, 2.3, flash * 0.82, false)
	hero.draw_streaks()

func _sweep(hero: Node2D, heel: Vector2, elapsed: float, fade: float) -> void:
	var phase := smoothstep(0.16, 0.37, elapsed)
	var spin := (phase - 0.5) * 2.8
	for ring in 3:
		var radius := Vector2(175 - ring * 24, 96 - ring * 18)
		for i in SECTIONS + 1:
			var u := float(i) / SECTIONS
			var turn := spin + (u - 1.0) * PI * 1.29
			var p := Vector2.from_angle(turn) * radius
			_line[i] = Vector2(3, -106) + p.rotated(-0.29)
		_ribbon(hero, Vector2.UP, 14.0, Color(BLUE, fade * 0.84), spin, true)
		_ribbon(hero, Vector2.UP, 7.7, Color(ICE, fade), spin, true)
		_ribbon(hero, Vector2.UP, 3.1, Color(Color.WHITE, fade), spin, true)
	Paint._paint(hero, 4 + mini(3, int(phase * 4)), heel, Vector2(203, 298), fade, spin)
	hero.glow(heel, Vector2(115, 94), Color(ICE, fade))
