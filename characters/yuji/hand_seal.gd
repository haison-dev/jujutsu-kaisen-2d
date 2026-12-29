extends RefCounted

# Staged hand sign. Keep both boots in the original idle painting.
const Figure := preload("res://characters/yuji/figure.gd")
const Stand := Figure.Stand
const Pieces := Figure.Pieces

static func weight(seconds: float) -> float:
	return smoothstep(0.0, 0.18, seconds) * (1.0 - smoothstep(0.98, 1.20, seconds))

static func apply(rig: Figure, seconds: float, clock: float) -> void:
	var pose := Stand.pose("yuji", clock)
	var toward := weight(seconds)
	var brace := toward * (0.75 + 0.25 * smoothstep(0.30, 0.91, seconds))
	pose.shift(Vector2(-9, 49) * brace, -0.034 * brace)
	pose.head += 0.097 * toward
	pose.bounce = -0.6 * toward
	var data := Stand.of("yuji")
	for arm in 2:
		pose.shoulder[arm] += Vector2(-64 if arm == 0 else 61, 5) * toward
		var knuckle := Vector2(205 if arm == 0 else 173, pose.collar.y + 134 - 25 * brace)
		var delta := knuckle - pose.shoulder[arm]
		var reach := delta.length()
		var upper: float = data.shoulder[arm].distance_to(data.elbow[arm]) * data.arm[arm] * data.scale
		var lower: float = (data.elbow[arm].distance_to(data.wrist[arm]) * data.arm[arm] + 75.0 * data.fist[arm]) * data.scale
		var fold := acos(clampf((upper * upper + reach * reach - lower * lower) / (2 * upper * reach), -1, 1))
		var angle := Pieces.down(delta) - fold
		var elbow := Vector2(sin(angle), cos(angle)) * upper
		var wrist := Pieces.down(delta - elbow)
		pose.upper[arm] = lerpf(pose.upper[arm], angle, toward)
		pose.lower[arm] = lerpf(pose.lower[arm], wrist, toward)
		pose.wrist[arm] = -0.10 * toward
	rig.display(pose, "stand")

# Extend two fingers above the existing fists. The small bands follow the
# overlap as the lower fingers interlock. Only these highlights cover the actor.
static func sign_at(layer: Node2D, center: Vector2, facing: float, seconds: float) -> void:
	var fade := smoothstep(0.87, 1.0, weight(seconds))
	if fade <= 0.0: return
	layer.draw_set_transform(center, 0, Vector2(facing, 1.0))
	var ink := Color("341526", fade)
	var shade := Color("c87858", fade)
	var skin := Color("f4b785", fade)
	var light := Color("ffe1ac", fade)
	for i: int in [1, -1]:
		var base := Vector2(3.5 * i, -2)
		var tip := Vector2(2.5 * i + 1, -19)
		layer.draw_line(base, tip, ink, 6.0, true)
		layer.draw_circle(tip, 3.0, ink)
		layer.draw_line(base, tip, shade if i > 0 else skin, 4.1, true)
		layer.draw_circle(tip, 1.9, skin)
		layer.draw_line(base.lerp(tip, 0.33), tip, light, 1.5, true)
	for i in 3:
		var y := -3.0 + 4 * i
		var start := Vector2(-6, y)
		var end := Vector2(6, y - 2)
		layer.draw_line(start, end, ink, 4.4, true)
		layer.draw_line(start, end, skin, 3, true)
		layer.draw_line(start, start.lerp(end, 0.45), light, 1.1, true)
	layer.draw_set_transform(Vector2.ZERO)
