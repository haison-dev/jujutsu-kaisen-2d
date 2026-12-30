extends "res://tools/check_stand.gd"

const Rider := preload("res://characters/mounts/rider.gd")
const GojoRun := preload("res://characters/figure/gojo_run.gd")
const GojoStride := preload("res://characters/figure/gojo_stride.gd")
const RunPose := preload("res://characters/yuji/run_pose.gd")
const FORMS := ["outfit_gojo", "outfit_sukuna"]
var frames := 0
var expected := ""
var worn := 0
var worst := 0.0 # Largest bend away from a painted elbow or knee, in radians.
var worst_at := ""
var bent := [0.0, ""] # The same for the run of Gojo.
var runs := 0
var slip := 0.0 # Largest slide of a planted boot of Gojo between two frames, in picture pixels.
var sink := 0.0 # Fastest fall or rise of his hips, in picture pixels for a 72nd of the cycle.
var leap := 0.0 # Largest step of a boot between two frames.

func _run() -> void:
	# "-- --only=yuji" checks one class, so that two runs can share the work.
	var only := ""
	for arg in OS.get_cmdline_user_args(): if arg.begins_with("--only="): only = arg.trim_prefix("--only=")
	for i in CLASSES.size():
		if only and HEROES[i] != only: continue
		var actor := Preview.create(CLASSES[i], 1.0)
		var other := Preview.create(CLASSES[i], 1.8)
		root.add_child(actor)
		root.add_child(other)
		var fighter: Node2D = actor.fighter if actor is Preview.Megumi else actor
		var preview: Node2D = other.fighter if other is Preview.Megumi else other
		var initial := actor.transform
		for id in FORMS:
			var allowed: bool = CLASSES[i] in [Preview.Classes.YUJI, Preview.Classes.MEGUMI]
			_check(Preview.Form.supports(id, CLASSES[i]) == allowed, "Sai giới hạn lớp")
			expected = id if allowed else ""
			var before := _points(fighter)
			Preview.outfit(actor, id)
			_same(fighter, before, id)
			Preview.outfit(other, FORMS[1 - FORMS.find(id)])
			var sample: Pieces = preview._sets[preview.look]
			var suit := sample.form
			if allowed:
				_check(suit != null and suit.id != id, "Mặc nhầm hình đang xem")
				# Compare both skins at the start of the same breathing cycle.
				fighter.rest(0.0)
				_original(fighter._sets.stand, id)
				_run_arms(fighter, i, HEROES[i] + " " + id)
			else:
				_check(suit == null and not actor.has_meta(&"outfit"), "Hiện bộ sai lớp")
			for face in [-1, 1]:
				actor.transform = Transform2D(initial.x * face, initial.y, initial.origin)
				for hz in [30, 60, 120]:
					_transitions(fighter, i, hz, face)
			Preview.outfit(actor, "outfit_training")
			_check(sample.form == suit and (not suit or sample.form.id != id), "Đổi bộ đang mặc làm mất bản thử")
			for skin: Pieces in fighter._sets.values():
				_check(skin.form == null, "Gỡ ngoại trang còn mảnh")
				for part in skin.parts.values():
					_check(part.self_modulate.a == 1 and part.get_child_count() == 0 and part.texture == skin.atlas.texture, "Không khôi phục hình gốc")
				for side in 2:
					var mat: ShaderMaterial = skin.parts["arm" + str(side)].material
					_check(mat.get_shader_parameter("cuff") == skin.set_data.cuff[side], "Sai tay áo sau khi tháo")
					_check(mat.get_shader_parameter("palm") == skin.set_data.palm[side], "Sai tay sau khi tháo")
			Preview.outfit(actor, "")
			_ride(i, id)
		actor.free()
		other.free()
	print("Gập xa bản vẽ nhất: %.2f rad, %s" % [worst, worst_at])
	_check(runs > 0 or only in ["nobara", "panda"], "Chưa thử dáng chạy")
	print("Khớp chạy Gojo gập xa tranh nhất: %.2f rad, %s" % bent)
	print("Khung chạy đã đo: ", runs, " · giày Gojo trượt nhiều nhất %.2f, bước nhanh nhất %.1f, hông nhún nhanh nhất %.1f" % [slip, leap, sink])
	if failures == 0: print("OK: %d frames, %d Yuji + Megumi, Panda + Nobara rejected, 30/60/120 Hz, previews and mounts" % [frames, worn])
	quit(int(failures != 0))

