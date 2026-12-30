extends "res://characters/megumi/source/base_cut.gd"
# Cuts Gojo's two run pictures. Each is painted over the run of its class, so jacket, sleeves, trousers and boots
# follow Yuji's approved cut and go into the same boxes of forms/gojo_<class>.png: joints and meshes stay the class's own.
# Only the head and the high collar have their own cut, packed in forms/gojo_run.png.
# Run after cut_forms.gd, which paints the whole sheet: --script res://characters/figure/source/cut_gojo_run.gd
const Megumi := preload("res://characters/megumi/source/cut_run.gd")
const Atlas := preload("res://characters/figure/part_atlas.gd")
const Forms := preload("res://characters/figure/source/cut_forms.gd")
const DEST := "res://characters/figure/forms/"
const LIMBS := ["run_torso", "run_arm", "run_far_arm", "run_leg", "run_foot"]
const INSIDE := Color8(24, 17, 28)
const SOCK := Color8(48, 41, 50)
const ZIP := Color8(172, 126, 184)
const CUTS := {
	"yuji": {"zoom": 1.0, "move": Vector2.ZERO, "zip": [690,580, 660,650],
		"head": [600,-5, 1100,-5, 1100,290, 975,312, 948,345, 915,372, 900,373, 885,367, 870,357, 858,347, 848,348, 840,354, 826,352, 808,346, 790,337,
			770,325, 755,315, 748,308, 742,297, 736,290, 728,277, 700,262, 600,262],
		"collar": [681,324, 686,316, 695,317, 702,290, 711,278, 738,289, 800,310, 858,345, 872,354, 881,366, 866,380, 846,398, 828,410, 806,412,
			798,420, 782,416, 779,409, 768,404, 750,396, 725,378, 705,360, 690,342]},
	"megumi": {"zoom": 1.0085, "move": Vector2(14.5, 25.5), "zip": [722,605, 690,681],
		"head": [600,-5, 1120,-5, 1120,340, 965,365, 945,398, 933,405, 920,404, 900,396, 885,388, 872,383, 866,384, 859,391, 848,390, 830,383,
			810,374, 790,364, 770,352, 762,346, 750,338, 745,326, 742,316, 736,304, 734,292, 715,276, 690,270, 600,270],
		"collar": [671,333, 679,329, 684,330, 685,295, 694,287, 712,288, 735,294, 800,330, 866,380, 885,388, 897,395, 906,411, 888,433, 865,445,
			840,450, 820,449, 816,441, 805,436, 780,425, 750,405, 720,380, 695,355, 682,346, 673,342]}}

func _init() -> void:
	dark = Color8(44, 31, 50); lit = Color8(98, 63, 110)
	cloth = 1.0
	var pieces := []
	for who: String in CUTS:
		_cut_run(who)
		_dye()
		_replace(who)
		for part: String in ["head", "collar"]: pieces.append([StringName(who + "_" + part), "run_" + part])
		for entry: Array in pieces: if entry.size() == 2: entry.append(_half(_art(entry[1])))
	_pack(pieces)
	quit()

func _art(id: String) -> Image:
	var img := Image.load_from_file(folder.path_join("art/%s.png" % id))
	img.convert(Image.FORMAT_RGBA8)
	return img

# Brings the cloth to the purple of the standing figure, so that nothing changes colour when he sets off.
func _dye() -> void:
	var original := Image.new()
	original.load_png_from_buffer(FileAccess.get_file_as_bytes(Forms.ORIGINAL.gojo.file))
	original.convert(Image.FORMAT_RGBA8)
	var ramp := Forms._rank(Forms._cloth_of(original, Forms.ORIGINAL.gojo.box, true))
	var arts := {}
	var cloth_seen: Array[Color] = []
	for id: String in ["run_torso", "run_arm", "run_far_arm", "run_leg", "run_collar"]:
		arts[id] = _art(id)
		cloth_seen.append_array(Forms._cloth_of(arts[id], arts[id].get_used_rect(), false).filter(func(c: Color): return c.v < 0.58 or c.s > 0.40))
	var lut := Forms._curve(Forms._rank(cloth_seen), ramp)
	for id: String in arts:
		var img: Image = arts[id]
		for y in h:
			for x in w:
				var c := img.get_pixel(x, y)
				# The pale zipper and the skin keep their paint.
				if c.a > 0.0 and (c.v < 0.16 or c.h > 0.60 and c.h < 0.95 and (c.v < 0.58 or c.s > 0.40)): img.set_pixel(x, y, Color(lut[int(c.get_luminance() * 255.0)], c.a))
		img.save_png(folder.path_join("art/%s.png" % id))

