extends "res://characters/figure/source/form_cut.gd"

# Trace in the original sheet, left-facing. Mirroring happens only after the
# masks are complete. The rest pose and both fists retain the source density.
const FORM := preload("res://characters/figure/sukuna_form.gd")
const FILE := "res://characters/enemies/skins/sukuna.png"
const DEST := "res://characters/figure/sukuna_parts"
const FRAME := Rect2i(84, 0, 328, 530)
var original: Image
var masks := {}

func _init() -> void:
	src = Image.new()
	var error := src.load_png_from_buffer(FileAccess.get_file_as_bytes(FILE))
	assert(error == OK, FILE)
	src.convert(Image.FORMAT_RGBA8)
	original = src
	src = original.get_region(Rect2i(0, 0, 512, 530))
	src.flip_x()
	_cut_face()
	_cut_sleeves()
	_cut_suit()
	cut(FORM.setup().order, FRAME, _owner)
	_cut_fists()
	_backing()
	_for_motion()
	var args := OS.get_cmdline_user_args()
	check_original(args[0] if args else "")
	pack_atlas(args[0].path_join("sukuna_parts") if args else DEST, DEST)

func _cut_face() -> void:
	_mask("head", [145,0,405,0,405,142,329,150,318,152,309,162,304,164,296,161,
		292,156,289,162,283,168,268,177,250,185,243,189,231,190,224,183,218,175,195,169,187,142,145,119])
	_mask("neck", [252,184,254,170,293,149,307,159,311,169,296,174,275,181,259,184])
	_mask("collar", [210,169,290,151,341,143,371,163,362,201,353,200,345,197,337,196,
		327,199,315,204,297,213,285,219,269,223,254,223,242,221,230,216,221,209,217,202,208,193])

func _cut_sleeves() -> void:
	# The far index crosses the sleeve. Follow the inside of the rolled cuff.
	_mask("hand0", [121,134,191,132,193,214,172,222,170,235,168,244,162,249,
		155,251,149,249,142,243,133,235,128,228,118,201])
	_mask("lower0", [121,216,175,216,184,221,189,237,194,245,199,255,201,265,
		199,275,195,286,194,294,192,303,151,303,122,267])
	_mask("upper0", [180,216,207,194,219,196,223,207,222,222,220,238,221,254,
		223,269,216,274,209,282,194,302,181,303,174,264])
	# The other hand disappears behind the diagonal opening of the pocket.
	_mask("hand1", [305,310,313,307,322,307,330,306,338,310,344,315,348,323,
		346,333,336,344,326,331,316,319])
	_mask("lower1", [319,306,320,293,326,290,333,286,337,282,339,271,347,261,
		356,253,367,249,378,249,393,254,405,261,399,302,376,341,343,338,342,336,343,331,
		338,314,326,308])
	_mask("upper1", [312,217,318,201,335,191,366,193,377,198,394,238,401,265,
		355,275,336,274,328,268,319,255,312,245,310,234])

func _cut_suit() -> void:
	_mask("hem", [208,275,220,270,231,277,245,280,268,280,289,276,309,270,322,266,
		323,278,320,307,306,310,299,315,287,319,269,319,244,320,219,322,197,324,196,301,209,290])
	_mask("torso", [205,188,326,187,341,251,328,280,302,287,217,285,206,279])
	_mask("shoe0", [111,443,182,446,196,447,205,450,211,454,226,454,236,450,
		267,458,265,530,100,530])
	_mask("shoe1", [278,451,305,451,314,454,319,453,327,448,335,446,346,445,358,446,
		397,450,428,530,272,530])
	_mask("hip", [187,314,304,300,331,322,349,339,343,349,313,352,285,356,274,361,
		264,371,248,354,239,347,224,340,194,347,185,345])
	_mask("leg0", [139,326,228,330,232,340,246,352,261,368,267,378,264,466,144,470])
	_mask("leg1", [225,318,304,300,340,332,350,342,389,435,367,461,268,462,250,390,232,363])

func _cut_fists() -> void:
	_fist("fist0", [612,212,677,213,671,244,668,252,666,261,661,271,656,280,
		649,283,640,285,612,283,612,267])
	_fist("fist1", [844,304,857,294,869,291,881,289,890,285,895,280,909,288,
		915,331,895,344,849,343,839,316])

func _mask(key: String, coords: Array) -> void:
	masks[key] = P(coords)

func _owner(point: Vector2) -> String:
	var p := Vector2(512 - point.x, point.y)
	for key: String in masks:
		if Geometry2D.is_point_in_polygon(p, masks[key]): return key
	if p.y < 129: return "head"
	if p.y < 193: return "hand0" if p.x < 196 else "collar"
	if p.y < 222 and p.x < 185: return "hand0"
	if p.y < 273: return "upper0" if p.x < 250 else "upper1"
	if p.y < 301:
		if p.x < 209: return "upper0"
		return "hem" if p.x < 326 else "lower1"
	if p.y < 321: return "hem"
	if p.y < 348: return "hip"
	if p.y < 450: return "leg0" if p.x < 263 else "leg1"
	return "shoe0" if p.x < 263 else "shoe1"