# Every phase, including the wrap. Compare against the class in the same
# posture so a frozen backswing or a new bend of the sleeve cannot pass.
func _run_arms(fighter: Node2D, i: int, label: String) -> void:
	var actor := Preview.create(CLASSES[i], 1.0)
	root.add_child(actor)
	var bare: Node2D = actor.fighter if actor is Preview.Megumi else actor
	var peak := [0.0, 0.0]
	var drift := 0.0
	for frame in 37:
		var distance := Preview.Yuji.STRIDE if not frame else Preview.Yuji.STRIDE / 36.0
		bare.run(distance, Vector2.RIGHT)
		fighter.run(distance, Vector2.RIGHT)
		var skin: Pieces = fighter._sets.run
		var pose: Pieces.Body = fighter.pose
		var original: Pieces.Body = bare.pose
		var step := label + " bước " + str(frame)
		_check(not skin.form.parts.has("tear"), step + " hở vai")
		if skin.form.id == Preview.Form.TEACHER:
			_run_teacher(skin, original, step)
			continue
		_run_collar(skin, step)
		var jacket := skin.form.jacket if skin.form.parts.has("jacket") else skin.set_data
		_check(jacket.art.torso == "run_torso", step + " mặc áo của dáng khác khi chạy")
		_check(pose.hips == original.hips and pose.ankle == original.ankle, step + " lệch nhịp chân")
		for side in 2:
			var turn: Vector2 = skin.parts["arm" + str(side)].material.get_shader_parameter("turn")
			peak[side] = maxf(peak[side], absf(turn.y))
			_check(absf(turn.y) <= 0.25, step + " nếp gấp khuỷu quá xa tranh gốc")
			var swing := (skin.fist(pose, side) - pose.hips).rotated(original.lean - pose.lean)
			var error := swing.distance_to(skin.fist(original, side) - original.hips) * Preview.Yuji.UNIT
			drift = maxf(drift, error)
			_check(error < 0.1, step + " lệch quỹ đạo tay %.3f px" % error)
		var again := skin.form.posture(skin.set_data, pose)
		_check(again.upper == pose.upper and again.lower == pose.lower, step + " tay giật khi vào đòn")
	print("%s: gập khuỷu xa/gần %.3f/%.3f rad, lệch tay %.4f px" % [label, peak[0], peak[1], drift])
	if skin_of(fighter).form.id == Preview.Form.TEACHER:
		_run_ground(fighter, label)
		_run_colour(skin_of(fighter).form)
	actor.free()
	fighter.rest(0.0)

func skin_of(fighter: Node2D) -> Pieces:
	return fighter._sets.run

# A boot on the ground stays where it landed, on every heading, and never jumps in the air.
func _run_ground(fighter: Node2D, label: String) -> void:
	const COUNT := 72
	_check(is_equal_approx(GojoStride.PACE, RunPose.STRIDE), "Nhịp chân Gojo lệch tốc độ của lớp")
	for heading: Vector2 in [Vector2.RIGHT, Vector2(0.707, 0.5), Vector2(0.707, -0.5), Vector2(0, 0.72), Vector2(0, -0.72)]:
		var last: Array[Vector2] = []
		var used := {}
		var held: Array[bool] = [false, false]
		var height := INF
		for frame in COUNT + 1:
			fighter.run(Preview.Yuji.STRIDE / COUNT, heading)
			var own: Node2D = skin_of(fighter).form.runner
			var travel := heading * RunPose.STRIDE / COUNT
			var step := "%s hướng %s bước %d" % [label, heading, frame]
			for side in 2:
				var t := fposmod(fighter.phase + 0.5 * side, 1.0)
				# The toe is still up just after the landing.
				var down := t > 0.10 and t < GojoStride.contact_of(heading)
				if last:
					var moved: Vector2 = own.feet[side] - last[side]
					leap = maxf(leap, moved.length())
					_check(moved.length() < 90.0, step + " chân giật %.1f" % moved.length())
					if down and held[side]:
						slip = maxf(slip, (moved + travel).length())
						_check((moved + travel).length() < 1.0, step + " chân trượt %.2f" % (moved + travel).length())
				held[side] = down
			var hips: float = own.pose.hips.y
			if height != INF:
				sink = maxf(sink, absf(hips - height))
				_check(absf(hips - height) < 6.0, step + " người bị ghì xuống %.1f" % (hips - height))
			height = hips
			_check(own.short < 1.0, step + " chân với không tới đất %.1f" % own.short)
			last = own.feet.duplicate()
			for limb: String in own.shown: used[own.shown[limb]] = true
		# Both legs go through every painting. Half a cycle shown twice would double the rhythm.
		_check(used.size() == GojoRun.LEGS.size() * 4 + GojoRun.ARMS.size() + GojoRun.FAR_ARM.size(), "%s hướng %s chỉ dùng %d tranh" % [label, heading, used.size()])

