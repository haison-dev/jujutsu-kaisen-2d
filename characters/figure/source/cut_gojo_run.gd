extends "res://characters/megumi/source/base_cut.gd"
# Cuts Gojo's run, painted to the build of his standing figure, into pieces that keep its coordinates.
# The joints for them are in characters/figure/gojo_run.gd.
# Usage: --headless --audio-driver Dummy --script res://characters/figure/source/cut_gojo_run.gd
const Atlas := preload("res://characters/figure/part_atlas.gd")
const Forms := preload("res://characters/figure/source/cut_forms.gd")
const Joints := preload("res://characters/figure/gojo_run.gd")
const DEST := "res://characters/figure/forms/gojo_run"
const INSIDE := Color8(24, 17, 28)
const ZIP := Color8(150, 112, 156)
const HEAD := [480,200, 860,200, 860,420, 790,440, 776,470, 752,498, 741,504, 728,505, 712,502, 697,497, 686,494, 672,490, 648,480,
	638,475, 622,468, 610,460, 604,456, 590,455, 560,450, 480,450]
const COLLAR := [590,466, 594,460, 602,455, 640,462, 690,480, 742,490, 750,494, 756,502, 755,511, 741,531, 741,539, 735,546, 720,551, 703,553,
	701,555, 687,552, 684,548, 660,541, 630,528, 606,516, 596,515, 594,507, 598,499, 592,480]
const TORSO := [598,512, 610,500, 740,500, 740,530, 731,545, 734,560, 732,580, 728,600, 721,620, 715,638, 708,656, 710,680, 712,713, 704,713, 690,719,
	675,725, 650,733, 600,742, 560,739, 536,734, 536,722, 552,688, 556,664, 566,650, 570,608, 590,600, 603,592, 613,580, 618,565, 617,550, 612,535,
	603,527, 590,526, 586,519]
# Where the front leg covers the hem and the near sleeve covers the back.
const HEM := [560,728, 650,729, 680,716, 706,706, 713,712, 711,728, 690,737, 650,744, 600,745, 560,741]
const RIDGE := [604,508, 592,516, 579,529, 570,547, 566,570, 566,592, 568,615, 571,640]
const SEAM := [588,526, 603,527, 612,535, 617,550, 618,565, 613,580, 603,592, 590,600, 575,608]
const ARM := [586,516, 592,524, 603,525, 613,533, 619,549, 620,566, 615,582, 605,594, 591,602, 574,611, 560,650, 520,690, 520,775, 425,775,
	425,640, 470,560]
const FAR_ARM := [731,543, 740,535, 765,505, 870,505, 870,640, 770,690, 700,650, 708,654, 714,638, 720,620, 727,600, 731,580, 733,560]
const LEG := [566,745, 600,740, 650,734, 676,726, 702,715, 708,707, 740,704, 790,715, 830,800, 850,850, 838,870, 826,861, 812,865, 796,876, 786,889, 778,906,
	755,905, 735,880, 700,815, 704,797, 660,804, 620,804, 590,800, 566,780]
# The stretched leg, up to the crotch, and the trousers under the hem.
const LONG := [530,730, 560,738, 600,742, 650,738, 690,738, 682,752, 626,806, 600,835, 560,875, 510,900, 490,935, 455,942, 437,936, 420,924, 409,905, 407,889,
	395,870, 440,830, 520,745]
const SEAT := [556,725, 554,750, 561,770, 580,783, 610,789, 650,787, 676,775, 692,755, 700,735, 702,715]
const FOOT := [826,859, 834,864, 850,872, 915,880, 915,940, 810,985, 780,970, 774,902, 785,888, 795,875, 812,864]
# The boot behind, and the ankle that the trousers cover.
const HEEL := [340,900, 405,885, 409,905, 420,924, 437,936, 452,941, 440,1040, 340,1040]
const ANKLE := [400,908, 412,886, 432,872, 472,914, 447,943, 428,952]
const SHAFT := Color8(48, 33, 47)
const SOCK_AREA := [782,898, 770,862, 806,842, 830,864]
const PIECES := ["run_head", "run_hood", "run_torso", "run_arm", "run_far_arm", "run_leg", "run_long", "run_seat", "run_foot", "run_heel"]

