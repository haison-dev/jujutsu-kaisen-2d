extends "res://characters/figure/source/form_cut.gd"

# Run with --headless --audio-driver Dummy --script res://characters/figure/source/cut_gojo.gd
const SET := preload("res://characters/figure/gojo_form.gd")
const DEST := "res://characters/figure/gojo_parts"
const ORIGINAL := "res://characters/npcs/campus_npcs.png"
var masks := {}

func _init() -> void:
	src = Image.new()
	if src.load_png_from_buffer(FileAccess.get_file_as_bytes(ORIGINAL)) != OK:
		quit(1)
		return
	src.convert(Image.FORMAT_RGBA8)
	masks = {
		"head": P([30,26,440,26,440,313,311,314,302,321,298,331,291,337,277,338,
			258,331,239,324,223,315,216,299,207,300,198,305,192,309,180,303,155,297,30,300]),
		"neck": P([180,278,212,274,266,324,268,337,233,329,201,320,193,312]),
		"collar": P([127,293,180,296,242,323,310,310,344,326,310,371,294,387,270,389,
			246,382,222,375,186,361,155,356,146,354]),
		"hand1": P([138,545,143,534,149,526,157,519,171,514,183,515,195,520,201,529,
			191,540,170,557,151,570,141,558]),
		"hand0": P([327,515,337,516,346,520,353,531,356,543,352,558,347,555,338,541,331,534]),
		"lower1": P([60,479,91,474,120,470,140,475,160,487,179,503,191,516,173,519,
			149,543,148,566,137,570,86,571]),
		"upper1": P([68,371,116,367,139,370,157,377,173,395,180,414,178,432,166,455,
			154,468,151,484,97,503,53,487]),
		"lower0": P([314,475,331,469,350,472,389,480,382,572,352,565,341,534,331,517,321,508]),
		"upper0": P([308,370,354,369,370,482,324,488,313,463,317,438,320,418,319,392]),
		"torso": P([145,343,274,359,315,367,336,415,318,472,335,512,327,526,
			298,524,257,520,218,511,198,507,179,507,150,482,153,449,110,382]),
		"hem": P([171,469,214,493,264,494,310,503,329,505,328,515,335,533,337,541,
			327,555,309,567,294,572,271,573,246,571,226,565,212,554,199,535,188,523,172,514]),
		"hip": P([120,542,344,506,366,561,355,603,309,618,275,630,236,647,199,624,159,607,115,615]),
		"shoe1": P([40,806,85,796,102,789,121,786,137,786,154,792,178,801,196,852,180,878,40,878]),
		"shoe0": P([239,801,275,800,299,796,322,787,340,785,353,789,397,805,440,835,440,878,240,878])
	}
	cut(SET.setup().order, Rect2i(30, 26, 410, 852), _owner)
	var args := OS.get_cmdline_user_args()
	var path := args[0] if not args.is_empty() else ""
	if path: DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path))
	check_original(path)
	_hidden_cloth()
	_hands()
	pack_atlas(path.path_join("gojo_parts") if path else DEST, DEST)

func _owner(point: Vector2) -> String:
	for key: String in masks:
		if Geometry2D.is_point_in_polygon(point, masks[key]): return key
	if point.y < 310: return "head"
	if point.y < 521: return "torso"
	return "leg1" if point.x < 236 else "leg0"

# Continue the folds into the portions hidden by pocketed hands. Only painted
# fabric from this same jacket and these trousers is used for the underlap.
func _hidden_cloth() -> void:
	_patch("torso", [145,372,182,365,304,374,323,390,323,493,312,520,180,509,154,449], Vector2i(229,434))
	_patch("hem", [165,493,298,518,324,525,320,550,268,565,182,545,162,530], Vector2i(234,529))
	_patch("neck", [194,283,221,294,256,324,242,346,191,323], Vector2i(217,313))
	_patch("collar", [162,324,174,310,281,306,311,321,311,354,251,365], Vector2i(225,354))
	_patch("hip", [146,536,212,525,307,531,334,558,342,595,242,623,138,608], Vector2i(263,612))
	for side in 2:
		var d := SET.setup()
		var n := str(side)
		var padding := 30.0 if side == 0 else 34.0
		# Only the near sleeve is complete. Turn the same sleeve for the far
		# arm when it leaves the pocket, retaining the fabric of this coat.
		_joint("upper" + n, d.shoulder[1], d.elbow[1], padding, Vector2i(142,402))
		_joint("lower" + n, d.elbow[1], d.wrist[1], padding - 2, Vector2i(115,506))
		_joint("elbow" + n, d.elbow[1], d.elbow[1] + Vector2.DOWN, 33, Vector2i(114,483))
		_joint("leg" + n, d.hip[side], d.hip[side] + Vector2(0, 55), 53.0, Vector2i(276,631))
		_joint("shoe" + n, d.ankle[side], d.ankle[side] + Vector2(0, 20), 34.0, Vector2i(324,815))
		_trousers(side)
	var opened := (layers.lower1 as Image).duplicate() as Image
	for y in range(492, 574):
		for x in range(65, 201):
			var limit := (Vector2(x, y) - Vector2(162, 532)).dot(Vector2(0.7, 0.714))
			if limit > 2: opened.set_pixel(x, y, Color.TRANSPARENT)
	layers["move_lower1"] = opened
	layers["move_lower0"] = opened
	layers["move_upper0"] = layers.upper1
	var torso := (layers.torso as Image).duplicate() as Image
	torso.fill_rect(Rect2i(110, 438, 56, 71), Color.TRANSPARENT)
	layers["move_torso"] = torso