# Gojo runs as a figure of his own, with the build of his standing painting. Pace and rhythm are the class's.
func _run_teacher(skin: Pieces, original: Pieces.Body, step: String) -> void:
	var own: Node2D = skin.form.runner
	if not own or not own.visible:
		_check(false, step + " thiếu dáng chạy riêng của Gojo")
		return
	var shown: Pieces.Body = own.pose
	for key: String in skin.parts: _check(skin.parts[key].self_modulate.a == 0.0, step + " lộ mảnh của lớp " + key)
	_check(is_equal_approx(GojoRun.SCALE, skin.form.art.figure), step + " đầu chạy và đầu đứng lệch cỡ")
	_check(is_equal_approx(shown.phase, original.phase) and shown.gait == 1.0, step + " lệch nhịp chạy của lớp")
	var visible: Array = own.parts.keys().filter(func(key: String): return own.parts[key].visible)
	_check(visible.size() == 8, step + " thiếu hoặc chồng mảnh: " + ", ".join(visible))
	for side in 2: _check(own.feet[side].y < 1.0, step + " giày lún đất %.1f" % own.feet[side].y)
	for limb: String in own.shown:
		if limb.begins_with("boot"): continue
		var material: ShaderMaterial = own.parts[own.shown[limb]].material
		var turn: Vector2 = material.get_shader_parameter("turn")
		var stretch: Vector2 = material.get_shader_parameter("stretch")
		if absf(turn.y) > bent[0]: bent = [absf(turn.y), "%s %s" % [step, own.shown[limb]]]
		_check(absf(turn.y) < 1.0, "%s %s gập quá xa tranh %.2f" % [step, own.shown[limb], turn.y])
		_check(minf(stretch.x, stretch.y) > 0.8 and maxf(stretch.x, stretch.y) < 1.25, "%s %s bị kéo %s" % [step, own.shown[limb], stretch])
	# Head and body stay in one piece.
	var neck: Vector2 = own.parts.head.material.get_shader_parameter("at")
	var hips: Vector2 = own.parts.torso.material.get_shader_parameter("at")
	_check(neck.distance_to(hips + ((GojoRun.NECK - GojoRun.HIP) * GojoRun.SCALE).rotated(shown.lean)) < 0.01, step + " đầu rời cổ áo")

# He keeps the purple of his standing painting as he sets off.
func _run_colour(form: RefCounted) -> void:
	var tones: Array[float] = []
	for sheet: Resource in [form.sheet, load("res://characters/figure/forms/gojo_run.tres")]:
		var image: Image = sheet.texture.get_image()
		var sum := 0.0; var count := 0
		for id: StringName in sheet.boxes:
			if sheet == form.sheet and id != &"figure" or String(id).contains("boot") or String(id).contains("head"): continue
			for y in range(0, sheet.boxes[id].size.y, 2):
				for x in range(0, sheet.boxes[id].size.x, 2):
					var c := image.get_pixel(sheet.spots[id].x + x, sheet.spots[id].y + y)
					if c.a > 0.95 and c.h > 0.68 and c.h < 0.85 and c.s > 0.36 and c.v > 0.16:
						sum += c.get_luminance(); count += 1
		tones.append(sum / maxi(1, count))
	print("Độ sáng vải Gojo đứng %.3f, chạy %.3f" % tones)
	_check(absf(tones[0] - tones[1]) < 0.02, "Áo Gojo đổi màu khi chạy")

# The point where the collar was cut under the jaw must still meet the head.
func _run_collar(skin: Pieces, step: String) -> void:
	var collar: MeshInstance2D = skin.form.parts.get("collar")
	if not collar or skin.parts.hood.self_modulate.a != 0.0:
		_check(false, step + " còn mũ của lớp thay vì cổ áo ngoại trang")
		return
	var mat: ShaderMaterial = collar.material
	var joint: Vector2 = mat.get_shader_parameter("joint")
	var turn: Vector2 = mat.get_shader_parameter("turn")
	var size: float = mat.get_shader_parameter("size")
	var neck: Vector2 = mat.get_shader_parameter("at") + ((skin.form.art.neck - joint) * size).rotated(turn.x)
	var head: Vector2 = skin.form.parts.head.material.get_shader_parameter("at")
	_check(neck.distance_to(head) < 0.01, step + " khăn rời cổ")

