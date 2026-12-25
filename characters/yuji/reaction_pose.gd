extends RefCounted

const Rig := preload("res://characters/yuji/locomotion.gd")
enum Kind { NONE, HIT, HEAVY }
const DURATIONS: Array[float] = [0.0, 0.30, 0.46]

var kind := Kind.NONE
var age := 0.0
var _source_side := 0.0
var _duration := 0.0

func clear() -> void:
	kind = Kind.NONE
	age = 0.0

func hit(source_x: float, heavy: bool, duration_scale := 1.0) -> void:
	kind = Kind.HEAVY if heavy else Kind.HIT
	_source_side = signf(source_x)
	age = 0.0
	_duration = DURATIONS[kind] * duration_scale

# Apply after locomotion. Never change movement, combat clocks or hit immunity.
func apply(rig: Rig, dt: float, facing: float) -> void:
	if kind == Kind.NONE:
		return
	age += dt
	if age >= _duration:
		clear()
		return
	var t := age / _duration
	var recoil := smoothstep(0.0, 0.17, t) * (1.0 - smoothstep(0.21, 0.75, t))
	var brace := smoothstep(0.10, 0.42, t) * (1.0 - smoothstep(0.46, 1.0, t))
	var side := -1.0 if _source_side * facing < 0 else 1.0
	var force := 1.35 if kind == Kind.HEAVY else 1.0
	_bend(rig, Vector2(-9 * side * recoil, 12 * brace) * force,
		(-0.40 * side * recoil + 0.23 * brace) * force, -0.14 * side * recoil, 0.26 * brace)
	rig.blend_arm(rig.arms[0], -0.72, -2.70, recoil)
	rig.blend_arm(rig.arms[1], 0.05, -2.38, maxf(brace, recoil))
	if rig.skin_mode == Rig.Appearance.PAINTED and rig.run_weight == 0.0:
		rig.paint(rig.painting.GUARD if maxf(brace, recoil) > 0.2 else rig.painting.STANCE,
			Vector2(-9 * side * recoil * force, 0))

func _bend(rig: Rig, offset: Vector2, lean: float, nod: float, heel: float) -> void:
	rig.spine.rotation += lean
	rig.head.rotation += nod
	# Keep the current stride at speed. Blend the crouch in as the feet settle.
	var planted := 1.0 - smoothstep(0.0, 1.0, rig.run_weight)
	if planted == 0.0:
		return
	rig.hips.position += offset * planted
	var toe := rig.PROFILE.toe_tip()
	for leg in rig.legs:
		var angle := leg.upper.rotation + leg.lower.rotation + leg.end.rotation
		var lift := heel * planted if leg == rig.legs[1] and not leg.planted else 0.0
		var ankle := leg.ankle + toe.rotated(angle) - toe.rotated(angle + lift)
		leg.follow_shin = 0.0
		rig.pose_leg(leg, ankle, angle + lift)