func _trousers(side: int) -> void:
	var layer := (layers["leg" + str(side)] as Image).duplicate() as Image
	var center := Vector2(287, 622) if side == 0 else Vector2(185, 621)
	for y in range(543, 668):
		for x in range(116, 352):
			var v := (Vector2(x, y) - center) / Vector2(57, 66)
			if v.length_squared() > 1 or y > 634: continue
			var raw := src.get_pixel(x, maxi(577, y))
			if raw.a > 0.95: layer.set_pixel(x, y, raw)
	layers["move_leg" + str(side)] = layer

func _patch(key: String, vertices: Array, sample: Vector2i) -> void:
	var cloth := empty("pad_" + key)
	var poly := P(vertices)
	var box := Rect2(poly[0], Vector2.ZERO)
	for p in poly: box = box.expand(p)
	for y in range(int(box.position.y), int(box.end.y)):
		for x in range(int(box.position.x), int(box.end.x)):
			var p := Vector2(x, y)
			if not Geometry2D.is_point_in_polygon(p, poly): continue
			var from := sample + Vector2i(roundi(10 * sin(0.021 * x)), roundi(8 * sin(0.042 * y + x * 0.01)))
			var shade := src.get_pixelv(from)
			cloth.set_pixel(x, y, shade.darkened(0.22))

func _joint(key: String, a: Vector2, b: Vector2, radius: float, sample: Vector2i) -> void:
	var cloth := empty("pad_" + key)
	var box := Rect2(a.min(b), (a - b).abs()).grow(radius)
	for y in range(int(box.position.y), int(box.end.y)):
		for x in range(int(box.position.x), int(box.end.x)):
			var p := Vector2(x, y)
			var r := p - Geometry2D.get_closest_point_to_segment(p, a, b)
			var distance := radius - r.length()
			if key.begins_with("lower") or key.begins_with("upper"):
				var axis := a.direction_to(b)
				distance = minf(distance, 5.0 - (p - b).dot(axis))
				distance = minf(distance, 12.0 + (p - a).dot(axis))
			if distance <= 0: continue
			var color := src.get_pixelv(sample + Vector2i(r * 0.48))
			var edge := smoothstep(2, 6, distance)
			cloth.set_pixel(x, y, Color(color.darkened(0.8 - 0.62 * edge), minf(1, distance)))

# His fingers disappear into the pocket. Use the visible back of the nearer
# hand and return the skin at the pocket edge to form the underside.
func _hands() -> void:
	var edge := P([-22,-9,22,-9,23,0,28,7,31,14,31,28,34,35,33,44,29,49,
		25,50,23,57,17,60,12,59,8,63,2,65,-5,64,-9,61,-15,62,-21,58,
		-23,54,-29,52,-34,46,-35,36,-33,26,-28,13,-24,3,-22,-9])
	var marks := [P([-24,55,-24,47,-22,40]), P([-9,62,-10,52,-8,45]),
		P([9,62,8,54,9,44]), P([24,51,21,43,22,33])]
	var thumb := P([33,39,27,32,22,31,18,34,17,39])
	var dark := src.get_pixel(135, 544)
	var shaded := src.get_pixel(150, 555)
	for n in ["0", "1"]:
		var fist := empty("fist" + n)
		for y in range(511, 592):
			for x in range(124, 217):
				var p := Vector2((x - 167) * (-1 if n == "0" else 1), y - 524)
				if not Geometry2D.is_point_in_polygon(p, edge): continue
				var uv := Vector2(p.x * 0.7, clampf(p.y * 0.4 - 13, -12, 7))
				var at := Vector2(170, 540) + uv.rotated(-0.69)
				var color := src.get_pixelv(Vector2i(at))
				if color.r < 0.74: color = src.get_pixel(159, 543)
				var depth := _line(p, edge)
				var shadow := smoothstep(40, 62, p.y) + 0.65 * (1.0 - smoothstep(3, 9, depth))
				var skin := color.lerp(shaded, minf(1, shadow))
				var crease := _line(p, thumb) + 0.4
				for mark: PackedVector2Array in marks: crease = minf(crease, _line(p, mark))
				skin = skin.lerp(dark, 0.72 * (1 - smoothstep(0, 2.3, crease)))
				fist.set_pixel(x, y, Color(dark.lerp(skin, smoothstep(2, 4, depth)), minf(1, depth)))