func _ride(i: int, id: String) -> void:
	var rider := Rider.new(CLASSES[i])
	root.add_child(rider)
	rider.mount("bicycle")
	rider.wear(load("res://world/ui/inventory/wardrobe/" + id + ".png"))
	for frame in 10:
		rider.vehicle.step(1.0, 1.0 / 60.0, 1.0)
		rider.sample(frame / 60.0, 0.0)
		_check_form(rider, rider.body, id)
	rider.free()

func _frame(fighter: Node2D, label: String) -> void:
	super(fighter, label)
	_check_form(fighter._sets[fighter.look], fighter.pose, label)

func _check_form(skin: Pieces, pose: Pieces.Body, label: String) -> void:
	frames += 1
	var suit := skin.form
	if not expected:
		_check(not suit and skin.parts.head.self_modulate.a == 1, label + " biến hình trái lớp")
		return
	worn += 1
	if not suit or suit.id != expected:
		_check(false, label + " mất bộ " + expected)
		return
	_check(skin.parts.head.self_modulate.a == 0, label + " lộ đầu của lớp")
	if skin.set_data.art.torso == "run_torso":
		runs += 1
		if expected == Preview.Form.TEACHER:
			_check(suit.runner != null and suit.parts.is_empty() and suit.runner.pose != null, label + " thiếu dáng chạy riêng")
			for key: String in skin.parts: _check(skin.parts[key].self_modulate.a == 0.0, label + " lộ mảnh của lớp " + key)
			return
		_check(pose.lean < 0.19, label + " chạy gù %.2f" % pose.lean)
		# Shown again, for example when a blow starts mid-stride, the upright back stays where it is.
		var again := suit.posture(skin.set_data, pose)
		_check(absf(again.lean - pose.lean) < 0.01 and again.collar.distance_to(pose.collar) < 3.0, label + " lưng giật khi vào đòn")
		_check(again.hips == pose.hips and again.ankle == pose.ankle and again.hip == pose.hip, label + " đổi bước chạy")
	var shown := 0
	for key: String in suit.parts:
		var mesh: MeshInstance2D = suit.parts[key]
		_check(mesh.visible == (suit.resting == (key == "figure")), label + " hiện nhầm mảnh " + key)
		shown += int(mesh.visible and key != "shade") # A flat shadow, not a cut of the painting.
		var material: ShaderMaterial = mesh.material
		var at: Variant = material.get_shader_parameter("at")
		_check(at == null or (at as Vector2).is_finite(), label + " lỗi khớp " + key)
	if suit.resting:
		# One whole painting, with nothing of the class under it.
		_check(shown == 1, label + " dáng đứng bị cắt")
		for key: String in skin.parts: _check(skin.parts[key].self_modulate.a == 0, label + " lộ mảnh " + key)
		return
	# The limbs are the class's own, on its own joints: whole sleeves and trousers in the colours of the suit.
	for key: String in skin.parts:
		var piece: MeshInstance2D = skin.parts[key]
		var replaced: bool = key == "head" or (key == "hood" and suit.parts.has("collar")) or (key == "torso" and suit.parts.has("jacket"))
		_check((piece.self_modulate.a == 0) == replaced, label + " thiếu hoặc thừa mảnh " + key)
		_check(replaced or piece.texture.resource_path.begins_with(suit.FOLDER), label + " còn màu của lớp ở " + key)
		_check(piece.texture.get_size() == skin.atlas.texture.get_size(), label + " lệch khung tranh " + key)
		if not replaced: shown += 1
	_check(shown <= 11, label + " cắt quá nhiều mảnh")
	var head: Vector2 = suit.parts.head.material.get_shader_parameter("at")
	_check(head.distance_to(Pieces.head_at(skin.set_data, pose)) < 0.01, label + " đầu rời cổ")
	if suit.parts.has("collar"):
		var collar: Vector2 = suit.parts.collar.material.get_shader_parameter("at")
		_check(collar.distance_to(pose.collar) < 0.01, label + " cổ áo rời thân")
	# Yuji's own jackets leave a slit under the hood. Only the cross and the standing hood keep them.
	if skin.set_data.id in ["guard", "jab", "upper", "power", "kick"] and skin.set_data.art.head in ["head", "jab_head", "upper_head", "power_head", "kick_head"] and skin.atlas.resource_path.begins_with("res://characters/yuji/"):
		_check(suit.parts.has("jacket"), label + " hở dưới khăn hoặc cổ áo")
		if skin.set_data.id in suit.REDRAWN: _limbs(skin, pose, label)
	if skin.set_data.id == "cross" and expected == "outfit_sukuna": _check(suit.parts.has("shade"), label + " hở dưới khăn")
	if skin.set_data.id == "stand" and expected == "outfit_sukuna": _check(not suit.parts.has("jacket"), label + " mất khăn đỏ")
	if suit.parts.has("jacket"):
		var waist: Vector2 = suit.parts.jacket.material.get_shader_parameter("at")
		_check(waist.distance_to(pose.hips) < 0.01, label + " áo rời hông")

