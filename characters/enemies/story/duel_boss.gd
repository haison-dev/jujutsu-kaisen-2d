extends "res://characters/enemies/forest_curse.gd"

const SKINS := [&"sukuna", &"todo", &"hanami", &"toji"]
const ROOTS := preload("res://characters/enemies/skins/roots.tres")
var opponent: StringName

func customize(spawn: Spawn, health: int, damage_scale: float) -> void:
	opponent = spawn.skin
	# Leave room for the minimap at the east edge of the crossing.
	if opponent == &"sukuna": boss_meter_y = -300.0
	super(spawn, health, damage_scale)

func contains_point(point: Vector2) -> bool:
	return hp > 0 and Rect2(position - Vector2(92, 293), Vector2(184, 300)).has_point(point)

# The short lunge is visual. Collision and damage stay on the original mark.
func draw_frame(id: int, tint: Color) -> void:
	if (charging > 0 or recovery > 0) and opponent in [&"todo", &"toji"]:
		var phase := attack_phase()
		var weight := smoothstep(0.80, 1.0, phase) * (1.0 - smoothstep(1.22, 1.68, phase))
		var reach := 197.0 if opponent == &"todo" else 212.0
		var dx := clampf((position.x - mark.x) * facing - reach, 0, 94)
		var offset := Vector2((motion.offset.x - dx * weight) * facing, motion.offset.y)
		draw_set_transform(offset, 0, Vector2(facing, 1))
	super(id, tint)

func draw_slam() -> void:
	if hp <= 0: return
	if charging > 0:
		var progress := 1.0 - charging / TIMING.slam_charge_duration
		ground_fx.draw_set_transform(mark - position, 0, field.projection)
		ground_fx.draw_circle(Vector2.ZERO, SLAM_RADIUS, Color(0.63, 0.025, 0.06, 0.16 + progress * 0.18))
		ground_fx.draw_arc(Vector2.ZERO, SLAM_RADIUS, 0, TAU, 64, Color("ff6655"), 4, true)
		ground_fx.draw_arc(Vector2.ZERO, SLAM_RADIUS, -PI / 2, TAU * progress - PI / 2, 64, Color("ffecac"), 5, true)
		ground_fx.draw_set_transform(Vector2.ZERO)
		return
	if recovery <= 0: return
	var t := 1.0 - recovery / TIMING.slam_recovery_duration
	match opponent:
		&"hanami": _roots(t)
		&"toji": _blade(t)
		&"sukuna": _cuts(t)
		_: _punch(t)

func _punch(t: float) -> void:
	var fade := 1.0 - smoothstep(0.15, 0.74, t)
	var hit := mark - position - Vector2(0, 146)
	ground_fx.draw_set_transform(hit)
	for i in 12:
		var ray := Vector2.from_angle(i * TAU / 12.0 + 0.17)
		var length := (119 if i % 2 == 0 else 75) * (0.7 + sqrt(t))
		var base := ray * length * t
		var side := ray.orthogonal() * 12 * fade
		if fade > 0.0:
			ground_fx.draw_colored_polygon(PackedVector2Array([base - side, ray * length, base + side]), Color(1.0, 0.8, 0.38, fade))
			ground_fx.draw_line(base, ray * length * 0.9, Color(1.0, 1.0, 0.95, fade), 4, true)
	ground_fx.draw_set_transform(Vector2.ZERO)

func _roots(t: float) -> void:
	var alpha := 1.0 - smoothstep(0.55, 1.0, t)
	ground_fx.draw_set_transform(mark - position, 0, field.projection)
	ground_fx.draw_circle(Vector2.ZERO, SLAM_RADIUS, Color(0.14, 0.09, 0.03, 0.55 * alpha))
	ground_fx.draw_set_transform(mark - position)
	for i in 3:
		var at := Vector2((i - 1) * 96, -18 if i == 1 else 13)
		var rect := ROOTS.frame_destination(0, at, 1.0 if i == 1 else 0.68)
		rect.position.y += (at.y - rect.position.y) * (1.0 - smoothstep(0, 0.28, t + 0.1))
		var clip := clampf((at.y - rect.position.y + 12) / rect.size.y, 0, 1)
		var source := Rect2(ROOTS.frame_rects[0])
		rect.size.y *= clip
		source.size.y *= clip
		ground_fx.draw_texture_rect_region(ROOTS.texture, rect, source, Color(Color.WHITE, alpha))
	ground_fx.draw_set_transform(Vector2.ZERO)

func _blade(t: float) -> void:
	var alpha := 1.0 - smoothstep(0.22, 0.85, t)
	ground_fx.draw_set_transform(mark - position - Vector2(0, 106), -0.37 * facing, Vector2(facing, 1))
	var start := Vector2(169, 18)
	var end := Vector2(-177, -45)
	var previous := start
	for i in range(1, 29):
		var u := i / 28.0 * smoothstep(0.0, 0.21, t + 0.12)
		var edge := start.bezier_interpolate(Vector2(102, -91), Vector2(-135, -73), end, u)
		var width := 1.0 + 17.0 * sin(u * PI) * alpha
		ground_fx.draw_line(previous, edge, Color(0.29, 0.55, 0.98, alpha * 0.74), width * 1.55, true)
		ground_fx.draw_line(previous, edge, Color(0.94, 1.0, 1.0, alpha), width * 0.58, true)
		previous = edge
	ground_fx.draw_set_transform(Vector2.ZERO)

# The cut crosses the marked area on the same beat as the ground hit.
func _cuts(t: float) -> void:
	var alpha := 1.0 - smoothstep(0.18, 0.92, t)
	ground_fx.draw_set_transform(mark - position, 0.0, field.projection)
	ground_fx.draw_circle(Vector2.ZERO, SLAM_RADIUS, Color(0.30, 0.01, 0.06, 0.40 * alpha))
	for i in 5:
		var angle := -0.67 if i < 3 else 0.92
		var offset := (i - 1.0 if i < 3 else i - 3.5) * SLAM_RADIUS * 0.5
		var length := sqrt(SLAM_RADIUS * SLAM_RADIUS - offset * offset)
		var a := Vector2(-length, offset).rotated(angle)
		var b := Vector2(length, offset).rotated(angle)
		var edge := a.lerp(b, smoothstep(0.0, 0.08, t + 0.07 - i * 0.025))
		ground_fx.draw_line(a, edge, Color(0.18, 0, 0.05, alpha), 18 * alpha + 1, true)
		ground_fx.draw_line(a, edge, Color(1.0, 0.05, 0.2, alpha), 10 * alpha + 1, true)
		ground_fx.draw_line(a, edge, Color(1.0, 0.94, 0.87, alpha), 4 * alpha + 1, true)
	ground_fx.draw_set_transform(Vector2.ZERO)
