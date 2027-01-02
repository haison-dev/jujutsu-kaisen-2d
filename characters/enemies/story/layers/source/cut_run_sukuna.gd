extends "res://tools/figure/cutter.gd"

# Pack source/art/run_sukuna/art separately from the standing and combat sheet.
const Skins := preload("res://characters/yuji/skins.gd")
const HEAD := [640,0, 1040,0, 1040,267, 984,312, 952,336, 942,378, 919,373, 878,352,
	840,328, 818,313, 811,284, 797,289, 779,275, 759,300, 749,276, 731,242,
	717,243, 723,230, 695,235, 705,216, 673,202, 683,199, 655,185]
const HOOD := [470,169, 644,161, 673,200, 755,237, 802,258, 855,322, 881,351,
	882,367, 869,379, 862,393, 835,409, 807,418, 781,422, 760,419, 748,414,
	750,405, 724,389, 697,368, 669,339, 643,313, 613,294, 591,287, 574,286, 558,289, 540,296, 499,286]
const TORSO := [524,428, 574,441, 599,418, 614,385, 622,342, 612,296, 648,300, 819,355, 866,371,
	886,385, 886,412, 866,453, 832,488, 792,517, 765,570, 707,610, 690,618, 666,614,
	643,612, 611,621, 565,641, 528,657, 504,656, 459,642, 436,636, 413,625, 415,608, 445,548, 486,480]
const ARM := [258,493, 346,276, 486,276, 522,305, 545,295, 568,286, 591,286, 612,302,
	620,330, 619,362, 609,396, 593,424, 575,441, 517,430, 464,458, 409,546, 418,584,
	406,613, 403,640, 293,646, 283,543]
const FAR_ARM := [791,516, 827,488, 865,447, 879,412, 905,410, 937,385, 975,316,
	1094,316, 1094,544, 960,628, 895,605]
const LEG := [411,693, 418,725, 430,753, 453,775, 483,790, 523,802, 568,808, 603,812,
	653,826, 698,810, 752,824, 753,845, 808,894, 819,948, 836,952, 865,932,
	911,893, 953,866, 989,851, 955,784, 926,642, 886,597, 750,597, 685,620,
	662,614, 643,615, 611,623, 570,641, 529,658, 495,662, 442,635, 424,645]
const FOOT := [883,920, 919,887, 952,865, 979,918, 1029,917, 1052,957, 1199,988,
	1200,1160, 896,1163, 895,970, 920,971]
const BACK_LEG := [162,935, 160,859, 246,804, 306,787, 377,699, 412,700, 422,736,
	435,758, 456,776, 484,791, 523,803, 565,810, 588,812, 336,984, 228,1017, 191,993, 173,972]
const BACK_FOOT := [4,938, 145,920, 161,934, 167,960, 177,978, 191,993, 170,1048, 111,1110, 82,1182, 4,1183]

func _init() -> void:
	open("run_sukuna/run_sukuna.png")
	folder = folder.path_join("art")
	FileAccess.open(folder.path_join(".gdignore"), FileAccess.WRITE).close()
	folder = folder.path_join("run_sukuna")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder.path_join("art")))
	var pixels := src.get_data()
	for i in range(3, pixels.size(), 4):
		if pixels[i] < 10: pixels[i] = 0
		elif pixels[i] > 242: pixels[i] = 255
	src.set_data(w, h, false, Image.FORMAT_RGBA8, pixels)
	line = 5.0
	_cut_collar()
	line = 7.0
	_cut_jacket()
	_cut_legs()
	quit()

func _cut_collar() -> void:
	var face := P(HEAD)
	_save("head", face, func(_p: Vector2, c: Color): return c)
	_save("hood", P(HOOD), func(p: Vector2, c: Color):
		if Geometry2D.is_point_in_polygon(p, face): return Color("451625") if p.x < 747 else Color("a4533d")
		return c)
	# RUN uses the chin and hood anchors of the guard drawing.
	for id in ["hood", "head"]:
		var path := folder.path_join("art/%s.png" % id)
		var img := Image.load_from_file(path)
		var box := img.get_used_rect()
		var at := Vector2i((Vector2(box.position) - Vector2(656, 371)) * 1.17 + Skins.HOOD)
		var crop := img.get_region(box)
		crop.resize(roundi(box.size.x * 1.17), roundi(box.size.y * 1.17), Image.INTERPOLATE_BILINEAR)
		img.fill(Color(INK, 0))
		img.blit_rect(crop, Rect2i(Vector2i.ZERO, crop.get_size()), at)
		img.save_png(path)

