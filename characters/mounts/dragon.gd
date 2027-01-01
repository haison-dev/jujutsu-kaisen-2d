extends RefCounted

const ART := preload("res://characters/mounts/parts.tres")
const FLOOR := 227.0
const STRIDE := 152.0
const PLANTED := 0.28
# The far foot is tucked above the belly line. The near boot sits in a gold stirrup.
const STIRRUPS: Array[Vector2] = [Vector2(156, 169), Vector2(156, 183)]
# Lower outline, shoulder, wrist and phase in the four-beat walk, in carriage coordinates.
const PAWS: Dictionary[StringName, Vector4] = {
	&"dragon_hind": Vector4(224, 149, 197, 0.0),
	&"dragon_fore": Vector4(227, 151, 199, 0.75),
	&"dragon_far_hind": Vector4(217, 170, 198, 0.5),
	&"dragon_far_fore": Vector4(224, 161, 197, 0.25),
}
var distance := 0.0
var effort := 0.0
var rise := 0.0

func step(travel: float, speed: float) -> void:
	distance = fposmod(distance + travel, STRIDE)
	effort = speed
	rise = 1.6 * effort * sin(TAU * distance / STRIDE) ** 2

func paw_offset(key: StringName) -> Vector2:
	var leg: Vector4 = PAWS[key]
	var phase := fposmod(distance / STRIDE + leg.w, 1.0)
	var swing := clampf((phase - PLANTED) / (1.0 - PLANTED), 0.0, 1.0)
	# Move backwards exactly as far as the body advances while the sole is planted.
	var dx := STRIDE * (PLANTED * 0.5 - phase + smoothstep(0.0, 1.0, swing))
	var lift := 12.0 * sin(PI * swing) ** 2
	return Vector2(dx * effort, FLOOR - leg.x + rise - lift * effort)

func draw_leg(canvas: Node2D, key: StringName) -> void:
	var leg: Vector4 = PAWS[key]
	var delta := paw_offset(key)
	var region := ART.region(key)
	var start := Vector2(ART.boxes[key].position) * ART.zoom
	var left := start
	var y := start.y
	# Shear only the calf between the two joints. The shoulder stays under the
	# body and the claws keep their painted shape and angle throughout contact.
	for band in 5:
		var end_y := lerpf(leg.y, leg.z, band / 3.0) if band < 4 else start.y + region.size.y
		var next := Vector2(start.x, end_y) + delta * smoothstep(leg.y, leg.z, end_y)
		var source := Rect2(region.position + Vector2(0, y - start.y), Vector2(region.size.x, end_y - y))
		canvas.draw_set_transform_matrix(Transform2D(Vector2.RIGHT, (next - left) / source.size.y, left))
		canvas.draw_texture_rect_region(ART.texture, Rect2(Vector2.ZERO, source.size), source)
		left = next
		y = end_y
