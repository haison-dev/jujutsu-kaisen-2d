extends RefCounted

# Assemble one skinned polygon in skeleton rest space. UV contours are in idle.png.
# Draw the far limbs before the coat and the near sleeve over it.
const Guard := preload("res://characters/yuji/guard_skin.gd")
const SOURCE := preload("res://characters/yuji/idle.png")
const SHADE := Color("e0d9ed")
const INK := Color(0.26, 0.24, 0.32)
var _points := PackedVector2Array()
var _uv := PackedVector2Array()
var _colors := PackedColorArray()
var _faces: Array[PackedInt32Array] = []
var _bones: Array[Bone2D] = []
var _primary := PackedInt32Array()
var _secondary := PackedInt32Array()
var _blend := PackedFloat32Array()

func bind(skin: Polygon2D, rig: Skeleton2D, bones: Array[Bone2D]) -> Array[PackedInt32Array]:
	_bones = bones
	_arm(6, SHADE)
	var common := _faces.size()
	_leg(12, SHADE)
	_patch(0, Vector2(520, 782), Vector2(0.15, 0.15), 0.0, [
		371,699, 674,690, 710,764, 685,838, 580,871, 518,887,
		412,876, 340,834, 344,768, 361,738])
	_leg(9, Color.WHITE)
	var run: Array[PackedInt32Array] = _faces.duplicate()
	_faces.resize(common)
	_stance_leg(12, [
		700,526,683, 728,526,701, 742,526,754, 776,526,863, 807,526,910,
		841,526,933, 868,526,939, 890,526,945, 918,545,957, 946,601,958,
		980,653,968, 1010,678,980, 1050,687,983, 1080,712,985, 1110,734,991,
		1140,750,1003, 1160,752,1030, 1210,757,1124, 1309,757,1124])
	_stance_leg(9, [
		700,350,526, 728,349,526, 742,346,526, 776,325,526, 807,298,526,
		841,268,526, 868,234,526, 890,205,526, 918,190,526, 946,162,491,
		980,130,461, 1010,115,427, 1050,105,383, 1080,99,353, 1110,89,322,
		1140,72,300, 1160,65,291, 1210,47,279, 1309,47,279])
	var upper_start := _faces.size()
	_coat()
	_patch(2, Vector2(607, 392), Vector2.ONE * 0.151, 0.0, [
		422,0, 923,0, 922,321, 821,329, 788,359, 765,391, 755,412,
		730,417, 675,410, 640,408, 582,364, 519,299, 480,278,
		483,246, 422,238])
	_arm(3, Color.WHITE)
	skin.texture = SOURCE
	skin.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	skin.skeleton = skin.get_path_to(rig)
	skin.polygon = _points
	skin.uv = _uv
	skin.vertex_colors = _colors
	skin.polygons = _faces
	for i in bones.size():
		var weights := PackedFloat32Array()
		weights.resize(_points.size())
		for j in weights.size():
			if _primary[j] == i:
				weights[j] = 1.0 - _blend[j]
			elif _secondary[j] == i:
				weights[j] = _blend[j]
		skin.add_bone(rig.get_path_to(bones[i]), weights)
	run.append_array(_faces.slice(upper_start))
	return run

func _vertex(id: int, p: Vector2, uv: Vector2, tint: Color, blend := 0.0) -> void:
	_add_point(id, _bones[id].get_skeleton_rest() * p, uv, tint, blend, id - 1)

func _add_point(id: int, p: Vector2, uv: Vector2, tint: Color, blend: float, secondary: int) -> void:
	_points.append(p)
	_secondary.append(secondary)
	_uv.append(uv)
	_colors.append(tint)
	_primary.append(id)
	_blend.append(blend)

# Rigid details follow a single joint. The transparent margin preserves thin ink lines.
func _patch(id: int, pivot: Vector2, size: Vector2, angle: float, path: PackedFloat32Array, tint := Color.WHITE) -> void:
	var face := PackedInt32Array()
	for i in range(0, path.size(), 2):
		var pixel := Vector2(path[i], path[i + 1])
		face.append(_points.size())
		var waist := smoothstep(545.0, 742.0, pixel.y) if id == 1 else 0.0
		_vertex(id, ((pixel - pivot) * size).rotated(angle), pixel, tint, waist)
	_faces.append(face)

# Each row describes left/right fabric edges, height along the bone and two UVs.
# The cuff of each lower segment overlaps its parent and bends into the same joint.
func _fabric(id: int, tint: Color, rows: PackedFloat32Array, joint := false) -> void:
	for i in range(0, rows.size(), 7):
		var left := rows[i]
		var right := rows[i + 1]
		var y := rows[i + 2]
		var a := Vector2(rows[i + 3], rows[i + 4])
		var b := Vector2(rows[i + 5], rows[i + 6])
		var blend := 0.38 * (1.0 - smoothstep(-8.0, 15.0, y)) if joint else 0.0
		var start := _points.size()
		_vertex(id, Vector2(left - 1.0, y), a, tint * INK, blend)
		_vertex(id, Vector2(left, y), a, tint, blend)
		_vertex(id, Vector2(right, y), b, tint, blend)
		_vertex(id, Vector2(right + 1.0, y), b, tint * INK, blend)
		if i == 0:
			continue
		for j in range(start, start + 3):
			_faces.append(PackedInt32Array([j - 4, j - 3, j + 1, j]))

