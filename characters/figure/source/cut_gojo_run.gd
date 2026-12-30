extends "res://characters/megumi/source/base_cut.gd"
# Cuts the four paintings of Gojo's run into limbs. Every leg is painted at seven moments of its cycle, the arms at three,
# so none has to bend far. The joints are in characters/figure/gojo_run.gd.
# Usage: --headless --audio-driver Dummy --script res://characters/figure/source/cut_gojo_run.gd
const Forms := preload("res://characters/figure/source/cut_forms.gd")
const Joints := preload("res://characters/figure/gojo_run.gd")
const DEST := "res://characters/figure/forms/gojo_run"
const FRAME := Rect2i(300, 190, 640, 870) # The part of every painting that is used.
const SHAFT := Color8(40, 27, 42)
# Lower edge of the jacket in each painting. Above it the legs go on in plain cloth.
const HEM := {
	"a": [540,672, 560,679, 600,690, 640,696, 690,697, 740,688], "b": [540,668, 558,678, 600,692, 640,700, 680,702, 740,692],
	"c": [530,682, 600,680, 650,677, 670,677, 688,684, 712,693, 730,696, 760,690], "d": [530,664, 600,668, 655,672, 700,668, 716,662, 740,640]}
# Trousers. seen is the part in sight when another leg covers the rest. The lender, painted with its thigh at the same angle,
# gives the cloth of the hidden thigh: lent is its outline. back closes what is left.
const LEGS := {
	"na": {"from": "a", "shape": [558,655, 690,662, 690,690, 677,712, 676,735, 667,762, 655,783, 645,803, 640,830, 605,905, 560,908, 425,906, 415,882, 408,855,
		405,825, 408,797, 440,770, 520,745, 520,700, 552,672]},
	"nb": {"from": "b", "shape": [556,655, 688,665, 681,725, 681,775, 677,812, 666,848, 648,880, 626,898, 600,908, 515,908, 500,890, 494,870, 492,830, 494,795,
		500,762, 540,762, 530,720, 550,672]},
	"nc": {"from": "c", "shape": [550,660, 684,662, 690,683, 728,698, 748,706, 764,718, 784,738, 802,765, 805,800, 790,825, 755,844, 705,864, 672,880, 660,893, 640,898, 618,884, 598,862, 578,847,
		568,838, 572,818, 585,806, 604,803, 617,796, 626,783, 612,778, 585,770, 562,750, 546,715]},
	"nd": {"from": "d", "shape": [552,645, 708,645, 716,664, 745,667, 763,672, 783,680, 801,691, 817,720, 825,800, 835,825, 822,842, 790,848, 760,860, 738,872, 722,868, 690,858, 680,840, 680,820, 672,800,
		678,785, 668,779, 640,777, 595,769, 565,756, 545,738, 528,715, 528,690]},
	"fa": {"from": "a", "shape": [640,655, 720,662, 830,760, 830,800, 800,870, 806,905, 792,918, 760,920, 730,930, 706,945, 690,942, 680,915, 670,897, 664,880,
		670,860, 662,845, 662,825, 676,818, 672,808, 640,808],
		"seen": [684,640, 684,735, 675,764, 664,786, 654,797, 640,806, 640,960, 850,960, 850,640], "back": [610,790, 640,804, 662,810],
		"lender": "nc", "lent": [530,640, 720,640, 720,800, 650,812, 628,797, 612,784, 585,775, 562,754, 540,716]},
	"fb": {"from": "b", "shape": [640,655, 725,665, 815,785, 810,830, 755,890, 742,935, 722,950, 700,942, 680,933, 650,932, 622,942, 600,930, 596,912, 612,903,
		640,893, 668,868, 678,842, 665,817, 640,808],
		"seen": [686,640, 686,775, 682,815, 671,850, 652,885, 632,902, 590,905, 590,960, 850,960, 850,640], "back": [610,790, 640,804, 665,817, 678,842, 668,868, 640,893, 612,905],
		"lender": "nc", "lent": [530,640, 720,640, 720,800, 650,812, 628,797, 612,784, 585,775, 562,754, 540,716]},
	"fd": {"from": "d", "shape": [560,740, 675,740, 655,790, 650,830, 642,855, 610,876, 505,914, 490,940, 475,952, 455,948, 440,935, 425,912, 415,885,
		420,855, 440,820, 490,795, 500,768, 528,762],
		"seen": [480,752, 540,752, 565,764, 595,777, 640,785, 680,785, 680,960, 380,960, 380,752], "back": [500,768, 530,764],
		"lender": "na", "lent": [545,640, 700,640, 690,712, 678,745, 660,800, 540,800, 500,772, 522,752, 520,700]}}