func _fist(key: String, coords: Array) -> void:
	var mask := P(coords)
	var box := Rect2(mask[0], Vector2.ZERO)
	for p in mask: box = box.expand(p)
	var layer := empty(key)
	for y in range(int(box.position.y), int(box.end.y)):
		for x in range(int(box.position.x), int(box.end.x)):
			if Geometry2D.is_point_in_polygon(Vector2(x + 0.5, y + 0.5), mask):
				layer.set_pixel(1023 - x, y, original.get_pixel(x, y))

# Pull hidden continuations from the same folds, expressed in joint space.
# Each strip tapers towards the wrist or ankle. The smaller reverse fold
# at the elbow stays below both sleeves when the arm folds tightly.
func _fold(img: Image, a: Vector2, b: Vector2, radius: Vector2, area: Rect2i) -> void:
	var line := b - a
	var normal := line.normalized().orthogonal()
	var width := maxf(radius.x, radius.y)
	var box := Rect2i(Rect2(a, line).abs().grow(width + 1))
	for y in range(box.position.y, box.end.y):
		for x in range(box.position.x, box.end.x):
			var p := Vector2(x + 0.5, y + 0.5) - a
			var t := clampf(p.dot(line) / line.length_squared(), 0.0, 1.0)
			var r := lerpf(radius.x, radius.y, t)
			var inside := r - p.distance_to(t * line)
			if inside <= 0: continue
			var u := 0.5 + p.dot(normal) / (2.0 * r)
			var from := Vector2i(roundi((area.size.x - 1) * u), roundi((area.size.y - 1) * t))
			var color := original.get_pixelv(area.position + from)
			var ink := color.darkened(0.68 - 0.43 * smoothstep(0.5, 4.0, inside))
			img.set_pixel(x, y, Color(ink, minf(1, inside)).blend(img.get_pixel(x, y)))

func _backing() -> void:
	var cloth := Rect2i(227, 231, 69, 47)
	var pants := Rect2i(285, 356, 39, 44)
	var d := FORM.setup()
	_fold(empty("pad_torso"), Vector2(215, 238), Vector2(282, 237), Vector2(19, 22), cloth)
	_fold(empty("pad_neck"), Vector2(232, 174), Vector2(275, 174), Vector2(18, 16), Rect2i(280, 184, 21, 10))
	_fold(empty("pad_collar"), Vector2(205, 190), Vector2(277, 194), Vector2(13, 14), Rect2i(282, 185, 25, 13))
	_fold(empty("pad_hem"), Vector2(209, 292), Vector2(286, 292), Vector2(22, 21), cloth)
	_fold(empty("pad_hip"), Vector2(235, 326), Vector2(283, 326), Vector2(16, 15), pants)
	for i in 2:
		var shoulder: Vector2 = d.shoulder[i]
		var elbow: Vector2 = d.elbow[i]
		var wrist: Vector2 = d.wrist[i]
		_fold(empty("pad_upper" + str(i)), shoulder, shoulder.lerp(elbow, 0.82 if i == 0 else 0.93),
			Vector2(24, 17), cloth)
		var lower := empty("pad_lower" + str(i))
		_fold(lower, elbow.lerp(wrist, 0.1), elbow.lerp(wrist, 0.88), Vector2(17, 15), cloth)
		var hip: Vector2 = d.hip[i]
		var ankle: Vector2 = d.ankle[i]
		var leg := empty("pad_leg" + str(i))
		_fold(leg, hip.lerp(d.knee[i], 0.54), hip, Vector2(31, 32), pants)
		var cuff := ankle - Vector2(0, 6) if i else ankle
		_fold(leg, ankle - Vector2(0, 14), cuff, Vector2(22, 12 if i else 19), pants)
		_fold(empty("pad_shoe" + str(i)), ankle, ankle + Vector2(0, 8), Vector2(23, 17), Rect2i(329, 451, 23, 19))

# Round only the cloth normally tucked into the pocket or behind the belt.
# Keep the painted standing outline untouched in the source layers.
func _for_motion() -> void:
	_shape("hip", [207,310,296,306,313,321,301,333,279,341,265,349,
		249,345,230,337,215,334,209,326])
	_shape("leg0", [224,332,245,345,261,366,268,389,263,465,158,467,
		169,395,192,366,204,345])
	_shape("leg1", [265,370,285,352,309,345,327,352,342,372,354,396,
		374,408,374,424,356,439,349,443,343,444,328,451,307,455,269,460])
	_shape("upper1", [310,202,337,187,363,204,373,222,380,240,374,250,366,256,361,268,
		340,272,322,261,306,232])

func _shape(key: String, outline: Array) -> void:
	var mask := P(outline)
	var dest := empty("move_" + key)
	var layer: Image = layers[key]
	var box := layer.get_used_rect()
	for y in range(box.position.y, box.end.y):
		for x in range(box.position.x, box.end.x):
			var p := Vector2(511.5 - x, y + 0.5)
			if not Geometry2D.is_point_in_polygon(p, mask): continue
			var pixel := layer.get_pixel(x, y)
			var edge := _line(p, mask)
			dest.set_pixel(x, y, Color(pixel.darkened(0.42 * (1.0 - smoothstep(0, 3, edge))), pixel.a * minf(1.0, edge)))
