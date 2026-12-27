extends "res://tools/figure/cutter.gd"
# Joint coordinates are measured on a 376-unit square. The original art stays at full resolution.
var unit := 1.0
var fabric := Color("201c39")

func start(color: String) -> void:
	open("run.png")
	unit = w / 376.0
	fabric = Color(color)
	for y in h:
		for x in w:
			var c := src.get_pixel(x,y)
			var spill := c.g - maxf(c.r,c.b)
			if spill > 0.065:
				var opacity := 1.0 - smoothstep(0.065, 0.66, spill)
				src.set_pixel(x,y, Color(c.r, minf(c.g, maxf(c.r,c.b)), c.b, opacity))

# Fill behind the shoulder, pelvis, ankle and collar so a bent limb never exposes a seam.
func piece(id: String, outline: Array, joins := []) -> void:
	var shape := P(outline)
	for i in shape.size(): shape[i] *= unit
	var parts := [shape]
	for joint: Vector3 in joins:
		parts.append(_disc(Vector2(joint.x, joint.y) * unit, joint.z * unit))
	_save("run_" + id, parts, func(p: Vector2, c: Color):
		if Geometry2D.is_point_in_polygon(p, shape) and c.a > 0.0: return c
		for i in range(1, parts.size()):
			if Geometry2D.is_point_in_polygon(p, parts[i]): return fabric
		return Color.TRANSPARENT)
