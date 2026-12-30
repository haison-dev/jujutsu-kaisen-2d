extends "res://tools/figure/cutter.gd"
# Dresses the finished limbs of Yuji and Megumi as Gojo or Sukuna. Every move keeps its own whole painting:
# The head, collar and the standing figure come from the original art. Gojo's run is cut by cut_gojo_run.gd, after this.
# Usage: --headless --audio-driver Dummy --script res://characters/figure/source/cut_forms.gd -- gojo yuji
# Second word: yuji, megumi, stand (both standing sets), own (head, collar, whole figure), then jacket.
const Atlas := preload("res://characters/figure/part_atlas.gd")
const DEST := "res://characters/figure/forms/"
const SHEETS := {"yuji": "res://characters/yuji/parts", "megumi": "res://characters/megumi/parts", "stand": "res://characters/figure/stand_parts"}
const ORIGINAL := {
	"gojo": {"file": "res://characters/npcs/campus_npcs.png", "box": Rect2i(30, 26, 410, 852), "flip": 0},
	"sukuna": {"file": "res://characters/enemies/skins/sukuna.png", "box": Rect2i(84, 0, 328, 530), "flip": 512}}
# Outlines in the original paintings, both facing right.
const HEAD := {
	"gojo": [30,26,440,26,440,300,332,300,319,312,310,324,299,335,291,339,277,338,258,331,239,324,223,315,216,299,207,300,198,305,192,309,180,303,155,297,30,300],
	"sukuna": [367,0,107,0,107,142,183,150,194,152,203,162,208,164,216,161,220,156,223,162,229,168,244,177,262,185,269,189,281,190,288,183,294,175,317,169,325,142,367,119]}
const COLLAR := {
	"gojo": [127,293,155,296,180,303,193,310,216,298,239,324,277,338,291,339,310,325,344,322,310,371,294,387,270,389,246,382,222,375,186,361,155,356,146,354],
	"sukuna": [302,169,288,184,262,186,229,168,220,156,203,162,171,143,141,163,150,201,159,200,167,197,175,196,185,199,197,204,215,213,227,219,243,223,258,223,270,221,282,216,291,209,295,202,304,193]}
# Behind the jaw, where the original hides the inside of the collar.
const THROAT := {
	"gojo": [160,304,196,300,250,318,300,318,300,346,268,352,214,342,170,326],
	"sukuna": [180,152,225,152,285,172,290,186,262,196,214,186,186,170]}
# The torn sleeve of Sukuna, laid over the near shoulder of every pose.
const TEAR := [138,204,148,199,160,201,172,206,181,214,187,229,180,231,170,225,158,220,147,219,139,214]
# Jackets closed up to the neck, which Yuji borrows. His own leave a slit under the hood.
const JACKETS := {"run": "megumi", "guard": "megumi", "punch": "megumi", "power": "megumi", "kick": "megumi", "stand": "stand"}
var form := ""
var look: Image
var ramp: Array[Color] = [] # Cloth of the original by brightness rank.

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	form = args[0]
	look = Image.new()
	var error := look.load_png_from_buffer(FileAccess.get_file_as_bytes(ORIGINAL[form].file))
	assert(error == OK)
	look.convert(Image.FORMAT_RGBA8)
	if ORIGINAL[form].flip:
		look = look.get_region(Rect2i(0, 0, ORIGINAL[form].flip, look.get_height()))
		look.flip_x()
	DirAccess.make_dir_absolute(ProjectSettings.globalize_path(DEST))
	if args[1] == "own": _own()
	elif args[1] == "jacket": _jackets()
	else:
		ramp = _rank(_cloth_of(look, ORIGINAL[form].box, true))
		_dress(args[1])
	quit()

# Purple cloth only: no ink, skin, leather or hair.
static func _is_cloth(c: Color) -> bool:
	return c.a > 0.98 and c.h > 0.62 and c.h < 0.90 and c.s > 0.16 and c.v < 0.72

static func _cloth_of(img: Image, box: Rect2i, body_only: bool) -> Array[Color]:
	var found: Array[Color] = []
	var top := box.position.y + int(box.size.y * 0.42) if body_only else box.position.y
	var bottom := box.position.y + int(box.size.y * 0.86) if body_only else box.end.y
	for y in range(top, bottom, 2):
		for x in range(box.position.x, box.end.x, 2):
			var c := img.get_pixel(x, y)
			if _is_cloth(c): found.append(c)
	return found

const STEPS := 24
# Mean colour of each brightness band, darkest first.
static func _rank(colors: Array[Color]) -> Array[Color]:
	colors.sort_custom(func(a: Color, b: Color): return a.get_luminance() < b.get_luminance())
	var out: Array[Color] = []
	for i in STEPS:
		var from := colors.size() * i / STEPS
		var to := maxi(from + 1, colors.size() * (i + 1) / STEPS)
		var sum := Vector3.ZERO
		for k in range(from, to): sum += Vector3(colors[k].r, colors[k].g, colors[k].b)
		sum /= to - from
		out.append(Color(sum.x, sum.y, sum.z))
	return out