# A limb taken from another picture still sits on the joints of the class and is never bent past its folds.
func _limbs(skin: Pieces, pose: Pieces.Body, label: String) -> void:
	for side in 2:
		for kind: String in ["arm", "leg"]:
			var key := kind + str(side)
			var material: ShaderMaterial = skin.parts[key].material
			var own: Dictionary = skin.set_data
			var data: Dictionary = own
			if skin.form.limbs.has(key): data = load("res://characters/yuji/skins.gd").all[skin.form.limbs[key]]
			_check(not (kind == "leg" and data.id == "run"), label + " ống quần rời giày")
			var names: Array = skin.form.JOINTS[kind]
			var turn: Vector2 = material.get_shader_parameter("turn")
			var stretch: Vector2 = material.get_shader_parameter("stretch")
			var bone: Vector2 = data[names[1]][side] - data[names[0]][side]
			var root: Vector2 = material.get_shader_parameter("at") - bone.rotated(turn.x) * stretch.x * data.scale
			var goal: Vector2 = pose.shoulder[side] if kind == "arm" else pose.hip[side]
			_check(root.distance_to(goal) < 0.5, "%s %s rời khớp %.1f" % [label, key, root.distance_to(goal)])
			if kind == "arm":
				var tip: Vector2 = data[names[2]][side] - data[names[1]][side]
				var wrist: Vector2 = material.get_shader_parameter("at") + tip.rotated(turn.x + turn.y) * stretch.y * data.scale
				var length: float = own.elbow[side].distance_to(own.wrist[side]) * own.arm[side] * own.scale
				var hand: Vector2 = skin.elbow(pose, side) + Vector2(sin(pose.lower[side]), cos(pose.lower[side])) * length
				_check(wrist.distance_to(hand) < 0.5, "%s %s lệch cổ tay %.1f" % [label, key, wrist.distance_to(hand)])
			if absf(turn.y) > worst:
				worst = absf(turn.y)
				worst_at = "%s %s từ tranh %s" % [label, key, data.id]

# The standing figure is the original painting, pixel for pixel, as tall as the class and with the same head as in motion.
func _original(skin: Pieces, id: String) -> void:
	var gojo := id == "outfit_gojo"
	var path := "res://characters/npcs/campus_npcs.png" if gojo else "res://characters/enemies/skins/sukuna.png"
	var original := Image.new()
	_check(original.load_png_from_buffer(FileAccess.get_file_as_bytes(path)) == OK, "Thiếu tranh gốc")
	original.convert(Image.FORMAT_RGBA8)
	if not gojo:
		original = original.get_region(Rect2i(0, 0, 512, original.get_height()))
		original.flip_x()
	if gojo: original = load("res://characters/figure/source/cut_forms.gd").taller(original)
	var suit := skin.form
	_check(suit.resting, "Sai tư thế ban đầu")
	var box: Rect2i = suit.sheet.boxes.figure
	var spot: Vector2i = suit.sheet.spots.figure
	var pixels := suit.sheet.texture.get_image()
	var changed := 0
	var visible := 0
	for y in box.size.y:
		for x in box.size.x:
			var c := original.get_pixel(box.position.x + x, box.position.y + y)
			var actual := pixels.get_pixel(spot.x + x, spot.y + y)
			if c.a == 0 and actual.a == 0: continue
			visible += 1
			# On import Godot repaints the colour under nearly clear edge pixels. Their opacity still has to match.
			if c.a8 != actual.a8 or (c.a8 >= 20 and c.to_rgba32() != actual.to_rgba32()): changed += 1
	_check(changed == 0 and visible > 50000, "%s sai %d trên %d điểm" % [id, changed, visible])
	_check(absf(suit.art.figure / suit.art.size - 1.0) < 0.06, id + " đầu đứng và đầu cử động lệch cỡ")
	var d: Dictionary = skin.set_data
	var own: float = (d.ground - Stand.parts.boxes[d.art.head].position.y) * d.scale
	var tall: float = (suit.art.ground.y - box.position.y) * suit.art.figure
	# Gojo stands a little taller than his wearer.
	_check(tall / own > 0.90 and tall / own < (1.14 if gojo else 1.10), "%s cao %.0f, lớp cao %.0f" % [id, tall, own])
	print(id, " · ", visible, " điểm giống tranh gốc · cao ", roundi(100.0 * tall / own), "% dáng lớp")