const TOP := 72.0 # Plain cloth under the jacket. Round, so that it closes the hem at any turn of the leg.
const FEATHER := 14.0 # Over which borrowed cloth fades into the painting.
const BOOTS := {
	"na": [415,790, 403,812, 401,845, 408,872, 418,890, 400,910, 395,975, 330,985, 302,850, 312,785],
	"nb": [500,780, 488,800, 488,830, 490,870, 500,890, 475,890, 480,960, 450,1000, 400,1000, 350,850, 380,800],
	"nc": [578,847, 598,862, 618,884, 640,898, 658,925, 683,945, 685,975, 668,994, 640,991, 600,976, 565,954, 545,941, 522,929, 515,905, 532,880, 560,848],
	"nd": [722,866, 738,872, 760,860, 790,848, 822,842, 835,850, 925,895, 925,965, 760,995, 735,950, 722,890],
	"fa": [698,942, 730,930, 760,920, 792,916, 802,940, 880,980, 885,1030, 800,1055, 680,1055, 680,980],
	"fb": [600,975, 606,952, 620,938, 650,930, 690,930, 715,948, 765,970, 795,1000, 795,1055, 590,1055, 590,1000],
	"fd": [400,875, 415,885, 425,912, 440,935, 460,950, 442,962, 428,985, 448,1010, 435,1055, 320,1055, 320,890]}
const ARMS := {
	"arm_a": {"from": "a", "shape": [648,468, 620,474, 602,493, 595,520, 591,540, 597,560, 611,590, 631,620, 649,642, 675,651, 700,649, 745,641, 774,632, 784,613, 799,605,
		802,588, 827,581, 850,555, 848,530, 836,513, 825,503, 805,498, 775,502, 761,525, 759,548, 735,556, 710,564, 700,562, 702,545, 698,515, 685,492, 668,474]},
	"arm_c": {"from": "c", "shape": [650,444, 620,452, 598,480, 594,525, 585,545, 588,560, 575,600, 570,622, 576,636, 600,648, 640,658, 680,663, 720,656, 745,658, 777,652, 790,620,
		785,590, 762,577, 730,584, 718,598, 690,598, 668,590, 662,582, 674,566, 691,540, 700,505, 692,475, 673,451]},
	"arm_d": {"from": "d", "shape": [648,442, 622,450, 602,464, 566,472, 546,492, 513,514, 494,535, 491,560, 500,595, 516,630, 528,647, 548,656, 556,666, 578,666, 592,684, 610,702,
		634,698, 657,686, 668,660, 666,640, 652,626, 630,619, 611,623, 603,608, 592,586, 590,567, 615,562, 650,556, 672,540, 686,515, 690,490, 682,465, 668,450]}}
const FAR_FRONT := [775,580, 800,572, 810,560, 816,540, 850,528, 890,550, 896,580, 884,612, 842,645, 830,657, 800,658, 745,656, 735,650, 742,626, 755,606]
const FAR_BACK := [595,532, 588,570, 578,600, 578,628, 568,638, 545,638, 532,625, 536,590, 545,560, 575,543]
# Jaw, neck and the rim of the collar.
const HEAD := [490,192, 938,192, 938,440, 860,470, 850,488, 828,490, 812,486, 798,480, 785,480, 770,473, 740,456, 712,438, 690,424, 680,417, 680,400, 660,415, 600,420, 490,400]
const TORSO := [662,452, 660,430, 668,414, 690,404, 800,450, 826,476, 834,492, 820,512, 806,527, 792,562, 778,590, 747,626, 728,640, 720,650, 717,666, 700,671, 655,673, 600,670, 556,665,
	564,640, 574,615, 577,590, 586,560, 595,528, 604,495, 623,466]
