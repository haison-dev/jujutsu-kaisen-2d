extends SceneTree

# A form painted over the run of a class must keep its canvas, limbs and bare fists, so the cuts and joints of the class still fit.
# godot --headless --script res://tools/figure/check_overlay.gd -- yuji <picture.png>
# Without arguments it checks its own rules on the class pictures.
const LIMIT := 6.0 # Pixels an outline may move.
const COVER := 0.98 # Share of the outline held to that limit. The rest allows for folds and laces.
const FIST_COVER := 0.75 # Skin left on each fist, beside the class.
const FIST := 80.0
const Yuji := preload("res://characters/yuji/source/cut_run.gd")
const Megumi := preload("res://characters/megumi/source/cut_run.gd")
const RUN := preload("res://characters/yuji/skins.gd").RUN
# Megumi is painted over Yuji's run at this size and place, as in his cut_run.gd.
const FIT := {"yuji": [1.0, Vector2.ZERO], "megumi": [1.0085, Vector2(14.5, 25.5)]}
const HEAD := {"yuji": [Yuji.HEAD, []], "megumi": [Megumi.HEAD, Megumi.COLLAR]}
const LIMBS := {"tay gần": Yuji.ARM, "tay xa": Yuji.FAR_ARM, "chân": Yuji.LEG, "giày": Yuji.FOOT, "thân": Yuji.TORSO}
const NECK := 40.0 # Around the head and collar the form has its own shape.
var failures := 0

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() == 2 and FIT.has(args[0]):
		var picture := Image.load_from_file(args[1])
		var problems: Array[String] = ["Không mở được " + args[1]] if picture == null else compare(args[0], source_of(args[0]), picture)
		for problem in problems: _fail(problem)
	elif args.is_empty(): _check_rules()
	else: _fail("Cách dùng: -- yuji|megumi <tranh.png>")
	if failures == 0: print("OK: %s" % ("outline and fists keep the class pose" if args else "overlay rules accept the class and reject a moved, resized or pocketed copy"))
	quit(int(failures > 0))

func _fail(problem: String) -> void:
	failures += 1
	push_error(problem)

func source_of(who: String) -> Image:
	return Image.load_from_file("res://characters/%s/source/run.png" % who)

func compare(who: String, old: Image, new: Image) -> Array[String]:
	var found: Array[String] = []
	if old.get_size() != new.get_size():
		found.append("Khổ tranh %s, phải đúng %s" % [new.get_size(), old.get_size()])
		return found
	var w := old.get_width()
	var before := _outline(old)
	var after := _outline(new)
	var to_new := _distance(after, w)
	var to_old := _distance(before, w)
	for limb: String in LIMBS:
		var shape := _place(who, LIMBS[limb])
		var away := maxf(_spread(who, shape, before, to_new, w), _spread(who, shape, after, to_old, w))
		print("%s · %s lệch %.1f px" % [who, limb, away])
		if away > LIMIT: found.append("%s lệch %.1f px, tối đa %.0f" % [limb, away, LIMIT])
	for side in 2:
		var center: Vector2 = RUN.wrist[side] + RUN.hand[side] * FIST * 0.6
		center = center * FIT[who][0] + FIT[who][1]
		var share := float(_skin(new, center)) / maxi(_skin(old, center), 1)
		print("%s · nắm tay %s còn %d%%" % [who, ["xa", "gần"][side], roundi(share * 100.0)])
		if share < FIST_COVER: found.append("Nắm tay %s bị che, còn %d%% da" % [["xa", "gần"][side], roundi(share * 100.0)])
	return found

