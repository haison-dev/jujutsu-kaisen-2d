extends "res://tools/check_stand.gd"

const Rider := preload("res://characters/mounts/rider.gd")
const FORMS := ["outfit_gojo", "outfit_sukuna"]
var frames := 0
var expected := ""
var worn := 0

func _run() -> void:
	for i in CLASSES.size():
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
				_reassemble(fighter._sets.stand, id)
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
					_check(part.self_modulate.a == 1 and part.get_child_count() == 0, "Không khôi phục hình gốc")
				for side in 2:
					var mat: ShaderMaterial = skin.parts["arm" + str(side)].material
					_check(mat.get_shader_parameter("cuff") == skin.set_data.cuff[side], "Sai tay áo sau khi tháo")
					_check(mat.get_shader_parameter("palm") == skin.set_data.palm[side], "Sai tay sau khi tháo")
			Preview.outfit(actor, "")
			_ride(i, id)
		actor.free()
		other.free()
	if failures == 0: print("OK: %d frames, %d Yuji + Megumi, Panda + Nobara rejected, 30/60/120 Hz, previews and mounts" % [frames, worn])
	quit(int(failures != 0))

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
	_check(suit.parts.size() >= 18 and skin.parts.head.self_modulate.a == 0, label + " sai số mảnh")
	for key: String in suit.parts:
		var mesh: MeshInstance2D = suit.parts[key]
		if not mesh.visible: continue
		var material: ShaderMaterial = mesh.material
		var at: Vector2 = material.get_shader_parameter("at")
		var turn: Vector2 = material.get_shader_parameter("turn")
		var span: Vector2 = material.get_shader_parameter("stretch")
		_check(at.is_finite() and turn.is_finite() and span.is_finite(), label + " lỗi khớp " + key)
		_check(mesh.get_parent().get_parent() == skin and mesh.texture == suit.sheet.texture, label + " nhầm lớp hình")
	if suit.resting: return
	for side in 2:
		var n := str(side)
		var d := suit.data
		var shoe: ShaderMaterial = suit.parts["shoe" + n].material
		var offset: Vector2 = d.ball[side] - d.ankle[side]
		offset.x *= shoe.get_shader_parameter("girth")
		var sole: Vector2 = offset.rotated(pose.pitch[side]) * d.scale
		var heel: Vector2 = shoe.get_shader_parameter("at")
		_check((heel + sole).distance_to(skin.feet[side]) < 0.01, label + " trượt chân")
		var arm: ShaderMaterial = suit.parts["lower" + n].material
		var elbow: Vector2 = arm.get_shader_parameter("at")
		_check(elbow.distance_to(skin.elbow(pose, side)) < 0.01, label + " rời khuỷu")
		_check(suit.parts["fist" + n].visible and not suit.parts["hand" + n].visible, label + " tay trùng")

# Compare each visible cut after texture import to its own source pixels,
# including faint edges. Also check registration in the actual first pose.
func _reassemble(skin: Pieces, id: String) -> void:
	var gojo := id == "outfit_gojo"
	var path := "res://characters/npcs/campus_npcs.png" if gojo else "res://characters/enemies/skins/sukuna.png"
	var original := Image.new()
	_check(original.load_png_from_buffer(FileAccess.get_file_as_bytes(path)) == OK, "Thiếu tranh gốc")
	var region := Rect2i(30, 26, 410, 852) if gojo else Rect2i(100, 0, 328, 530)
	var target := original.get_region(region)
	if not gojo:
		target.flip_x()
		region.position.x = 512 - region.end.x
	var joined := Image.create_empty(region.size.x, region.size.y, false, Image.FORMAT_RGBA8)
	var suit := skin.form
	_check(suit.resting and suit.data.order.size() == 16, "Sai tư thế ban đầu")
	var sheet := suit.sheet
	var pixels := sheet.texture.get_image()
	var ground := Vector2(suit.data.origin.x, maxf(suit.data.ball[0].y, suit.data.ball[1].y))
	var count := 0
	for key: String in suit.parts:
		var mesh: MeshInstance2D = suit.parts[key]
		if not mesh.visible: continue
		count += 1
		var material: ShaderMaterial = mesh.material
		var anchor: Vector2 = material.get_shader_parameter("joint")
		var scale_factor: Vector2 = material.get_shader_parameter("stretch")
		_check(key in suit.data.order and anchor.is_equal_approx(ground), "Lệch điểm ghép " + key)
		_check(scale_factor.is_equal_approx(Vector2.ONE) and material.get_shader_parameter("turn") == Vector2.ZERO, "Méo hình " + key)
		var rect := Rect2i(sheet.region(key))
		joined.blit_rect_mask(pixels, pixels, rect, sheet.boxes[key].position - region.position)
	var changed := 0
	var visible := 0
	for y in target.get_height():
		for x in target.get_width():
			var c := target.get_pixel(x, y)
			var actual := joined.get_pixel(x, y)
			if c.a == 0 and actual.a == 0: continue
			visible += 1
			if c.to_rgba32() != actual.to_rgba32(): changed += 1
	_check(count == 16 and changed == 0, "%s sai %d điểm" % [id, changed])
	print(id, " · ", count, " layers · ", visible, " visible pixels · ", changed, " changed")
