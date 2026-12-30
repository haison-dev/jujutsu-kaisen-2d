extends "res://tools/check_stand.gd"

const Rider := preload("res://characters/mounts/rider.gd")
const FORMS := ["outfit_gojo", "outfit_sukuna"]
var frames := 0
var expected := ""
var _images := {}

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
			expected = id
			var before := _points(fighter)
			Preview.outfit(actor, id)
			_same(fighter, before, id)
			Preview.outfit(other, FORMS[1 - FORMS.find(id)])
			var sample: Pieces = preview._sets[preview.look]
			var suit := sample.form
			_check(suit != null and suit.id != id, "Mặc nhầm hình đang xem")
			if CLASSES[i] == Preview.Classes.NOBARA: _hammer(fighter, id)
			for face in [-1, 1]:
				actor.transform = Transform2D(initial.x * face, initial.y, initial.origin)
				for hz in [30, 60, 120]:
					_transitions(fighter, i, hz, face)
			Preview.outfit(actor, "outfit_training")
			_check(sample.form == suit and sample.form.id != id, "Đổi bộ đang mặc làm mất bản thử")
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
	if failures == 0: print("OK: %d frames, 2 forms, 4 classes, transitions at 30/60/120 Hz, previews and mounts" % frames)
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
	if not suit or suit.id != expected:
		_check(false, label + " mất bộ " + expected)
		return
	_check(suit.parts.size() == 8 and skin.parts.head.self_modulate.a == 0, label + " sai số mảnh")
	for key: String in suit.parts:
		var mesh: MeshInstance2D = suit.parts[key]
		var material: ShaderMaterial = mesh.material
		var at: Vector2 = material.get_shader_parameter("at")
		var turn: Vector2 = material.get_shader_parameter("turn")
		var span := Vector2.ONE
		if key != "head" and key not in suit.SHOES: span = material.get_shader_parameter("stretch")
		_check(at.is_finite() and turn.is_finite() and span.is_finite(), label + " lỗi khớp " + key)
		_check(mesh.get_parent() == skin.parts[key] and mesh.texture == suit.sheet.texture, label + " nhầm lớp hình")
		if key == "head": _check(at.distance_to(pose.collar) < 0.01, label + " rời đầu")
		if key == "torso": _check(at.distance_to(pose.hips) < 0.01, label + " rời áo")
	for side in 2:
		var d := suit.data
		var shoe: ShaderMaterial = suit.parts[suit.SHOES[side]].material
		var sole: Vector2 = (d.ball[side] - d.ankle[side]).rotated(pose.pitch[side]) * d.scale
		var heel: Vector2 = shoe.get_shader_parameter("at")
		_check((heel + sole).distance_to(skin.feet[side]) < 0.01, label + " trượt chân")
		var arm: ShaderMaterial = suit.parts[suit.ARMS[side]].material
		var elbow: Vector2 = arm.get_shader_parameter("at")
		_check(elbow.distance_to(skin.elbow(pose, side)) < 0.01, label + " rời khuỷu")

# A hand touching the hair can hide a gap at the sleeve in a whole-body mask.
# Test the actual overlapping pixels of the two arm layers in isolation.
func _hammer(fighter: Node2D, id: String) -> void:
	fighter.rest(0.0)
	fighter.idle(0.27)
	_cuffs(fighter, id)
	fighter.attack(0)
	fighter.strike(0.15)
	_check(fighter.look == "strike", "Chưa tới khung vung búa")
	_cuffs(fighter, id)
	fighter.rest(0.0)

func _cuffs(fighter: Node2D, id: String) -> void:
	var skin: Pieces = fighter._sets[fighter.look]
	for key in ["arm0", "arm1"]:
		var arm := _mask(skin.form.parts[key])
		var grip := _mask(skin.parts[key])
		var shared := 0
		for pixel in grip:
			if arm.has(pixel): shared += 1
		_check(shared >= 6, "%s %s %s chỉ chồng %d điểm ở cổ tay" % [id, fighter.look, key, shared])

# Replicate limb.gdshader on the arm only. One sample per four source units.
func _mask(layer: MeshInstance2D) -> Dictionary:
	var u := {}
	for key in ["joint", "at", "end", "along", "axis_a", "axis_b", "stretch", "girth", "hand",
			"blend", "hand_axis", "palm", "cuff", "cut", "turn", "size", "grip"]:
		u[key] = layer.material.get_shader_parameter(key)
	var mesh := layer.mesh.surface_get_arrays(0)
	var points := PackedVector3Array()
	for p: Vector2 in mesh[Mesh.ARRAY_VERTEX]: points.append(_vertex(p, u))
	if not _images.has(layer.texture): _images[layer.texture] = layer.texture.get_image()
	var img: Image = _images[layer.texture]
	var uv: PackedVector2Array = mesh[Mesh.ARRAY_TEX_UV]
	var ix: PackedInt32Array = mesh[Mesh.ARRAY_INDEX]
	var pixels := {}
	for i in range(0, ix.size(), 3):
		var a := ix[i]
		var b := ix[i + 1]
		var c := ix[i + 2]
		var low := points[a].min(points[b]).min(points[c])
		var high := points[a].max(points[b]).max(points[c])
		if high.z < 0.5: continue
		var tri := Transform2D(Vector2(points[b].x, points[b].y), Vector2(points[c].x, points[c].y), Vector2(points[a].x, points[a].y))
		tri.x -= tri.origin
		tri.y -= tri.origin
		if absf(tri.determinant()) < 0.00001: continue
		var inverse := tri.affine_inverse()
		for y in range(ceili(low.y), ceili(high.y)):
			for x in range(ceili(low.x), ceili(high.x)):
				var t := inverse * Vector2(x, y)
				if t.x < 0 or t.y < 0 or t.x + t.y > 1: continue
				var r := 1.0 - t.x - t.y
				if points[a].z * r + points[b].z * t.x + points[c].z * t.y < 0.5: continue
				var pos := uv[a] * r + uv[b] * t.x + uv[c] * t.y
				if img.get_pixelv(Vector2i(pos * Vector2(img.get_size()))).a >= 0.5:
					pixels[Vector2i(x, y)] = true
	return pixels

func _vertex(p: Vector2, u: Dictionary) -> Vector3:
	var v: Vector2 = p - u.joint
	var w := smoothstep(u.blend.x, u.blend.y, v.dot(u.along))
	var a: Vector2 = u.axis_a * v.dot(u.axis_a) * (u.stretch.x - u.girth)
	var b: Vector2 = u.axis_b * v.dot(u.axis_b) * (u.stretch.y - u.girth)
	v = v * u.girth + a.lerp(b, w)
	var held := smoothstep(-u.cut, u.cut, (p - u.cuff).dot(u.hand_axis))
	held *= 1.0 - smoothstep(u.palm.z, u.palm.z + 8, p.distance_to(Vector2(u.palm.x, u.palm.y)))
	v = v.lerp((u.end - u.joint) * u.stretch.y + (p - u.end).rotated(u.hand.y) * u.hand.x, held)
	v = u.at + (v * u.size).rotated(u.turn.x + u.turn.y * lerpf(w, 1.0, held))
	return Vector3(v.x / 4, v.y / 4, held if u.grip > 0 else 1 - held)
