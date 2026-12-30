extends "res://characters/nobara/forest.gd"

const Motion := preload("res://characters/nobara/motion.gd")
const Forest := preload("res://characters/nobara/forest.gd")
const SHOCK := 5
const FLASH := 6
const FOREST := 7
const LINKED := 8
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
var rear := Forest.new()

func attach(actor: Motion) -> void:
	motion = actor
	# The rear row of enemies is at -1, with the camera looking down at the ground.
	rear.z_index = -4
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
	if slot not in [SHOCK, FLASH, FOREST, LINKED]: return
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
	if beat == 0:
		cast.face = motion.game.arts.facing
		cast.tip = motion.game.hero.position + cast.swing[-1] * Vector2(cast.face, 1)
	tick()

func _end(slot: int) -> void:
	if casts.erase(slot): tick()

func _below() -> void:
	if casts.has(FOREST): _field(casts[FOREST])
	if casts.has(LINKED): _weave(casts[LINKED])
	if casts.has(FLASH): _rush(casts[FLASH])
	if not casts.has(SHOCK): return
	var cast := casts[SHOCK]
	if cast.beat < 0:
		var t: float = motion.game.arts.elapsed / motion.course.actions[SHOCK + 2].impact
		rear.crown(cast.feet, 0.45 * t, 331, PLUM, PINK)
	else:
		var t := (motion.game.clock - cast.contact) / 0.40
		rear.shock(cast.at, cast.radius, motion.game.PROJECT, t)
		rear.hammer_wave(cast.tip, cast.at, t * 0.40)
		rear.crown(cast.tip, t, 362, BLUE, ICE)

func _field(cast: Cast) -> void:
	var game := motion.game
	if game.arts.action == FOREST + 2:
		var row := motion.course.actions[FOREST + 2]
		var u := inverse_lerp(row.launch, row.impact, game.arts.elapsed)
		if u > 0.0 and u < 1.85:
			var head := motion.hammer_head(game.arts.elapsed) if u < 1.0 else cast.swing[-1]
			rear.sweep(cast.feet, cast.face, cast.swing, u, head)
	if cast.beat < 0:
		var t: float = game.arts.elapsed / motion.course.actions[FOREST + 2].impact
		rear.crown(cast.feet, 0.79 * t, 323, PLUM, ICE)
		rear.plant(game.arts.aim, cast.radius, game.PROJECT, t)
	elif game.arts.has_forest():
		var age := game.clock - cast.contact
		var fade := smoothstep(0, 0.29, game.combat.lasting_left(FOREST))
		if cast.beat == 0: rear.hammer_wave(cast.tip, cast.at, age)
		rear.grove(cast.at, cast.radius, game.PROJECT, age, cast.beat, fade)

func _forest(cast: Cast) -> void:
	if cast.beat < 0:
		var row := motion.course.actions[FOREST + 2]
		var t := clampf(inverse_lerp(row.launch, row.impact, motion.game.arts.elapsed), 0, 1)
		draw_set_transform(cast.feet, 0, Vector2(cast.face, 1))
		if t > 0: glint(motion.hammer_head(motion.game.arts.elapsed), 39 * t, ICE, t, t * 2)
		return
	var t := (motion.game.clock - cast.contact) / 0.39
	if t >= 1.0: return
	if cast.beat == 0:
		draw_set_transform(cast.tip, 0)
		glint(ZERO, 52 * (1.0 - t), ICE, 1.0 - t, t)
		debris(t, 18, 118, SKY, t)
	for point in cast.points: puncture(point, t, cast.beat)