# Brightness of the wearer's cloth to the colour the original has at the same place in its range.
# Only three points are matched, so the grain of the painting is never pulled apart into blotches.
static func _curve(own: Array[Color], ramp: Array[Color]) -> PackedColorArray:
	var marks: Array[Vector2] = [Vector2(0.03, 0.025)]
	for k: int in [2, STEPS / 2, STEPS - 2]: marks.append(Vector2(own[k].get_luminance(), ramp[k].get_luminance()))
	var lut := PackedColorArray()
	lut.resize(256)
	for i in 256:
		var l := i / 255.0
		var k := 1
		while k < marks.size() - 1 and l > marks[k].x: k += 1
		var a := marks[k - 1]
		var b := marks[k]
		var goal := maxf(0.0, a.y + (l - a.x) * minf((b.y - a.y) / maxf(b.x - a.x, 0.001), 1.7))
		lut[i] = _tone(goal, ramp)
	return lut

# The original's own hue at this brightness.
static func _tone(l: float, ramp: Array[Color]) -> Color:
	var low := ramp[0]
	var k := 0
	while k < STEPS - 1 and ramp[k].get_luminance() < l: k += 1
	if k == 0: return INK.lerp(low, clampf(l / low.get_luminance(), 0.0, 1.0))
	var from := ramp[k - 1].get_luminance()
	return ramp[k - 1].lerp(ramp[k], clampf((l - from) / maxf(ramp[k].get_luminance() - from, 0.001), 0.0, 1.0))

func _dress(which: String) -> void:
	var sheet: Atlas = load(SHEETS[which] + ".tres")
	var img := Image.new()
	img.load_png_from_buffer(FileAccess.get_file_as_bytes(SHEETS[which] + ".png"))
	img.convert(Image.FORMAT_RGBA8)
	var out := Image.create_empty(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8)
	# Every picture set has its own purple. Bring each one to the original.
	var groups := {}
	for part: StringName in sheet.boxes:
		var id := String(part)
		if which == "stand" and not (id.begins_with("yuji") or id.begins_with("megumi")): continue
		if "head" in id: continue
		var group := id.get_slice("_", 0)
		if not groups.has(group): groups[group] = []
		groups[group].append(part)
	for group: String in groups:
		var cloth: Array[Color] = []
		for part: StringName in groups[group]: cloth.append_array(_cloth_of(img, Rect2i(sheet.region(part)), false))
		var lut := _curve(_rank(cloth), ramp) if cloth.size() > STEPS * 4 else PackedColorArray()
		for part: StringName in groups[group]:
			var id := String(part)
			var piece := img.get_region(Rect2i(sheet.region(part)))
			if "shoe" in id or "foot" in id: _shoe(piece, "megumi" in id or which == "megumi")
			else:
				if "torso" in id or "hood" in id: _buttons(piece, form == "gojo" or not "hood" in id)
				_suit(piece, lut, "arm" in id, form == "sukuna" and ("hood" in id or id == "yuji_torso"))
			out.blit_rect(piece, Rect2i(Vector2i.ZERO, piece.get_size()), Vector2i(sheet.spots[part]))
	out.save_png(DEST + "%s_%s.png" % [form, which])
	print(form, " ", which, " ", out.get_size())

static func _red(c: Color) -> bool:
	return (c.h > 0.92 or c.h < 0.028) and c.s > 0.55 and c.v > 0.12

static func _skin(c: Color) -> bool:
	return c.h < 0.14 and c.s > 0.12 and c.v > 0.42

func _suit(piece: Image, lut: PackedColorArray, arm: bool, keep_red: bool) -> void:
	for y in piece.get_height():
		for x in piece.get_width():
			var c := piece.get_pixel(x, y)
			if c.a <= 0.0: continue
			var red := _red(c)
			if red and keep_red: continue
			if red:
				# The band turns into the plain hem of the sleeve.
				var l := clampf(c.v * 0.22, 0.0, 1.0)
				piece.set_pixel(x, y, Color(lut[int(l * 255)] if lut else c, c.a))
			elif arm and _skin(c): continue
			elif c.h > 0.60 and c.h < 0.95 or c.s < 0.16 or c.v < 0.16:
				if lut: piece.set_pixel(x, y, Color(lut[int(clampf(c.get_luminance(), 0.0, 1.0) * 255)], c.a))

static func _brown(c: Color) -> bool:
	return c.a > 0.5 and (c.h < 0.07 or c.h > 0.93) and c.s > 0.3 and c.s < 0.80 and c.v > 0.11 and c.v < 0.6

