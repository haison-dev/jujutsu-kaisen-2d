extends RefCounted

const Figure := preload("res://characters/yuji/figure.gd")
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
func apply(rig: Figure, dt: float, facing: float) -> void:
	if kind == Kind.NONE: return
	age += dt
	if age >= _duration:
		clear()
		return
	var t := age / _duration
	var thrown := smoothstep(0.0, 0.17, t) * (1.0 - smoothstep(0.21, 0.75, t))
	var braced := smoothstep(0.10, 0.42, t) * (1.0 - smoothstep(0.46, 1.0, t))
	var side := -1.0 if _source_side * facing < 0 else 1.0
	var force := 1.45 if kind == Kind.HEAVY else 1.0
	var pose := rig.pose
	# Keep the stride at speed. Only the trunk gives way while the feet keep running.
	var standing := 1.0 - smoothstep(0.0, 1.0, rig.run_weight)
	var brace := Figure.Moves.brace(pose, force)
	var recoil := Figure.Moves.recoil(pose, force, side)
	pose.mix(brace, braced * standing)
	pose.mix(recoil, thrown * standing)
	if standing < 1.0:
		var bend := (0.10 * braced - 0.20 * side * thrown) * force * (1.0 - standing)
		pose.shift(Vector2.ZERO, bend)
		pose.head -= 0.5 * bend
	rig.display(pose, rig.look)