func _cut_run(who: String) -> void:
	var row: Dictionary = CUTS[who]
	zoom = row.zoom; move = row.move
	var picture := "gojo_run_%s.png" % who
	bg = PackedByteArray()
	if who == "yuji":
		open(picture)
		_key()
	else: start(Rect2(), picture)
	var head := P(row.head); var collar := P(row.collar); var zip := P(row.zip)
	line = 3.0
	_save("run_head", head, func(_p, _c): return null)
	_save("run_collar", collar, func(p: Vector2, _c): return INSIDE if inside(p, head) else null)
	line = 8.0
	# The back seen when the near arm swings forward. Yuji's own rises under his hood, which Gojo has not,
	# so both take the round back of Megumi, whose picture lies at 1.0085 and (14.5, 25.5) over Yuji's.
	var ridge := P(Megumi.BACK_LINE); var back := P(Megumi.BACK_LINE + [600,476, 655,440, 690,380])
	if who == "yuji":
		for line_of: PackedVector2Array in [ridge, back]:
			for i in line_of.size(): line_of[i] = (line_of[i] - CUTS.megumi.move) / CUTS.megumi.zoom
	var torso := T(Yuji.TORSO); var hem := T(Yuji.HEM); var leg := T(Yuji.LEG); var far := T(Yuji.FAR_ARM)
	_save("run_torso", [torso, back], func(p: Vector2, c: Color):
		if inside(p, hem):
			if _line(p, T([500,650, 600,649, 688,629, 706,604])) < 4.0: return INK
			var d := _line(p, zip)
			return ZIP if d < 8.0 else (INK if d < 12.0 else dark)
		if inside(p, torso) and not inside(p, head) and not inside(p, collar): return c
		if inside(p, torso) and not inside(p, back): return dark
		var d := _line(p, ridge)
		return INK if d < 4.0 else (lit if d > 7.0 and d < 17.0 else dark))
	_save("run_arm", T(Yuji.ARM), func(p: Vector2, _c):
		return INK if _line(p, T([606,296, 612,310, 620,340, 616,380, 602,412, 582,440])) < 3.5 else null, T([556,362])[0])
	var joint := T([838,440])[0]
	_save("run_far_arm", [far, _disc(joint, 50)], func(p: Vector2, c: Color):
		if inside(p, far): return c
		return INK if p.distance_to(joint) > 44.0 else dark)
	var hip := T([520,705])[0]; var top := T(Yuji.THIGH_TOP)
	_save("run_leg", [leg, _disc(hip, 107), top], func(p: Vector2, c: Color):
		if inside(p, leg): return INK if _line(p, T([833,943, 862,929, 902,898, 937,874, 988,849])) < 4.5 else c
		if inside(p, top): return INK if _line(p, T([500,602, 520,600, 612,601, 714,607])) < 5.0 else lit
		if p.y > hip.y - 15.0 or p.x > hip.x + 120.0: return Color.TRANSPARENT
		return INK if p.distance_to(hip) > 100.0 else dark)
	var foot := T(Yuji.FOOT)
	_save("run_foot", [foot, T(Yuji.SOCK)], func(p: Vector2, c: Color):
		if inside(p, foot): return c
		return INK if minf(_line(p, T([845,885, 902,958])), _line(p, T([925,835, 969,905]))) < 4.0 else SOCK)

# Lays the limbs over the class's own, box by box. Paint outside a box would be lost, so that stops the run.
func _replace(who: String) -> void:
	var atlas: Atlas = load("res://characters/%s/parts.tres" % who)
	var path := DEST + "gojo_%s.png" % who
	var sheet := Image.load_from_file(path)
	sheet.convert(Image.FORMAT_RGBA8)
	for id: String in LIMBS:
		var box: Rect2i = atlas.boxes[StringName(id)]
		var art := _art(id)
		var used := art.get_used_rect()
		var over := maxi(maxi(box.position.x - used.position.x, box.position.y - used.position.y), maxi(used.end.x - box.end.x, used.end.y - box.end.y))
		print(who, " ", id, " box ", box, " used ", used)
		if over > 0: push_error("%s %s leaves its box by %d px" % [who, id, over])
		sheet.blit_rect(_shrink(art, box), Rect2i(Vector2i.ZERO, box.size / 2), Vector2i(atlas.spots[StringName(id)]))
	sheet.save_png(path)

func _shrink(art: Image, box: Rect2i) -> Image:
	var piece := Image.create_empty(box.size.x, box.size.y, false, Image.FORMAT_RGBA8)
	piece.blit_rect(art, box, Vector2i.ZERO)
	piece.fix_alpha_edges()
	piece.resize(box.size.x / 2, box.size.y / 2, Image.INTERPOLATE_BILINEAR)
	return piece

func _half(art: Image) -> Array:
	var box := art.get_used_rect().grow(4).intersection(Rect2i(Vector2i.ZERO, art.get_size()))
	box = Rect2i(box.position / 2 * 2, Vector2i.ZERO).expand(box.end / 2 * 2)
	return [box, _shrink(art, box)]

func _pack(pieces: Array) -> void:
	var sheet := Image.create_empty(704, 256, false, Image.FORMAT_RGBA8)
	var boxes := ""; var spots := ""; var pen := 8
	for entry: Array in pieces:
		var box: Rect2i = entry[2][0]
		sheet.blit_rect(entry[2][1], Rect2i(Vector2i.ZERO, box.size / 2), Vector2i(pen, 8))
		boxes += "&\"%s\": Rect2i(%d, %d, %d, %d),\n" % [entry[0], box.position.x, box.position.y, box.size.x, box.size.y]
		spots += "&\"%s\": Vector2i(%d, 8),\n" % [entry[0], pen]
		pen += box.size.x / 2 + 8
	if pen > sheet.get_width(): push_error("Sheet too narrow: %d" % pen)
	sheet.save_png(DEST + "gojo_run.png")
	FileAccess.open(DEST + "gojo_run.tres", FileAccess.WRITE).store_string("""[gd_resource type="Resource" load_steps=3 format=3]

[ext_resource type="Script" path="res://characters/figure/part_atlas.gd" id="atlas"]
[ext_resource type="Texture2D" path="res://characters/figure/forms/gojo_run.png" id="sheet"]

[resource]
script = ExtResource("atlas")
texture = ExtResource("sheet")
zoom = 0.5
boxes = Dictionary[StringName, Rect2i]({
%s
})
spots = Dictionary[StringName, Vector2i]({
%s
})
""" % [boxes.trim_suffix(",\n"), spots.trim_suffix(",\n")])