# The largest brown patch is the sole. The laces share its colour but are thin strokes apart from it.
func _sole(piece: Image) -> Dictionary:
	var best := {}
	var seen := {}
	for y in piece.get_height():
		for x in piece.get_width():
			var first := Vector2i(x, y)
			if seen.has(first) or not _brown(piece.get_pixelv(first)): continue
			var patch := {first: true}
			seen[first] = true
			var stack: Array[Vector2i] = [first]
			while stack:
				var p: Vector2i = stack.pop_back()
				for way: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
					var q := p + way
					if seen.has(q) or not Rect2i(Vector2i.ZERO, piece.get_size()).has_point(q) or not _brown(piece.get_pixelv(q)): continue
					seen[q] = true
					patch[q] = true
					stack.append(q)
			if patch.size() > best.size(): best = patch
	return best

func _shoe(piece: Image, boots: bool) -> void:
	var sole := _sole(piece) if boots and form == "sukuna" else {}
	for y in piece.get_height():
		for x in piece.get_width():
			var c := piece.get_pixel(x, y)
			if c.a <= 0.0: continue
			var warm := (c.h < 0.17 or c.h > 0.92) and c.s > 0.35
			if form == "gojo":
				var l := c.v if warm else c.v * 0.8
				var t := smoothstep(0.55, 1.0, l)
				var leather := Color8(15, 13, 19).lerp(Color8(36, 33, 45), smoothstep(0.10, 0.75, l)).lerp(Color8(86, 80, 100), t * t)
				piece.set_pixel(x, y, Color(leather, c.a))
			elif sole.has(Vector2i(x, y)):
				# The brown sole of the boot becomes the pale sole of his trainers.
				piece.set_pixel(x, y, Color(Color8(120, 104, 112).lerp(Color8(238, 226, 222), smoothstep(0.12, 0.26, c.v)), c.a))
			elif boots and warm:
				piece.set_pixel(x, y, Color(Color.from_hsv(0.99, clampf(c.s * 0.92, 0.0, 0.86), c.v * 0.90), c.a))

# Gold on the jacket: close the cloth over it from the pixels around.
func _buttons(piece: Image, remove: bool) -> void:
	if not remove: return
	var size := piece.get_size()
	var hole := {}
	for y in size.y:
		for x in size.x:
			var c := piece.get_pixel(x, y)
			if c.a > 0.5 and c.h > 0.06 and c.h < 0.18 and c.s > 0.45 and c.v > 0.35:
				for dy in range(-5, 6):
					for dx in range(-5, 6):
						if dx * dx + dy * dy > 26: continue
						var p := Vector2i(x + dx, y + dy)
						if Rect2i(Vector2i.ZERO, size).has_point(p) and piece.get_pixelv(p).a > 0.98: hole[p] = true
	for p: Vector2i in hole:
		var sum := Vector3.ZERO
		var weight := 0.0
		# Folds run down the jacket, so the cloth above and below counts most.
		for way: Array in [[Vector2i(0, -1), 3.0], [Vector2i(0, 1), 3.0], [Vector2i(-1, 0), 1.0], [Vector2i(1, 0), 1.0]]:
			for step in range(1, 40):
				var q: Vector2i = p + way[0] * step
				if not Rect2i(Vector2i.ZERO, size).has_point(q): break
				if hole.has(q): continue
				var c := piece.get_pixelv(q)
				if c.a < 0.9: break
				var g: float = way[1] / (step * step)
				sum += Vector3(c.r, c.g, c.b) * g
				weight += g
				break
		if weight > 0.0: hole[p] = Color(sum.x / weight, sum.y / weight, sum.z / weight)
	for p: Vector2i in hole:
		if hole[p] is Color: piece.set_pixelv(p, hole[p])

# The painting of Gojo is short in the leg. Rows of the jacket and the trousers are drawn out, smoothly at both ends.
# Head, collar and boots keep their size. Entries: first row, last row, how much longer.
const TALLER := [[392.0, 570.0, 0.06], [585.0, 792.0, 0.28]]
const TALLER_FADE := 24.0
static func taller(img: Image) -> Image:
	var rows := PackedFloat32Array() # Source row of every new row.
	var at := 0.0
	while at <= img.get_height() - 1.0:
		rows.append(at)
		var grow := 1.0
		for part: Array in TALLER: grow += part[2] * smoothstep(part[0], part[0] + TALLER_FADE, at) * (1.0 - smoothstep(part[1] - TALLER_FADE, part[1], at))
		at += 1.0 / grow
	var out := Image.create_empty(img.get_width(), rows.size(), false, Image.FORMAT_RGBA8)
	for y in rows.size():
		var top := int(rows[y])
		var share := rows[y] - top
		for x in img.get_width():
			var a := img.get_pixel(x, top)
			var b := img.get_pixel(x, mini(top + 1, img.get_height() - 1))
			var c := a.lerp(b, share)
			# A clear pixel must not lend its colour to the edge.
			if a.a == 0.0: c = Color(b, c.a)
			elif b.a == 0.0: c = Color(a, c.a)
			out.set_pixel(x, y, c)
	return out

