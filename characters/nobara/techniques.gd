extends "res://characters/nobara/crystals.gd"

const Motion := preload("res://characters/nobara/motion.gd")
const Crystals := preload("res://characters/nobara/crystals.gd")
const SHOCK := 5
const CHEST := Vector2(0, -88)

class Cast:
	var at: Vector2
	var feet: Vector2
	var face: float
	var radius: float
	var beat := -1
	var contact := 0.0
	var points: Array[Vector2] = []
	var swing := PackedVector2Array()
	var tip: Vector2

var motion: Motion
var casts: Dictionary[int, Cast] = {}
var rear := Crystals.new()

func attach(actor: Motion) -> void:
	motion = actor
	rear.z_index = -3
	rear.draw.connect(_below)
	add_child(rear)
	var combat := motion.game.combat
	combat.skill_started.connect(_begin)
	combat.skill_struck.connect(_hit)
	combat.skill_ended.connect(_end)

func clear() -> void:
	if casts.is_empty(): return
	casts.clear()
	tick()

func tick() -> void:
	visible = not casts.is_empty() and not motion.game.hero.is_respawning()
	if not visible: return
	rear.queue_redraw()
	queue_redraw()

func _begin(slot: int, at: Vector2, radius: float) -> void:
	if slot != SHOCK: return
	var cast := Cast.new()
	cast.at = at
	cast.radius = radius
	cast.feet = motion.game.hero.position
	cast.face = motion.game.arts.facing
	var row := motion.course.actions[slot + 2]
	for i in 17:
		cast.swing.append(motion.hammer_head(lerpf(row.launch, row.impact, i / 16.0)))
	casts[slot] = cast
	tick()

func _hit(slot: int, beat: int, at: Vector2, radius: float, points: Array[Vector2]) -> void:
	if not casts.has(slot): return
	var cast := casts[slot]
	cast.beat = beat
	cast.at = at
	cast.radius = radius
	cast.points.assign(points)
	cast.contact = motion.game.clock
	cast.face = motion.game.arts.facing
	cast.tip = motion.game.hero.position + cast.swing[-1] * Vector2(cast.face, 1)
	tick()

func _end(slot: int) -> void:
	if casts.erase(slot): tick()

func _below() -> void:
	if not casts.has(SHOCK): return
	var cast := casts[SHOCK]
	if cast.beat < 0:
		var t: float = motion.game.arts.elapsed / motion.course.actions[SHOCK + 2].impact
		rear.crown(cast.feet, 0.45 * t, 331, PLUM, PINK)
	else:
		var t := (motion.game.clock - cast.contact) / 0.40
		rear.shock(cast.at, cast.radius, motion.game.PROJECT, t)
		rear.crown(cast.tip, t, 362, BLUE, ICE)

func _arc(cast: Cast, slot: int, edge: Color, core: Color) -> void:
	var row := motion.course.actions[slot + 2]
	var u := inverse_lerp(row.launch, row.impact, motion.game.arts.elapsed)
	if u < 0.0: return
	var fade := 1.0 - smoothstep(1.0, 1.94, u)
	if fade <= 0.0: return
	# Only the descent is in front of the face.
	var last := mini(floori(u * 16), 16)
	if last < 9: return
	var path := cast.swing.slice(maxi(9, last - 6), last + 1)
	draw_set_transform(motion.game.hero.position, 0, Vector2(motion.game.arts.facing, 1))
	if path.size() >= 2: trace(path, edge, core, 18 * fade + 1, 0.88 * fade)
	glint(path[-1], 38 * fade, core, fade, u)

func _draw() -> void:
	if not casts.has(SHOCK): return
	var cast := casts[SHOCK]
	_arc(cast, SHOCK, PINK, LIGHT)
	if cast.beat < 0: return
	var t := (motion.game.clock - cast.contact) / 0.40
	if t >= 1.0: return
	var fade := 1.0 - t
	draw_set_transform(cast.tip, 0)
	glint(ZERO, 82 * fade, ICE, fade, t * 2.0)
	debris(t, 21, 151, PINK, 0.8)
	for point in cast.points:
		draw_set_transform(point + CHEST, 0)
		var axis := (point - cast.at).normalized()
		if axis.is_zero_approx(): axis = Vector2.DOWN
		nail(axis * t * 72, -axis, 1.14, ICE, fade)
		glint(ZERO, 52 * fade, PINK, fade, t)
