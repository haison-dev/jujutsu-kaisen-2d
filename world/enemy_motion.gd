extends RefCounted

var frame := -1
var previous := -1
var blend := 1.0
var gait := 0.0
var offset := Vector2.ZERO
var lean := 0.0
var stretch := Vector2.ONE

func advance(dt: float, next: int, time: float, stride: float, walking: bool, drive: float, size: float) -> void:
	if next != frame:
		previous = frame
		frame = next
		blend = 1.0 if previous < 0 else 0.0
	blend = minf(1.0, blend + dt * 12.0)
	gait = move_toward(gait, float(walking), dt * 8.0)
	var phase := TAU * stride
	var lift := sin(phase) * sin(phase) * gait
	var breath := sin(time * 3.6) * (1.0 - gait)
	var weight := 1.0 - exp(-dt * 32.0)
	var target := Vector2(-drive * 23.0 + sin(phase * 2.0) * gait * 2.0, -lift * 8.0 + absf(drive) * 3.0)
	offset = offset.lerp(target * size, weight)
	lean = lerpf(lean, -0.075 * drive - 0.034 * gait + 0.02 * sin(phase) * gait, weight)
	var extension := 0.014 * breath + 0.036 * lift - 0.018 * absf(drive)
	stretch = Vector2(1.0 - extension * 0.55, 1.0 + extension)

func apply(node: Node2D, facing: int) -> void:
	node.draw_set_transform(Vector2(offset.x * facing, offset.y), lean * facing, stretch * Vector2(facing, 1))

func tint(color: Color, old: bool) -> Color:
	var alpha := 1.0 - smoothstep(0.25, 1.0, blend) if old else smoothstep(0.0, 0.75, blend)
	return Color(color, color.a * alpha)
