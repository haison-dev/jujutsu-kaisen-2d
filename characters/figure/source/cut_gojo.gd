extends "res://characters/figure/source/form_cut.gd"

# Recut the teacher in the first cell of the campus sheet. Both hands are in
# his pockets there, so use the project's articulated uniform sleeves in motion.
const DEST := "res://characters/figure/gojo_parts.png"
var packed := Image.create_empty(944, 432, false, Image.FORMAT_RGBA8)

func _init() -> void:
	src = load("res://characters/npcs/campus_npcs.png").get_image()
	_cut(Vector2i(8, 8), Vector2i(68, 44), [
		68,44,392,44,392,310,329,310,299,341,261,339,202,322,146,302,68,302])
	_cut(Vector2i(344, 8), Vector2i(123, 294), [
		137,304,183,301,208,319,246,329,286,336,312,324,337,326,315,366,342,384,
		323,429,318,463,323,482,321,514,331,532,323,551,306,566,289,572,
		259,572,236,567,223,558,188,533,149,465,143,369,150,350])
	_extend_jacket()
	_cut(Vector2i(574, 8), Vector2i(224, 520), [
		248,562,274,549,302,546,328,553,348,570,363,600,360,797,326,787,261,797,239,774,246,720,241,646])
	_cut(Vector2i(8, 320), Vector2i(252, 762), [
		262,796,303,781,345,780,418,827,418,868,252,868])
	pad(packed, Vector2(57, 353), Vector2(40, 29), Color("1a1123"))
	var uniform: Image = load("res://characters/figure/stand_parts.png").get_image()
	uniform.convert(Image.FORMAT_RGBA8)
	var sleeve := uniform.get_region(Rect2i(1740, 8, 92, 268))
	# The far sleeve in the uniform was painted only up to the ribs. Use
	# the complete sleeve on both sides, keeping the two distinct hands.
	pad(sleeve, Vector2(53, 37), Vector2(30, 30), Color("342040"))
	packed.blit_rect(sleeve, Rect2i(0, 0, 92, 268), Vector2i(833, 8))
	packed.blit_rect(sleeve, Rect2i(0, 0, 92, 202), Vector2i(728, 8))
	packed.blit_rect(uniform, Rect2i(1552, 218, 56, 66), Vector2i(729, 210))
	packed.fix_alpha_edges()
	quit(packed.save_png(DEST))

func _cut(at: Vector2i, corner: Vector2i, boundary: Array) -> void:
	var polygon := P(boundary)
	var end := corner
	for p in polygon: end = end.max(Vector2i(p))
	for y in range(corner.y, end.y):
		for x in range(corner.x, end.x):
			if not Geometry2D.is_point_in_polygon(Vector2(x + 0.5, y + 0.5), polygon): continue
			var pixel := Vector2i(x, y)
			packed.set_pixelv(at + pixel - corner, src.get_pixelv(pixel))

# Reproject the side of the jacket from the visible strip between pocket and
# zipper. A single curved seam replaces the elbow and the hand in the pocket.
func _extend_jacket() -> void:
	var origin := Vector2i(344, 8) - Vector2i(123, 294)
	pad(packed, Vector2(461, 58), Vector2(61, 33), Color("180f21"))
	var seam := P([154,350,153,358,142,368,137,379,137,389,144,402,151,414,
		158,443,160,462,165,476,161,486,161,496,166,506,165,517,161,526,162,542,
		166,549,181,554,209,556,230,563,254,571])
	for y in range(350, 571):
		var edge := 0.0
		for i in range(1, seam.size()):
			var a := seam[i - 1]
			var b := seam[i]
			if y < a.y or y >= b.y: continue
			edge = lerpf(a.x, b.x, inverse_lerp(a.y, b.y, y))
			break
		var left := 150 + 35 * smoothstep(355, 390, y) + 22 * smoothstep(475, 514, y)
		for x in range(126, 265):
			var at := origin + Vector2i(x, y)
			if x < edge:
				packed.set_pixelv(at, Color.TRANSPARENT)
				continue
			var across := 1.0 - inverse_lerp(edge, 265, x)
			var sx := x + maxf(0, left - edge) * across * across
			var fold := smoothstep(411, 453, y) * (1 - smoothstep(521, 555, y))
			var sy := y + fold * across * across * (9.0 * sin(0.088 * (y - 487)) + 4)
			var sample := src.get_pixel(roundi(sx), roundi(sy))
			var distance := _line(Vector2(x, y), seam)
			var shade := smoothstep(2, 9, distance)
			var side := smoothstep(0.39, 0.89, across) * smoothstep(385, 415, y)
			var fabric := sample.lerp(Color("271a33"), 0.72 * side)
			packed.set_pixelv(at, Color(fabric.darkened(0.81 - 0.81 * shade + 0.11 * across), minf(1, distance)))
