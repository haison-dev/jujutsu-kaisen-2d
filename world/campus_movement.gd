extends RefCounted

const Hero := preload("res://characters/yuji/yuji.gd")

const SPEED := 450.0
const HERO_SCALE := 0.98

var destination := Vector2.INF
var direction := Vector2.RIGHT
var facing := 1.0

var _projection: Vector2
var _yard: Rect2
var _npcs: Array[Vector2]

func _init(projection: Vector2, yard: Rect2, npcs: Array[Vector2]) -> void:
	_projection = projection
	_yard = yard
	_npcs = npcs

func input_axis() -> Vector2:
	var x := int(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))-int(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
	var y := int(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))-int(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))
	return Vector2(x, y).normalized()

func constrain(point: Vector2) -> Vector2:
	var bounded := point.clamp(_yard.position, _yard.end)
	# Keep the lower corners clear of waterside rocks, shrubs and lanterns.
	var edge := minf(bounded.x-_yard.position.x, _yard.end.x-bounded.x)
	bounded.y = minf(bounded.y, _yard.end.y-136*(1-smoothstep(90,580,edge)))
	return bounded

func face_npc(hero: Hero, at: Vector2) -> void:
	facing = 1.0 if hero.position.x < at.x else -1.0
	direction = Vector2(facing, 0)
	hero.scale.x = facing*HERO_SCALE

func arrive(hero: Hero, gate: Vector2, in_campus: bool) -> void:
	direction = Vector2.LEFT if in_campus else Vector2.RIGHT
	facing = direction.x
	hero.position = gate+direction*260
	destination = Vector2.INF
	hero.heading = Vector2.RIGHT
	hero.scale = Vector2(facing, 1)*HERO_SCALE

func advance(dt: float, hero: Hero, old: Vector2, axis: Vector2, in_campus: bool, live_targets: Callable, preferred := -1, speed_bonus := 0) -> void:
	var stride := (SPEED + speed_bonus) * dt
	if hero.action==3 and hero.elapsed<hero.VANISH and hero.elapsed+dt>=hero.VANISH:
		direction = hero.blink_to_nearest(live_targets.call(), _projection, constrain, facing, preferred)
	elif hero.action<0:
		if axis!=Vector2.ZERO:
			hero.position += axis*_projection*stride
		elif destination.is_finite():
			var target := destination
			if in_campus:
				for npc in _npcs:
					if (old.x-npc.x)*(destination.x-npc.x) >= 0: continue
					var closest := Geometry2D.get_closest_point_to_segment(npc/_projection, old/_projection, target/_projection)
					if closest.distance_to(npc/_projection)<100:
						target = Vector2(old.x, npc.y+115)
			var gap := (target-old)/_projection
			if not gap.is_zero_approx():
				direction = gap.normalized()
			hero.position += gap.limit_length(stride)*_projection
			if target==destination and gap.length()<=stride:
				destination = Vector2.INF
	hero.position = constrain(hero.position)
	if in_campus:
		for npc in _npcs:
			var separation: Vector2 = (hero.position-npc)/_projection
			if separation.length()<97:
				hero.position = constrain(npc+(separation.normalized() if separation!=Vector2.ZERO else Vector2.DOWN)*97*_projection)
				destination = Vector2.INF
	if hero.position==old and destination.is_finite():
		destination = Vector2.INF
	if absf(direction.x)>0.01:
		facing = signf(direction.x)
	hero.scale = Vector2(facing, 1)*HERO_SCALE
	hero.heading = Vector2(direction.x*facing, direction.y)
	var travel: float = ((hero.position-old)/_projection).length()
	var axis_local: Vector2 = (hero.position - old) * Vector2(facing, 1) / travel if travel > 0 else Vector2.ZERO
	hero.pose(dt, travel, travel>0 and hero.action<0, axis_local)