func _weave(cast: Cast) -> void:
	var game := motion.game
	if cast.beat < 0:
		var t := game.arts.elapsed / game.arts.impact_time()
		rear.crown(cast.feet, t * 0.55, 409, PINK, GOLD)
		if motion.fighter.look != "doll": return
		var mark := cast.feet + motion.doll_nail(game.arts.elapsed) * Vector2(game.arts.facing, 1)
		rear.draw_set_transform(mark, 0)
		rear.bands(124 - 87 * t, -t * TAU, PINK, t)
		rear.halo(ZERO, 143, PINK, 0.68 * t)
		return
	if cast.points.is_empty(): return
	var age := (game.clock - cast.contact) / 0.60
	if age >= 1.0: return
	rear.crown(cast.feet, age, 367, PLUM, PINK)
	for point in cast.points:
		rear.braid(cast.tip, point + CHEST, age, PINK, GOLD)
		rear.thorns(point + CHEST, age, PLUM, PINK)

func _linked(cast: Cast) -> void:
	_arc(cast, LINKED, PINK, LIGHT)
	if cast.beat < 0 or cast.points.is_empty(): return
	var t := (motion.game.clock - cast.contact) / 0.60
	if t >= 1.0: return
	var fade := 1.0 - t
	draw_set_transform(cast.tip, 0)
	glint(ZERO, 47 * fade, GOLD, fade, 0.36 - t)
	for point in cast.points:
		draw_set_transform(point + CHEST, -0.39)
		glint(ZERO, 46 * fade, PINK, fade, -t * 2)
		for side in [-1, 1]:
			var ray := Vector2(96 * side, -42) * (1.0 - fade ** 8)
			shard(ray * t, ray, 8 * fade, PINK, GOLD, fade)

func _rush(cast: Cast) -> void:
	var game := motion.game
	var row := motion.course.actions[FLASH + 2]
	var t := game.arts.elapsed
	var progress := clampf(inverse_lerp(game.arts.FLASH_FROM, row.impact, t), 0.0, 1.0)
	var age := (game.clock - cast.contact) / 0.49 if cast.beat >= 0 else 0.0
	var fade := 1.0 - smoothstep(0.0, 0.83, age)
	var to := game.hero.position if cast.beat < 0 else cast.tip - CHEST
	rear.draw_set_transform(cast.feet, 0.0)
	for i in 4:
		var height := Vector2.UP * (25 + 29 * i)
		rear.lightning(height, to - cast.feet + height * progress, 9.0, 0.68 * progress * fade, t * 19.0 + i)
	if cast.beat >= 0:
		if cast.points: rear.black_flash(cast.tip, cast.face, age)
	elif t > 0.22:
		var tip := game.hero.position + motion.hammer_head(t) * Vector2(game.arts.facing, 1)
		rear.draw_set_transform(tip, 0.0)
		rear.halo(ZERO, 109, FIRE, progress)
		for i in 7:
			var dir := Vector2.from_angle(i * TAU / 7.0 + 3.0 * progress)
			rear.lightning(dir * (148 - progress * 88), ZERO, 10, progress, 4 * i + 27 * t)

func _flash(cast: Cast) -> void:
	_arc(cast, FLASH, FIRE, INK)
	if cast.beat < 0 or cast.points.is_empty(): return
	var t := (motion.game.clock - cast.contact) / 0.49
	var fade := 1.0 - t
	if fade <= 0.0: return
	draw_set_transform(cast.tip, 0.0, Vector2(cast.face, 1))
	glint(ZERO, 58 * fade, FIRE, fade, PI * 0.25 + t)
	for i in 5:
		var ray := Vector2.from_angle(-1.1 + 0.54 * i)
		var end := ray * (50 + i * 19 + 75 * t)
		lightning(end * t, end, fade * 15 + 2, fade, i + 18 * t)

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
	var scale_dir := Vector2(motion.game.arts.facing, 1)
	var base := motion.game.hero.position if cast.beat < 0 else cast.tip - cast.swing[-1] * scale_dir
	draw_set_transform(base, 0, scale_dir)
	if path.size() >= 2: trace(path, edge, core, 18 * fade + 1, 0.88 * fade)
	glint(path[-1], 38 * fade, core, fade, u)

func _draw() -> void:
	if casts.has(FOREST): _forest(casts[FOREST])
	if casts.has(LINKED): _linked(casts[LINKED])
	if casts.has(FLASH): _flash(casts[FLASH])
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
