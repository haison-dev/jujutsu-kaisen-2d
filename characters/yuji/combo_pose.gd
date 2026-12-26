extends RefCounted

const Rig := preload("res://characters/yuji/locomotion.gd")

# The combat clock drives this clip. Only the bones move, never the actor.
static func apply(rig: Rig, action: int, clock: float, dt: float, elapsed: float, impact: float, duration: float) -> void:
	var strike := clampf(elapsed / impact, 0.0, 1.0)
	var release := clampf((elapsed - impact) / (duration - impact), 0.0, 1.0)
	# Rebuild from the current guard each tick so rotations never accumulate.
	rig.idle(clock, dt * 2.5)
	match action:
		0: _jab(rig, strike, release)
		1: _cross(rig, strike, release)
		2: _uppercut(rig, strike, release)

static func _jab(rig: Rig, strike: float, release: float) -> void:
	var load_up := smoothstep(0.0, 0.36, strike)
	var shift := smoothstep(0.25, 0.94, strike)
	var drive := smoothstep(0.32, 1.0, strike)
	var extend := smoothstep(0.48, 1.0, strike)
	var settle := 1.0 - smoothstep(0.13, 0.97, release)
	var pull := 1.0 - smoothstep(0.16, 0.80, release)

	var stance := load_up * settle
	_stance(rig, Vector2(-9, -79).lerp(Vector2(7, -78), shift),
		lerpf(0.04, 0.39, drive), lerpf(-0.03, -0.29, drive), 0.34 * shift * settle, stance)

	# Drive the shoulder first and keep the other hand at the chin.
	var lead := rig.arms[0]
	var guard := rig.arms[1]
	lead.upper.position.x -= 3.5 * (1.0 - drive) * stance
	guard.upper.position.x += (4.0 - 6.0 * drive) * stance
	rig.blend_arm(lead, lerpf(-0.16, -1.51, drive), lerpf(-2.30, -1.65, extend), load_up * pull)
	rig.blend_arm(guard, 0.21, -2.42, stance)

static func _cross(rig: Rig, strike: float, release: float) -> void:
	# Push off the rear foot before the shoulder turns through the center line.
	var load_up := smoothstep(0.0, 0.36, strike)
	var push := smoothstep(0.24, 0.91, strike)
	var turn := smoothstep(0.34, 1.0, strike)
	var extend := smoothstep(0.50, 1.0, strike)
	var settle := 1.0 - smoothstep(0.12, 0.97, release)
	var stance := load_up * settle
	var reach := load_up * (1.0 - smoothstep(0.13, 0.81, release))
	_stance(rig, Vector2(-11, -75).lerp(Vector2(13, -77), push),
		lerpf(0.07, 0.51, turn), lerpf(0.0, -0.40, turn), 0.58 * push * settle, stance)
	var rear := rig.arms[1]
	var guard := rig.arms[0]
	rear.upper.position.x += lerpf(-3.0, 23.0, turn) * stance
	guard.upper.position.x -= 9.0 * turn * stance
	rig.blend_arm(rear, lerpf(0.83, -1.51, turn), lerpf(-1.86, -1.65, extend), reach)
	rig.blend_arm(guard, -0.26, -2.56, stance)

static func _uppercut(rig: Rig, strike: float, release: float) -> void:
	# The fist is still travelling upward at impact. Finish the arc before recovery.
	var dip := smoothstep(0.0, 0.43, strike)
	var rise := smoothstep(0.34, 1.23, strike + release)
	var swing := smoothstep(0.51, 1.30, strike + release)
	var curl := smoothstep(0.68, 1.31, strike + release)
	var settle := 1.0 - smoothstep(0.29, 0.98, release)
	var stance := dip * settle
	var hip := Vector2(-7, -69).lerp(Vector2(12, -87), rise)
	_stance(rig, hip, lerpf(0.40, 0.15, rise), lerpf(-0.25, -0.22, rise),
		0.64 * rise * settle, stance)
	var lead := rig.arms[0]
	var guard := rig.arms[1]
	var finish := smoothstep(0.0, 0.24, release) * (1.0 - smoothstep(0.36, 0.82, release))
	lead.upper.position += Vector2(lerpf(-5.0, 3.0, swing) * stance + 4.0 * finish, -5.0 * finish)
	guard.upper.position.x += 3.0 * stance
	rig.blend_arm(lead, lerpf(-0.30, -1.81, swing) - 0.45 * finish, lerpf(-1.86, -3.02, curl),
		dip * (1.0 - smoothstep(0.32, 0.89, release)))
	rig.blend_arm(guard, 0.27, -2.43, stance)

static func _stance(rig: Rig, hip: Vector2, lean: float, head: float, heel: float, weight: float) -> void:
	rig.hips.position = rig.hips.position.lerp(hip, weight)
	rig.spine.rotation = lerpf(rig.spine.rotation, lean, weight)
	rig.head.rotation = lerpf(rig.head.rotation, head, weight)
	for leg in rig.legs:
		if rig.run_weight > 0.0:
			# Preserve the foot target while the previous stride settles.
			var angle := leg.upper.rotation + leg.lower.rotation + leg.end.rotation
			leg.follow_shin = 0.0
			rig.pose_leg(leg, leg.ankle, angle)
		else:
			var tilt := heel if leg == rig.legs[1] else 0.0
			var toe := rig.PROFILE.toe_tip()
			rig.pose_leg(leg, leg.ankle + toe - toe.rotated(tilt), tilt)