const SPINE := [660,452, 625,466, 606,495, 597,528, 588,560, 579,590, 576,615, 566,640, 556,664]
const LOWER := [556,664, 600,668, 655,671, 700,669, 717,664]
# The jacket of painting D ends higher than the others. Below the first height it is drawn out by the second value.
const DRAWN := Vector2(620, 1.32)
# What painting A shows of the back and the side, where the arm of painting D covers them.
const FLANK := [592,560, 600,575, 625,615, 645,642, 668,656, 720,652, 720,692, 640,698, 560,684, 556,660, 570,640, 577,610, 583,580]
const A_TO_D := Vector2(0, 11)

var sheets := {}
var pieces: Array[String] = []

func P(flat: Array) -> PackedVector2Array:
	var out := super(flat)
	for i in out.size(): out[i] -= Vector2(FRAME.position)
	return out

func open(path: String) -> void:
	super(path)
	src = src.get_region(FRAME)
	w = src.get_width(); h = src.get_height()

func _init() -> void:
	dark = Color8(42, 28, 50); lit = Color8(110, 68, 142)
	for key: String in ["a", "b", "c", "d"]:
		bg.fill(0) # Every painting starts without the paper of the last one.
		start(Rect2(), "gojo_run_%s.png" % key)
		sheets[key] = src
	for id: String in LEGS: _leg(id, LEGS[id])
	for id: String in BOOTS: _boot(id)
	for id: String in ARMS:
		src = sheets[ARMS[id].from]
		_cut(id, [P(ARMS[id].shape)], func(_p, _c): return null)
	_far_arms()
	_body()
	for id in pieces: _sweep(id)
	_dye()
	_pack()
	quit()

func _cut(id: String, shapes: Array, paint: Callable) -> void:
	pieces.append("run_" + id)
	_save("run_" + id, shapes, paint)

func _leg(id: String, row: Dictionary) -> void:
	src = sheets[row.from]
	var hem := P(HEM[row.from]); var shape := P(row.shape); var hip: Vector2 = Joints.LEGS[id].hip - Vector2(FRAME.position)
	var top := func(p: Vector2) -> Color: return dark if p.distance_to(hip) < TOP - 6.0 else Color(INK, float(p.distance_to(hip) < TOP))
	var fist := P(ARMS.arm_d.shape) if id == "nd" else PackedVector2Array()
	if not row.has("lender"):
		_cut("leg_" + id, [shape], func(p: Vector2, c: Color):
			if above(p, hem): return top.call(p)
			return dark if fist and inside(p, fist) else c)
		return
	var seen := P(row.seen); var back := curve(P(row.back))
	var lender: Dictionary = LEGS[row.lender]
	var move_by: Vector2 = Joints.LEGS[id].hip - Joints.LEGS[row.lender].hip
	var lent := P(row.lent); var other: Image = sheets[lender.from]; var other_hem := P(HEM[lender.from])
	var edge := seen.duplicate(); edge.append(seen[0])
	_cut("leg_" + id, [shape, Transform2D(0.0, move_by) * lent], func(p: Vector2, c: Color):
		var q := p - move_by
		var cloth := INK if _line(p, back) < 6.5 else (dark if inside(p, shape) else Color(INK, 0.0))
		if inside(q, lent): cloth = top.call(p) if above(q, other_hem) else other.get_pixelv(Vector2i(q))
		if above(p, hem): return top.call(p)
		if not inside(p, seen): return cloth
		if not inside(p, shape): return Color(INK, 0.0)
		return cloth.lerp(c, smoothstep(0.0, FEATHER, _line(p, edge))) if cloth.a > 0.9 and c.a > 0.9 else c)

func _boot(id: String) -> void:
	src = sheets[LEGS[id].from]
	var shape := P(BOOTS[id]); var ankle: Vector2 = Joints.LEGS[id].ankle - Vector2(FRAME.position)
	_cut("boot_" + id, [shape, _disc(ankle, 31)], func(p: Vector2, c: Color):
		if inside(p, shape) and (c.a > 0.5 or p.distance_to(ankle) > 31.0): return c
		return INK if p.distance_to(ankle) > 26.0 else SHAFT)

