extends "res://characters/enemies/forest_curse.gd"

const SKINS := [&"sukuna", &"todo", &"hanami", &"toji"]
const CUT_LENGTH := 510.0
const CUT_HALF_WIDTH := 62.0
const CUT_DAMAGE := 36
const CUT_TINT := Color("ff5269")
const RUN_WIDTH := 410.0
const RUN_DEPTH := 145.0
const RUN_SPEED := 420.0
var opponent: StringName
var _route_angle := 0.0

func customize(spawn: Spawn, health: int, damage_scale: float) -> void:
	opponent = spawn.skin
	if opponent == &"sukuna": boss_meter_y = -300.0
	super(spawn, health, damage_scale)

func reset() -> void:
	super()
	_route_angle = 0.0

func patrol(dt: float) -> void:
	if opponent != &"sukuna":
		super(dt)
		return
	if hp <= 0 or charging > 0 or recovery > 0 or windup > 0 or attack_time > 0 or boss_domain.running: return
	moving = false
	# A figure eight crosses the middle twice. Keep the next waypoint while fighting.
	var offset := position - home
	var goal := _route_point()
	if ((goal - offset) / field.projection).length() < 24.0:
		_route_angle = fposmod(_route_angle + TAU / 48.0, TAU)
		goal = _route_point()
	_walk_to(dt, home + goal, RUN_SPEED)

func _route_point() -> Vector2:
	return Vector2(RUN_WIDTH * sin(_route_angle), RUN_DEPTH * sin(2.0 * _route_angle)) * field.projection

func cast_reach() -> float:
	return CUT_LENGTH if opponent == &"sukuna" else super()

func cast_mark(victim: Vector2) -> Vector2:
	if opponent != &"sukuna": return super(victim)
	var axis := ((victim - position) / field.projection).normalized()
	if axis.is_zero_approx(): axis = Vector2(-facing, 0)
	return position + axis * CUT_LENGTH * field.projection

func cast_damage_at(point: Vector2) -> int:
	if opponent != &"sukuna": return super(point)
	var axis := ((mark - position) / field.projection).normalized()
	var offset := (point - position) / field.projection
	var forward := offset.dot(axis)
	var lateral := absf(offset.cross(axis))
	return CUT_DAMAGE if forward >= 0.0 and forward <= CUT_LENGTH and lateral <= CUT_HALF_WIDTH else 0

func needs_boss_target() -> bool:
	if opponent == &"sukuna" and charging > 0.0: return false
	return super()

func lock_target(spirit: Summon) -> void:
	# The signaled path stays fixed through the windup, even if the target changes.
	if opponent == &"sukuna" and charging > 0.0: return
	super(spirit)

func _on_visibility_changed() -> void:
	super()
	if visible or opponent != &"sukuna" or (charging <= 0.0 and recovery <= 0.0): return
	charging = 0.0
	recovery = 0.0
	_redraw_cast()

func draw_slam() -> void:
	if opponent != &"sukuna" or (charging <= 0.0 and recovery <= 0.0):
		super()
		return
	if hp <= 0: return
	var end := mark - position
	var normal := (end / field.projection).normalized().orthogonal() * CUT_HALF_WIDTH * field.projection
	var phase := attack_phase()
	var strength := lerpf(0.48, 1.0, phase) if charging > 0.0 else 1.0 - smoothstep(1.0, 2.0, phase)
	ground_fx.draw_colored_polygon([normal, end + normal, end - normal, -normal], Color(CUT_TINT, 0.22 * strength))
	ground_fx.draw_line(normal, end + normal, Color(CUT_TINT, strength), 3.0, true)
	ground_fx.draw_line(-normal, end - normal, Color(CUT_TINT, strength), 3.0, true)
	if charging > 0.0:
		Effects.draw_aim(ground_fx, Vector2.ZERO, end, phase, CUT_TINT)

func _paint_cast(canvas: BossFX) -> void:
	if opponent != &"sukuna" or (boss_domain and boss_domain.running):
		super(canvas)
		return
	if hp <= 0 or recovery <= 0.0: return
	var phase := attack_phase() - 1.0
	var alpha := 1.0 - smoothstep(0.0, 0.72, phase)
	var end := mark - position
	var axis := end.normalized()
	var start := layers.transform * layers.active.fist(layers.pose, 0)
	var tip := end + Vector2(0, -76)
	canvas.streak(start - axis * 18.0, tip, -22.0, 35.0, CUT_TINT, alpha)
	canvas.streak(start + Vector2(0, 19), tip + Vector2(0, 19), 15.0, 15.0, CUT_TINT, alpha)

func contains_point(point: Vector2) -> bool:
	return hp > 0 and Rect2(position - Vector2(92, 293), Vector2(184, 300)).has_point(point)

func _draw() -> void:
	super()
	if hp > 0 and boss_domain and boss_domain.running:
		draw_name(field.font, boss_meter_y - 58.0, BossFX.DOMAIN_TITLES[opponent], field.minimap_bounds.call())
