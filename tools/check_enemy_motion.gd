extends "res://check_campus.gd"

const Motion := preload("res://characters/enemies/enemy_motion.gd")
const Target := preload("res://world/combat/combat_target.gd")
const ATLAS := preload("res://world/zones/eishu/eishu_atlas.tres")

func run() -> void:
	check_stride_frames()
	for style: int in Motion.Gait.values():
		for hz: int in [30, 60, 120]:
			_breath(style, hz)
			_recoil(style, hz, false)
			_recoil(style, hz, true)
	print("OK: two breaths in 1.35 seconds, recoil follows damage, feet and target remain stationary at 30/60/120 Hz")
	quit()

func _breath(style: int, hz: int) -> void:
	var motion := Motion.new(style)
	var count := 0
	var previous := 0.0
	var dt := 1.0 / hz
	for i in range(1, ceili(2 * Motion.BREATH_SECONDS * hz) + 1):
		motion.advance(dt, 0, i * dt, 0, false, 0, 1)
		var y := motion.offset.y
		if previous < 0.0 and y >= 0.0: count += 1
		assert(absf(y - previous) < 1.0 and absf(y) < 2.51)
		previous = y
	assert(count == 4)

func _sample(motion: Motion, actor: Target) -> PackedVector2Array:
	motion.draw_pose(actor, ATLAS.texture, ATLAS.frame_rects[3], ATLAS.frame_destination(3, Vector2.ZERO), Color.WHITE)
	return motion._points.duplicate()

func _recoil(style: int, hz: int, boss: bool) -> void:
	var motion := Motion.new(style)
	var actor := Target.new()
	actor.hp = 100
	actor.boss = boss
	actor.position = Vector2(200, 450)
	var rest := _sample(motion, actor)
	actor.take_hit(3)
	var peak := 0.0
	for i in range(ceili(0.12 * hz) + 1):
		var points := _sample(motion, actor)
		assert(actor.position == Vector2(200, 450) and actor.hp == 97)
		for column in Motion.ROW:
			var sole := Motion.ROW * Motion.CELLS + column
			assert(rest[sole].is_equal_approx(points[sole]))
		peak = maxf(peak, points[0].x - rest[0].x)
		if i == 0: assert(points[0].y < rest[0].y)
		actor.tick(1.0 / hz, 0)
	assert(peak > 3.0 and (peak < 6.0 if boss else peak > 14.0))
	assert(_sample(motion, actor) == rest)
	actor.free()