func _place(who: String, flat: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in flat.size() / 2: out.append(Vector2(flat[i * 2], flat[i * 2 + 1]) * (FIT[who][0] if flat not in HEAD[who] else 1.0) + (FIT[who][1] if flat not in HEAD[who] else Vector2.ZERO))
	return out

# Paper reaches in from the border. One pixel marks the edge of the figure.
func _outline(picture: Image) -> PackedByteArray:
	picture.convert(Image.FORMAT_RGB8)
	var w := picture.get_width()
	var h := picture.get_height()
	var raw := picture.get_data()
	var paper := [raw[15 * w + 15], raw[15 * w + 16], raw[15 * w + 17]]
	var out := PackedByteArray()
	out.resize(w * h)
	var stack := PackedInt32Array([0, w - 1, w * (h - 1), w * h - 1])
	var seen := PackedByteArray()
	seen.resize(w * h)
	while not stack.is_empty():
		var i := stack[-1]
		stack.resize(stack.size() - 1)
		if seen[i]: continue
		seen[i] = 1
		if absi(raw[i * 3] - paper[0]) + absi(raw[i * 3 + 1] - paper[1]) + absi(raw[i * 3 + 2] - paper[2]) > 120:
			out[i] = 1
			continue
		var x := i % w
		if x > 0 and not seen[i - 1]: stack.append(i - 1)
		if x < w - 1 and not seen[i + 1]: stack.append(i + 1)
		if i >= w and not seen[i - w]: stack.append(i - w)
		if i < w * (h - 1) and not seen[i + w]: stack.append(i + w)
	return out

func _distance(edge: PackedByteArray, w: int) -> PackedFloat32Array:
	var far := PackedFloat32Array()
	far.resize(edge.size())
	for i in edge.size(): far[i] = 0.0 if edge[i] else 999.0
	for i in range(w + 1, edge.size()):
		far[i] = minf(far[i], minf(minf(far[i - 1], far[i - w]) + 1.0, minf(far[i - w - 1], far[i - w + 1]) + 1.414))
	for i in range(edge.size() - w - 2, -1, -1):
		far[i] = minf(far[i], minf(minf(far[i + 1], far[i + w]) + 1.0, minf(far[i + w + 1], far[i + w - 1]) + 1.414))
	return far

func _spread(who: String, shape: PackedVector2Array, edge: PackedByteArray, far: PackedFloat32Array, w: int) -> float:
	var box := Rect2(shape[0], Vector2.ZERO)
	for p in shape: box = box.expand(p)
	box = box.grow(12.0)
	var heads: Array[PackedVector2Array] = []
	for flat: Array in HEAD[who]:
		if flat: heads.append(Geometry2D.offset_polygon(_place(who, flat), NECK)[0])
	var near: PackedVector2Array = Geometry2D.offset_polygon(shape, 12.0)[0]
	var values := PackedFloat32Array()
	for y in range(maxi(int(box.position.y), 0), mini(int(box.end.y), edge.size() / w)):
		for x in range(maxi(int(box.position.x), 0), mini(int(box.end.x), w)):
			if not edge[y * w + x]: continue
			var p := Vector2(x, y)
			if not Geometry2D.is_point_in_polygon(p, near): continue
			if heads.any(func(head: PackedVector2Array) -> bool: return Geometry2D.is_point_in_polygon(p, head)): continue
			values.append(far[y * w + x])
	if values.is_empty(): return 0.0
	values.sort()
	return values[mini(int(values.size() * COVER), values.size() - 1)]

func _skin(picture: Image, center: Vector2) -> int:
	var count := 0
	for y in range(maxi(int(center.y - FIST), 0), mini(int(center.y + FIST), picture.get_height())):
		for x in range(maxi(int(center.x - FIST), 0), mini(int(center.x + FIST), picture.get_width())):
			var c := picture.get_pixel(x, y)
			if c.r > 0.75 and c.r > c.g and c.g > c.b and c.r - c.b > 0.15 and c.r - c.b < 0.6: count += 1
	return count

func _check_rules() -> void:
	for who: String in FIT:
		var source := source_of(who)
		for problem in compare(who, source, source.duplicate()): _fail("Chặn nhầm tranh gốc %s: %s" % [who, problem])
		var paper := source.get_pixel(5, 5)
		var moved := Image.create_empty(source.get_width(), source.get_height(), false, Image.FORMAT_RGB8)
		moved.fill(paper)
		moved.blit_rect(source, Rect2i(Vector2i.ZERO, source.get_size()), Vector2i(12, 0))
		if compare(who, source, moved).is_empty(): _fail("Không chặn tranh %s bị dịch 12 px" % who)
		var bigger := source.duplicate() as Image
		bigger.resize(roundi(source.get_width() * 1.05), roundi(source.get_height() * 1.05))
		if compare(who, source, bigger.get_region(Rect2i(Vector2i.ZERO, source.get_size()))).is_empty(): _fail("Không chặn tranh %s bị phóng 5%%" % who)
		var pocketed := source.duplicate() as Image
		var hand: Vector2 = (RUN.wrist[1] + RUN.hand[1] * FIST * 0.6) * FIT[who][0] + FIT[who][1]
		pocketed.fill_rect(Rect2i(Vector2i(hand - Vector2.ONE * FIST), Vector2i.ONE * int(FIST * 2.0)), Color8(36, 25, 42))
		if compare(who, source, pocketed).is_empty(): _fail("Không chặn tranh %s bị che nắm tay" % who)