# Head, collar and the standing figure, at the size of the original.
func _own() -> void:
	var box: Rect2i = ORIGINAL[form].box
	var cuts := {}
	cuts.head = _cut(P(HEAD[form]), box, PackedVector2Array())
	cuts.collar = _cut(P(COLLAR[form]), box, P(THROAT[form]))
	if form == "sukuna": cuts.tear = _cut(P(TEAR), box, PackedVector2Array())
	var pieces := {}
	var whole := taller(look) if form == "gojo" else look
	cuts.figure = whole.get_region(Rect2i(box.position, box.size + Vector2i(0, whole.get_height() - look.get_height())))
	for key: String in cuts:
		var used: Rect2i = cuts[key].get_used_rect().grow(2).intersection(Rect2i(Vector2i.ZERO, cuts[key].get_size()))
		pieces[key] = [cuts[key].get_region(used), Rect2i(used.position + box.position, used.size)]
	_pack(DEST + form, pieces, 1.0)

func _jackets() -> void:
	var pieces := {}
	for id: String in JACKETS:
		var sheet: Atlas = load(SHEETS[JACKETS[id]] + ".tres")
		var img := Image.new()
		img.load_png_from_buffer(FileAccess.get_file_as_bytes(DEST + "%s_%s.png" % [form, JACKETS[id]]))
		var part := "megumi_torso" if id == "stand" else id + "_torso"
		pieces[id] = [img.get_region(Rect2i(sheet.region(part))), sheet.boxes[part]]
	_pack(DEST + form + "_jackets", pieces, 0.5)

func _pack(path: String, pieces: Dictionary, zoom: float) -> void:
	var pen := 8
	var tall := 0
	var boxes := PackedStringArray()
	var spots := PackedStringArray()
	for piece: Array in pieces.values():
		tall = maxi(tall, piece[0].get_height())
		pen += piece[0].get_width() + 16
	var out := Image.create_empty(pen, tall + 16, false, Image.FORMAT_RGBA8)
	pen = 8
	for key: String in pieces:
		var box: Rect2i = pieces[key][1]
		var piece: Image = pieces[key][0]
		boxes.append('&"%s": Rect2i(%d, %d, %d, %d)' % [key, box.position.x, box.position.y, box.size.x, box.size.y])
		spots.append('&"%s": Vector2i(%d, 8)' % [key, pen])
		out.blit_rect(piece, Rect2i(Vector2i.ZERO, piece.get_size()), Vector2i(pen, 8))
		pen += piece.get_width() + 16
	out.save_png(path + ".png")
	var text := '[gd_resource type="Resource" load_steps=3 format=3]\n\n'
	text += '[ext_resource type="Script" path="res://characters/figure/part_atlas.gd" id="atlas"]\n'
	text += '[ext_resource type="Texture2D" path="%s.png" id="sheet"]\n\n' % path
	text += '[resource]\nscript = ExtResource("atlas")\ntexture = ExtResource("sheet")\nzoom = %.1f\n' % zoom
	text += "boxes = Dictionary[StringName, Rect2i]({\n" + ",\n".join(boxes) + "\n})\n"
	text += "spots = Dictionary[StringName, Vector2i]({\n" + ",\n".join(spots) + "\n})\n"
	FileAccess.open(path + ".tres", FileAccess.WRITE).store_string(text)
	print(path, " ", out.get_size())

func _cut(mask: PackedVector2Array, box: Rect2i, under: PackedVector2Array) -> Image:
	var out := Image.create_empty(box.size.x, box.size.y, false, Image.FORMAT_RGBA8)
	for y in box.size.y:
		for x in box.size.x:
			var p := Vector2(box.position) + Vector2(x + 0.5, y + 0.5)
			var c := look.get_pixel(box.position.x + x, box.position.y + y)
			if Geometry2D.is_point_in_polygon(p, mask):
				# Feather the cut itself, never the painted outline.
				var edge := clampf(_line(p, _closed(mask)) + 0.4, 0.0, 1.0)
				out.set_pixel(x, y, Color(c, c.a * edge))
			if under and Geometry2D.is_point_in_polygon(p, under):
				out.set_pixel(x, y, INK.blend(out.get_pixel(x, y)))
	return out

func _closed(mask: PackedVector2Array) -> PackedVector2Array:
	var ring := mask.duplicate()
	ring.append(mask[0])
	return ring