func _far_arms() -> void:
	for id: String in ["front", "back"]:
		src = sheets["d" if id == "front" else "a"]
		var row: Dictionary = Joints.FAR_ARM[id]
		var seen := P(FAR_FRONT if id == "front" else FAR_BACK)
		var at := P([row.shoulder.x, row.shoulder.y, row.elbow.x, row.elbow.y])
		var end := P([row.elbow.x, row.elbow.y, row.wrist.x, row.wrist.y]) if id == "back" else PackedVector2Array()
		var shapes: Array = [seen, _disc(at[0], 40), _disc(at[1], 40), _band(at, 40)]
		if end: shapes.append_array([_band(end, 28), _disc(end[1], 28)])
		_cut("far_" + id, shapes, func(p: Vector2, c: Color):
			if inside(p, seen): return c
			var deep := minf(_line(p, at) - 40.0, _line(p, end) - 28.0 if end else INF)
			return INK if deep > -7.0 else dark)

func _band(line_at: PackedVector2Array, r: float) -> PackedVector2Array:
	var side := (line_at[1] - line_at[0]).normalized().orthogonal() * r
	return PackedVector2Array([line_at[0] + side, line_at[1] + side, line_at[1] - side, line_at[0] - side])

func _body() -> void:
	src = sheets.d
	var head := P(HEAD); var arm := P(ARMS.arm_d.shape); var flank := P(FLANK)
	var spine := curve(P(SPINE)); var lower := P(LOWER); var other: Image = sheets.a
	var waist := DRAWN.x - FRAME.position.y; var shape := P(TORSO)
	for i in shape.size(): if shape[i].y > waist: shape[i].y = waist + (shape[i].y - waist) * DRAWN.y
	_cut("torso", [shape], func(p: Vector2, c: Color):
		if p.y > waist:
			p.y = waist + (p.y - waist) / DRAWN.y
			c = src.get_pixelv(Vector2i(p))
		if _line(p, lower) < 4.5: return INK
		if inside(p, head): return dark
		if not inside(p, arm) and c.a > 0.5: return c
		if _line(p, spine) < 7.0: return INK
		if inside(p + A_TO_D, flank): return other.get_pixelv(Vector2i(p + A_TO_D))
		return lit if _line(p, spine) < 15.0 and p.y > 90.0 and p.y < 370.0 - 40.0 else dark)
	_cut("head", [head], func(_p, _c): return null)

# The paintings already have the lines of the standing figure.
func _bold(_img: Image, _box: Rect2, _calm: Vector2) -> void:
	pass

func _art(id: String) -> Image:
	var img := Image.load_from_file(folder.path_join("art/%s.png" % id))
	img.convert(Image.FORMAT_RGBA8)
	return img

# A cut beside the outline of another piece can leave specks of ink. Only the largest patch is kept.
func _sweep(id: String) -> void:
	var img := _art(id)
	var patch := PackedInt32Array(); patch.resize(w * h)
	var sizes: Array[int] = [0]
	for first in w * h:
		if patch[first] or img.get_pixel(first % w, first / w).a == 0.0: continue
		var stack: Array[int] = [first]
		patch[first] = sizes.size()
		var count := 0
		while stack:
			var i: int = stack.pop_back()
			count += 1
			for j: int in [i - 1, i + 1, i - w, i + w]:
				if j < 0 or j >= w * h or patch[j] or img.get_pixel(j % w, j / w).a == 0.0: continue
				patch[j] = sizes.size()
				stack.append(j)
		sizes.append(count)
	var keep := sizes.find(sizes.max())
	for i in w * h: if patch[i] and patch[i] != keep: img.set_pixel(i % w, i / w, Color.TRANSPARENT)
	img.save_png(folder.path_join("art/%s.png" % id))

