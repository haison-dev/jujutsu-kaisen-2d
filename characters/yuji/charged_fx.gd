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
func _ribbon(hero: Node2D, side: Vector2, width: float, color: Color, clock: float) -> void:
	var prev := side * width
	for j in range(1, SECTIONS + 1):
		var u := float(j) / SECTIONS
		var next := side * width * (1.0 - u) * (1.25 + 0.42 * sin(2.1 * j + clock))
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
	hero.glow(fist, Vector2(127, 92) * force, Color(RED, 0.68 * fade))
	hero.glow(fist, Vector2(81, 63), Color(INK, 0.89 * fade))
	hero.glow(Vector2(0, -6), Vector2(139, 18), Color(RED, fade * 0.71))
	for i in 3:
		var edge := Vector2(-124 - 16 * i, -44 - 106 * i + 14 * sin(time + 2.0 * i))
		var root := Vector2(-54 - 25 * i, -4).lerp(edge, 0.70 + 0.3 * gather)
		var bow := 83.0 * (i - 1) + 9 * cos(time + 1.2 * i)
		_arc(hero, root.lerp(fist, release * 0.33), fist, bow, time + i, 5.5 * force, fade, true)
		var tip := root + Vector2(36 * sin(i + time), -38 - 9 * i)
		hero.queue_streak(root, tip, force * 6.0, Color(RED, fade))
		hero.queue_streak(root, tip + Vector2(5, 0), force * 2.2, Color(HOT, fade))
	hero.draw_streaks()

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
	hero.glow(target, Vector2(214, 168) * force, Color(RED, fade * 0.69))
	Paint._paint(hero, 8 + mini(3, int(t * 5.0)), target, reach, fade, turn)
	for ray in 4 + beat:
		var a := turn + ray * TAU / (4.0 + beat) + 0.23 * cos(ray * 4.2 + beat)
		var line := Vector2.from_angle(a) * reach * (0.38 + 0.11 * sin(ray * 1.37))
		var at := target + line * t * t * 0.71
		var tip := target + line
		var bend := 36.0 * sin(3.6 * ray + beat)
		hero.glow(at.lerp(tip, 0.58), Vector2(93, 89), Color(RED, 0.53 * fade))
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
		_arc(layer, elbow + edge * 7, fist + edge * 6, 5 * side, 26 * elapsed * side, 3.2 * power, fade, true)
	Paint._paint(layer, 8, fist, Vector2(95, 89) * power, fade * 0.74, (fist - elbow).angle())