func _init() -> void:
	dark = Color8(44, 28, 50); lit = Color8(96, 60, 122)
	start(Rect2(), "gojo_run.png")
	var head := P(HEAD); var collar := P(COLLAR)
	_save("run_head", head, func(_p, _c): return null)
	_save("run_hood", collar, func(p: Vector2, _c): return INSIDE if inside(p, head) else null)
	var torso := P(TORSO); var hem := P(HEM); var ridge := curve(P(RIDGE)); var back := ridge.duplicate()
	back.append_array(P([600,640, 640,600, 640,520]))
	_save("run_torso", [torso, back, hem], func(p: Vector2, c: Color):
		if inside(p, hem) and (p.x > 658.0 or p.y > 738.0):
			if _line(p, P([560,738, 600,742, 650,741, 690,733, 712,722])) < 3.5 or _line(p, P([706,706, 711,726])) < 3.0: return INK
			var d := _line(p, P([668,716, 663,742]))
			return ZIP if d < 5.5 else (INK if d < 9.0 else dark)
		if inside(p, collar) or inside(p, head): return dark if inside(p, torso) else Color.TRANSPARENT
		if inside(p, torso): return c
		if not inside(p, back): return c
		var d := _line(p, ridge)
		return INK if d < 4.5 else (lit if d > 7.0 and d < 13.0 else dark))
	# The shoulder of the sleeve is a circle, so that it stays round at every angle of the arm.
	_save("run_arm", P(ARM), func(p: Vector2, _c):
		var v: Vector2 = p - Joints.SHOULDER[1]
		if v.x > -14.0 and v.length() > 41.0: return Color.TRANSPARENT
		return INK if v.x > -14.0 and v.length() > 37.5 or _line(p, P(SEAM)) < 2.5 else null)
	var shoulder: Vector2 = Joints.SHOULDER[0]; var far := P(FAR_ARM)
	_save("run_far_arm", [far, _disc(shoulder, 34)], func(p: Vector2, c: Color):
		if inside(p, far): return c
		return INK if p.distance_to(shoulder) > 30.0 else dark)
	var leg := P(LEG)
	_save("run_leg", [leg, _disc(Joints.HIP, 50)], func(p: Vector2, c: Color):
		if inside(p, leg) and (p.x > 625.0 or p.y < 796.0 and p.x > 596.0) and p.y > 735.0 or inside(p, leg) and p.x > 668.0: return c
		if p.x > 625.0 and p.y > 780.0: return c
		if p.distance_to(Joints.HIP) > 50.0: return dark if inside(p, leg) else Color.TRANSPARENT
		return dark)
	var long := P(LONG)
	_save("run_long", [long, _disc(Joints.HIP, 46)], func(p: Vector2, c: Color):
		if not inside(p, long): return dark
		# The other thigh covers the front of this one. Its edge goes on up to the hem.
		if p.y > 810.0 or p.x < 600.0 or p.x < 650.0 - (p.y - 738.0) * 0.6: return c
		return INK if _line(p, P([600,831, 625,804, 684,745])) < 5.0 else dark)
	var seat := P(SEAT)
	_save("run_seat", seat, func(p: Vector2, _c): return INK if _line(p, seat) < 5.0 else dark)
	var foot := P(FOOT)
	_save("run_foot", [foot, P(SOCK_AREA)], func(p: Vector2, c: Color):
		if inside(p, foot): return c
		return INK if minf(_line(p, P([770,862, 782,898])), _line(p, P([806,842, 830,864]))) < 4.0 else SHAFT)
	var heel := P(HEEL)
	_save("run_heel", [heel, P(ANKLE)], func(p: Vector2, c: Color):
		if inside(p, heel) and c.a > 0.5 and not (c.g > 0.6 and c.r < 0.5): return c
		if not inside(p, P(ANKLE)): return Color.TRANSPARENT
		return INK if minf(_line(p, P([400,908, 412,886, 432,872])), _line(p, P([472,914, 447,943, 428,952]))) < 4.0 else SHAFT)
	for id: String in PIECES: _sweep(id)
	_dye()
	_pack()
	quit()

# The picture already has the lines of the standing figure.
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

# Brings the cloth to the purple of the standing figure, so that nothing changes colour when he sets off.
func _dye() -> void:
	var original := Image.new()
	original.load_png_from_buffer(FileAccess.get_file_as_bytes(Forms.ORIGINAL.gojo.file))
	original.convert(Image.FORMAT_RGBA8)
	var ramp := Forms._rank(Forms._cloth_of(original, Forms.ORIGINAL.gojo.box, true))
	var arts := {}
	var seen: Array[Color] = []
	for id: String in ["run_torso", "run_arm", "run_far_arm", "run_leg", "run_long", "run_seat", "run_hood"]:
		arts[id] = _art(id)
		seen.append_array(Forms._cloth_of(arts[id], arts[id].get_used_rect(), false).filter(func(c: Color): return c.s > 0.36))
	var lut := Forms._curve(Forms._rank(seen), ramp)
	for id: String in arts:
		var img: Image = arts[id]
		for y in h:
			for x in w:
				var c := img.get_pixel(x, y)
				# The pale zipper and the skin keep their paint.
				if c.a > 0.0 and (c.v < 0.16 or c.h > 0.60 and c.h < 0.95 and (c.v < 0.45 or c.s > 0.36)): img.set_pixel(x, y, Color(lut[int(c.get_luminance() * 255.0)], c.a))
		img.save_png(folder.path_join("art/%s.png" % id))

func _pack() -> void:
	var sheet := Image.create_empty(1024, 832, false, Image.FORMAT_RGBA8)
	var boxes := PackedStringArray(); var spots := PackedStringArray()
	var pen := Vector2i(8, 8); var row := 0
	for id: String in PIECES:
		var art := _art(id)
		var box := art.get_used_rect().grow(4)
		if pen.x + box.size.x + 8 > sheet.get_width(): pen = Vector2i(8, pen.y + row + 8); row = 0
		if pen.y + box.size.y > sheet.get_height(): push_error("Sheet too small for " + id)
		sheet.blit_rect(art, box, pen)
		boxes.append("&\"%s\": Rect2i(%d, %d, %d, %d)" % [id, box.position.x, box.position.y, box.size.x, box.size.y])
		spots.append("&\"%s\": Vector2i(%d, %d)" % [id, pen.x, pen.y])
		pen.x += box.size.x + 8; row = maxi(row, box.size.y)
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