# Brings cloth, boots and head to the colours of the standing figure, so that nothing changes as he sets off.
func _dye() -> void:
	var original := Image.new()
	original.load_png_from_buffer(FileAccess.get_file_as_bytes(Forms.ORIGINAL.gojo.file))
	original.convert(Image.FORMAT_RGBA8)
	var box: Rect2i = Forms.ORIGINAL.gojo.box
	var soles := Rect2i(box.position.x, box.position.y + int(box.size.y * 0.925), box.size.x, int(box.size.y * 0.075))
	_match("boot", _solid(original, soles), func(img: Image) -> Array[Color]: return _solid(img, img.get_used_rect()), func(c: Color) -> bool: return c.v > 0.10)
	# The pale zipper and the skin keep their paint.
	_match("", Forms._cloth_of(original, box, true),
		func(img: Image) -> Array[Color]: return Forms._cloth_of(img, img.get_used_rect(), false).filter(func(c: Color): return c.s > 0.36),
		func(c: Color) -> bool: return c.v < 0.16 or c.h > 0.60 and c.h < 0.95 and (c.v < 0.45 or c.s > 0.36))
	# The blindfold is black and the hair a paler violet than in the paintings of the run.
	var head := _art("run_head")
	for i in w * h:
		var c := head.get_pixel(i % w, i / w)
		if c.a == 0.0 or c.h < 0.60 and c.v > 0.35 or c.h > 0.95: continue
		c.s *= 0.35 if c.v < 0.35 else 0.75
		head.set_pixel(i % w, i / w, c)
	head.save_png(folder.path_join("art/run_head.png"))

func _match(kind: String, goal: Array[Color], sample: Callable, dyed: Callable) -> void:
	var arts := {}
	var seen: Array[Color] = []
	for id in pieces:
		if id == "run_head" or id.contains("boot") != (kind == "boot"): continue
		arts[id] = _art(id)
		seen.append_array(sample.call(arts[id]))
	var lut := Forms._curve(Forms._rank(seen), Forms._rank(goal))
	for id: String in arts:
		var img: Image = arts[id]
		for i in w * h:
			var c := img.get_pixel(i % w, i / w)
			if c.a > 0.0 and dyed.call(c): img.set_pixel(i % w, i / w, Color(lut[int(c.get_luminance() * 255.0)], c.a))
		img.save_png(folder.path_join("art/%s.png" % id))

func _solid(img: Image, box: Rect2i) -> Array[Color]:
	var found: Array[Color] = []
	for y in range(box.position.y, box.end.y, 2):
		for x in range(box.position.x, box.end.x, 2):
			var c := img.get_pixel(x, y)
			if c.a > 0.9: found.append(c)
	return found

func _pack() -> void:
	var sheet := Image.create_empty(1600, 1280, false, Image.FORMAT_RGBA8)
	var boxes := PackedStringArray(); var spots := PackedStringArray()
	var pen := Vector2i(8, 8); var row := 0; var low := 0
	var order := pieces.duplicate()
	var arts := {}
	for id in order: arts[id] = _art(id)
	order.sort_custom(func(a: String, b: String): return arts[a].get_used_rect().size.y > arts[b].get_used_rect().size.y)
	for id: String in order:
		var box: Rect2i = arts[id].get_used_rect().grow(4).intersection(Rect2i(0, 0, w, h))
		if pen.x + box.size.x + 8 > sheet.get_width(): pen = Vector2i(8, pen.y + row + 8); row = 0
		if pen.y + box.size.y > sheet.get_height(): push_error("Sheet too small for " + id)
		sheet.blit_rect(arts[id], box, pen)
		var at := box.position + FRAME.position
		boxes.append("&\"%s\": Rect2i(%d, %d, %d, %d)" % [id, at.x, at.y, box.size.x, box.size.y])
		spots.append("&\"%s\": Vector2i(%d, %d)" % [id, pen.x, pen.y])
		pen.x += box.size.x + 8; row = maxi(row, box.size.y); low = maxi(low, pen.y + row)
	sheet = sheet.get_region(Rect2i(0, 0, sheet.get_width(), ceili((low + 8) / 4.0) * 4))
	sheet.fix_alpha_edges()
	sheet.save_png(DEST + ".png")
	FileAccess.open(DEST + ".tres", FileAccess.WRITE).store_string("""[gd_resource type="Resource" load_steps=3 format=3]

[ext_resource type="Script" path="res://characters/figure/part_atlas.gd" id="atlas"]
[ext_resource type="Texture2D" path="%s.png" id="sheet"]

[resource]
script = ExtResource("atlas")
texture = ExtResource("sheet")
zoom = 1.0
boxes = Dictionary[StringName, Rect2i]({
%s
})
spots = Dictionary[StringName, Vector2i]({
%s
})
""" % [DEST, ",\n".join(boxes), ",\n".join(spots)])