func _cut_jacket() -> void:
	var sleeve := P(ARM)
	var hood := P(HOOD)
	var back := P([482,383, 491,342, 505,312, 522,285, 549,267, 594,251, 647,263, 691,312, 820,367, 774,436, 585,469, 517,513, 469,524, 473,477, 475,435])
	var hem := P([504,660, 563,641, 611,620, 650,610, 703,613, 699,636, 613,656, 553,662])
	var seam := P([611,302, 620,330, 619,362, 609,396, 593,424, 575,441])
	var fold := P([475,517, 480,477, 481,435, 488,383, 497,344, 511,314, 528,290, 554,273, 594,258])
	_save("run_torso", [P(TORSO), back, hem], func(p: Vector2, c: Color):
		if Geometry2D.is_point_in_polygon(p, hem): return CLOTH
		if Geometry2D.is_point_in_polygon(p, hood) or Geometry2D.is_point_in_polygon(p, sleeve):
			return CLOTH_LIT if _line(p, fold) < 12.0 else CLOTH
		if c.a < 0.1 and Geometry2D.is_point_in_polygon(p, back): return CLOTH_LIT if _line(p, fold) < 12.0 else CLOTH
		return c)
	_save("run_arm", sleeve, func(p: Vector2, c: Color):
		if _line(p, seam) < 3.5: return INK
		if Geometry2D.is_point_in_polygon(p, hood): return CLOTH_LIT
		return c, Skins.RUN.shoulder[1])
	var far_arm := P(FAR_ARM)
	_save("run_far_arm", [far_arm, _disc(Skins.RUN.shoulder[0], 58.0)], func(p: Vector2, c: Color):
		return c if Geometry2D.is_point_in_polygon(p, far_arm) else CLOTH)

func _cut_legs() -> void:
	var leg := P(LEG)
	var thigh := P([421,692, 450,629, 517,601, 603,599, 680,603, 721,620, 662,682])
	var hip := _disc(Skins.RUN.origin, 105.0)
	var sock := P([846,889, 918,836, 978,928, 909,969])
	var shoe := P(FOOT)
	_save("run_foot", [shoe, sock], func(p: Vector2, c: Color):
		return c if Geometry2D.is_point_in_polygon(p, shoe) else Color("2b2835"))
	# Use the leading thigh to fill the hidden side of the bent knee, blending
	# the visible trailing calf back into the folds along the same seam.
	var calf := P(BACK_LEG)
	for id in ["run_leg", "run_far_leg"]:
		_save(id, [leg, hip, thigh], func(p: Vector2, c: Color):
			if not Geometry2D.is_point_in_polygon(p, leg): return CLOTH
			if id == "run_leg" or p.y < 687 or p.x < 766: return c
			var from := Vector2(127, 986) + (p - Skins.RUN.ankle[0]).rotated(1.35) * 1.09
			if not Geometry2D.is_point_in_polygon(from, calf): return c
			var fabric := src.get_pixelv(Vector2i(from))
			var mix := smoothstep(687.0, 783.0, p.y) * smoothstep(766.0, 842.0, p.x)
			return Color(c.lerp(fabric, mix * fabric.a), c.a))
	var foot := P(BACK_FOOT)
	var cuff := P([847,884, 918,838, 965,925, 988,958, 1002,1008, 968,1041, 934,1028, 919,992, 895,959])
	var boot := P([826,837, 1178,837, 1208,1166, 868,1166])
	var sole := Transform2D(Vector2(224,-143), Vector2(0,-146), Vector2(958,1132))
	var heel := Transform2D(Vector2(-8,212), Vector2(94,30), Vector2(68,955)) * sole.affine_inverse()
	_save("run_far_foot", [boot, cuff], func(p: Vector2, _c: Color):
		var from := heel * p
		var inside := Geometry2D.is_point_in_polygon(p, cuff)
		var fabric := Color("171622").lerp(Color("36354a"), smoothstep(0.0, 42.0, p.x - 0.48 * p.y - 449.0))
		if Geometry2D.is_point_in_polygon(from, foot):
			var pixel := src.get_pixelv(Vector2i(from))
			if inside: return fabric.lerp(pixel, pixel.a * smoothstep(945.0, 970.0, p.y + (p.x - 970.0) * 0.5))
			if p.x > 913 and p.y > 915 and not inside: return pixel
		return fabric if inside else Color.TRANSPARENT)