func _coat() -> void:
	_patch(1, Vector2(520, 782), Vector2(0.149, 0.143), -0.22, [
		346,403, 332,357, 366,309, 390,303, 405,245, 475,245, 547,299,
		658,405, 754,404, 766,380, 798,411, 766,455, 755,471, 729,531,
		700,595, 672,644, 669,685, 710,731, 611,757, 511,753, 355,714,
		348,677, 378,639, 360,597, 344,536])
	# A second fold under the raised shoulder closes the side of the uniform.
	_patch(1, Vector2(520, 782), Vector2(0.149, 0.143), -0.22, [
		662,531, 717,490, 746,473, 763,484, 748,548, 701,610, 669,668, 636,654])

func _arm(id: int, tint: Color) -> void:
	_fabric(id, tint, [
		-4,4,-12, 383,414, 436,408,
		-9,9,-9, 359,428, 448,438,
		-13,12,-3, 333,422, 450,469,
		-14,14,5, 327,434, 438,516,
		-13,12,15, 302,445, 393,533,
		-14,11,19, 275,445, 352,539,
		-12,11,26, 237,460, 329,544,
		-11,10,33, 202,498, 301,562,
		-6,6,39, 196,527, 251,555,
		-1,1,41, 207,536, 219,538])
	_fabric(id + 1, tint, [
		-3,3,-9, 226,504, 259,502,
		-9,8,-5, 192,511, 288,518,
		-11,10,1, 186,526, 307,537,
		-10,11,7, 187,545, 303,565,
		-11,10,16, 183,589, 288,609,
		-12,12,22, 174,620, 293,618,
		-11,12,27, 171,643, 292,636,
		-8,8,30, 186,661, 268,640], true)
	# Rotate the drawn wrist axis into the local +X direction of the fist bone.
	if id == 6:
		_patch(id + 2, Vector2(888, 610), Vector2.ONE * 0.143, 1.28, [
			854,553, 836,530, 839,471, 897,442, 984,461, 996,525,
			966,607, 905,629, 883,640, 862,618], Color("f8edef"))
		return
	_patch(id + 2, Vector2(232, 646), Vector2.ONE * 0.144, -1.15, [
		197,679, 206,653, 229,632, 263,630, 284,638, 327,649,
		347,683, 345,722, 313,750, 274,786, 202,780, 177,735, 185,689], tint)

# In a planted stance preserve the original trouser folds and both shoe
# silhouettes. Each horizontal row is (height, left edge, right edge) in UVs.
func _stance_leg(id: int, rows: PackedInt32Array) -> void:
	var front := id == 12
	var step := 16
	for row in range(0, rows.size(), 3):
		var y := rows[row]
		for column in step + 1:
			var x := lerpf(rows[row + 1], rows[row + 2], float(column) / step)
			var pixel := Vector2(x, y)
			var rest := (pixel - Guard.FOOT_ANCHOR) * Guard.SOURCE_SCALE
			var hip := 1.0 - smoothstep(731, 853, y)
			if y <= 890:
				hip = maxf(hip, 1.0 - smoothstep(0.0, 124.0, absf(x - 526.0)))
			var knee := smoothstep(826, 972, y + 0.46 * (x - 805)) if front else smoothstep(888, 1016, y - 0.45 * (x - 315))
			var ankle := smoothstep(1060, 1160, y)
			if hip > 0.0:
				_add_point(id, rest, pixel, Color.WHITE, hip, 0)
			elif ankle > 0.0:
				_add_point(id + 2, rest, pixel, Color.WHITE, 1.0 - ankle, id + 1)
			else:
				_add_point(id + 1, rest, pixel, Color.WHITE, 1.0 - knee, id)
			if row > 0 and column > 0:
				var p := _points.size() - 1
				_faces.append(PackedInt32Array([p - step - 2, p - step - 1, p, p - 1]))

func _leg(id: int, tint: Color) -> void:
	_fabric(id, tint, [
		-7,7,-14, 396,737, 498,756,
		-15,16,-9, 377,745, 553,781,
		-18,18,0, 359,763, 574,807,
		-19,19,9, 354,785, 543,854,
		-18,18,21, 331,817, 494,900,
		-20,16,29, 300,877, 451,937,
		-18,16,36, 260,891, 411,972,
		-15,15,45, 249,921, 370,1006,
		-11,10,52, 261,951, 330,1018,
		-3,3,57, 279,986, 295,1002])
	_fabric(id + 1, tint, [
		-4,4,-12, 271,912, 310,929,
		-11,10,-8, 249,923, 350,958,
		-15,14,-2, 225,944, 371,992,
		-16,14,6, 213,966, 359,1022,
		-15,13,15, 176,995, 338,1040,
		-17,14,22, 158,1015, 312,1056,
		-14,13,32, 166,1051, 301,1088,
		-16,14,36, 155,1077, 284,1101,
		-14,11,41, 158,1091, 258,1111,
		-10,7,45, 176,1094, 234,1107], true)
	_patch(id + 2, Vector2(884, 1174), Vector2(0.114, 0.114), 0.0, [
		789,1307, 785,1184, 804,1133, 829,1122, 876,1111,
		892,1094, 932,1087, 968,1092, 991,1166, 1121,1216, 1124,1307], tint)
