extends "res://tools/check_classes.gd"

const Mount := preload("res://characters/mounts/mount.gd")
const Hound := Mount.Carriage.Hound
const Dragon := Mount.Carriage.Dragon
const Wardrobe := preload("res://world/progression/wardrobe.gd")
var frames := 0
var usec := 0

func run() -> void:
	started = true
	DirAccess.make_dir_absolute(test_dir)
	var atlas := Mount.Carriage.ART
	check(atlas.validation_error(atlas.boxes.keys()).is_empty(), "Atlas thú cưỡi")
	for id: String in Wardrobe.MOUNTS:
		var art: Texture2D = load(Wardrobe.art_path(id))
		check(art and art.get_size() == Vector2(256, 256), "Hình sưu tập " + id)
	for class_id: StringName in Classes.PROFILES:
		var stage := create_stage(class_id)
		var mount: Mount = stage.get_node_or_null("Mount")
		if not check(mount != null, "Thiếu phần hình thú cưỡi trong cảnh"):
			stage.free()
			continue
		for id: String in Wardrobe.MOUNTS:
			_check_ride(stage, mount, id)
		stage.free()
	print("Mounted frames ", frames, ", average CPU sync ", snappedf(float(usec) / frames, 0.1), " us")
	finish()

func _check_ride(stage: CampusGame, mount: Mount, id: String) -> void:
	var hero: CanvasItem = stage.megumi.actor if stage.megumi else stage.get_node("Sprite")
	var wardrobe := stage.progress.wardrobe
	wardrobe.worn[Wardrobe.MOUNT] = id
	stage._calm = Wardrobe.REMOUNT_DELAY - 0.01
	mount.sync(TICK)
	check(hero.visible and mount.active == "", "Trước ba giây phải đi bộ")
	stage._calm = Wardrobe.REMOUNT_DELAY
	mount.sync(TICK)
	var rider := mount.rider
	check(mount.visible and rider.visible and not hero.visible, "Chỉ một thân đang cưỡi")
	var hound := rider.vehicle.hound
	if id == "mount_hound":
		check(hound != null and not rider.vehicle.airborne(), "Ngọc Khuyển chạy trên đất")
	if id == "mount_dragon":
		check(rider.vehicle.dragon != null and not rider.vehicle.airborne(), "Rồng đứng trên đất")
	if id in ["mount_bicycle", "mount_hound", "mount_dragon"]:
		_check_saddle(stage, mount)
	elif rider.gallop:
		check(not rider.gallop.stirrup.visible and rider.parts.shoe1.visible, "Đổi thú trả lại chân thường")
	var feet := 0.0
	var hand := 0.0
	for hz in [30, 60, 120]:
		var dt := 1.0 / float(hz)
		for face in [1, -1]:
			stage.movement.facing = face
			var wheel := rider.vehicle.wheel
			var unit := rider.scale.y * rider.vehicle.scale.y
			var planted: Dictionary[StringName, float] = {}
			var seen := 0
			for i in 2 * hz:
				var at := stage.hero.position + Vector2(face, 0.0) * 420.0 * dt
				stage.hero.position = at
				stage.clock += dt
				var stamp := Time.get_ticks_usec()
				mount.sync(dt)
				usec += Time.get_ticks_usec() - stamp
				frames += 1
				if rider.vehicle.dragon: _check_dragon_step(mount, planted)
				if hound:
					var index := hound.frame
					seen |= 1 << index
					var paw := Hound.on_back(index, Vector2(Hound.BACK[index].x, Hound.PAW[index]))
					var ground := mount.to_local(rider.vehicle.to_global(paw))
					near(ground.y, -Hound.AIR[index] * unit, "Chân thú chạm đất đúng nhịp", 0.01)
					var seat := rider.vehicle.to_global(Hound.SEAT)
					near(seat.distance_to(rider.global_position), 0.0, "Yên nối với người khi quay đầu", 0.01)
					var foot := rider.vehicle.to_global(Hound.stirrup(index, 1))
					near(foot.distance_to(rider.gallop.stirrup.global_position), 0.0, "Bàn đạp khớp giày", 0.01)
				for side in 2:
					var grip := rider.fist(rider.body, side)
					hand = maxf(hand, grip.distance_to(rider.handles[side]) * rider.scale.y)
					feet = maxf(feet, rider.feet[side].distance_to(rider.targets[side]) * rider.scale.y)
					if mount.active == "bicycle":
						var pedal := rider.vehicle.pedal_pose(side)
						var contact := rider.vehicle.to_global(pedal.origin)
						near(contact.distance_to(rider.to_global(rider.feet[side])), 0, "Đế chạm bàn đạp", 0.01)
						check(absf(pedal.get_rotation()) < 0.13, "Mặt bàn đạp không lật theo tay quay")
						near(rider.body.pitch[side], pedal.get_rotation(), "Đế cùng góc bàn đạp", 0.001)
				check(mount.position == at and signf(mount.scale.x) == face, "Không thay vị trí hoặc hướng")
			if hound:
				check(seen == (1 << Hound.REST) - 1, "Đủ tám dáng phi ở hai hướng")
				near(hound.distance, fposmod(840.0 / unit, Hound.STRIDE), "Nhịp phi theo quãng đường", 0.1)
			elif rider.vehicle.dragon:
				check(rider.vehicle.wheel == wheel, "Rồng không chạy theo vòng quay bánh xe")
			elif not rider.vehicle.airborne():
				var radius := 59.0 if mount.active == "bicycle" else 48.0
				near(wrapf(rider.vehicle.wheel - wheel - 840.0 / (unit * radius), -PI, PI), 0, "Bánh lăn theo quãng đường", 0.002)
			var held := rider.vehicle.wheel
			for rest in hz:
				stage.clock += dt
				mount.sync(dt)
			check(rider.vehicle.wheel == held and mount.effort == 0.0, "Đứng yên không trượt bánh")
			if rider.vehicle.dragon: _check_dragon_step(mount, planted)
			if hound:
				check(hound.frame == Hound.REST and hound.distance == 0.0, "Dừng giữa bước phải hạ chân")
	var note := "%s %s foot %.2f grip %.2f" % [stage.class_id, id, feet, hand]
	print(note)
	check(feet < 0.6 and hand < 1.0, note)
	stage.dungeons.active = true
	mount.sync(TICK)
	check(hero.visible and not rider.visible, "Vào phó bản xuống ngay")
	stage.dungeons.active = false
	mount.sync(TICK)
	stage.progress.collection.hidden.append(Wardrobe.MOUNT)
	mount.sync(TICK)
	check(hero.visible and not rider.visible, "Ẩn thú cưỡi trả lại dáng đứng")
	stage.progress.collection.hidden.clear()
	mount.sync(TICK)
	stage._calm = 0.0
	mount.sync(TICK)
	check(hero.visible and not rider.visible, "Trúng đòn trả lại hình ngay")
	mount.sync(0.2)
	check(not mount.visible, "Không còn vệt lúc xuống")

func _check_saddle(stage: CampusGame, mount: Mount) -> void:
	var rider := mount.rider
	var legs := rider.gallop
	if not check(legs != null, "Dùng chân nhìn nghiêng khi cưỡi " + mount.active): return
	check(legs.stirrup.visible == (mount.active in ["hound", "dragon"]), "Đai chân của Ngọc Khuyển và Rồng")
	for side in 2:
		for piece: String in ["leg", "shoe"]:
			var key := piece + str(side)
			var layer: MeshInstance2D = legs.parts[key]
			check(layer.visible and not rider.parts[key].visible, "Không chồng chân đứng vào chân cưỡi")
			check((layer.get_index() < rider.vehicle.get_index()) == (side == 0), "Chân và giày ở đúng bên yên")
		if mount.active == "bicycle": _check_sole(rider, side)
	var supported := stage.class_id in [Classes.YUJI, Classes.MEGUMI]
	var original := legs.parts.shoe1.texture as Texture2D
	for outfit in ["outfit_gojo", "outfit_sukuna"]:
		stage.hero.set_meta(&"outfit", load(Wardrobe.art_path(outfit)))
		mount.sync(TICK)
		check((rider.form != null) == supported, "Đúng lớp mặc " + outfit)
		var expected := original
		if supported:
			var name := "%s_%s.png" % [outfit.trim_prefix("outfit_"), legs.who]
			expected = load(rider.Form.FOLDER + name)
		check(legs.parts.leg1.texture == expected and legs.parts.shoe0.texture == expected, "Chân theo " + outfit)
	stage.hero.remove_meta(&"outfit")
	mount.sync(TICK)
	check(rider.form == null and legs.parts.shoe1.texture == original, "Tháo ngoại trang ngay trên yên")

func _check_dragon_step(mount: Mount, planted: Dictionary[StringName, float]) -> void:
	var rider := mount.rider
	var vehicle := rider.vehicle
	var dragon := vehicle.dragon
	var supports := 0
	for key: StringName in Dragon.PAWS:
		var sole := Vector2(0, Dragon.PAWS[key].x) + dragon.paw_offset(key)
		var world := vehicle.to_global(sole)
		var height := mount.to_local(world).y
		check(height <= 0.01, "Móng Rồng không xuyên đất")
		var down := absf(height) < 0.001
		if down: supports += 1
		if down and dragon.effort == 1.0:
			if planted.has(key): near(world.x, planted[key], "Chân trụ Rồng không trượt", 0.02)
			planted[key] = world.x
		else:
			planted.erase(key)
	check(supports >= 1 and (mount.effort > 0.0 or supports == 4), "Rồng phải có chân trụ, nghỉ đủ bốn chân")
	var foot := vehicle.to_global(Dragon.STIRRUPS[1])
	near(foot.distance_to(rider.gallop.stirrup.global_position), 0.0, "Giày khớp đai Rồng", 0.01)
	check(rider.feet[1].x > rider.body.ankle[1].x and rider.feet[0].y < rider.feet[1].y,
		"Mũi giày hướng về trước, chân xa khuất sau bụng Rồng")

func _check_sole(rider: Mount.Rider, side: int) -> void:
	# Sample the painted outline above and below the pedal, independently of the IK target.
	var legs := rider.gallop
	var shoe: MeshInstance2D = legs.parts["shoe" + str(side)]
	var ankle: Vector2 = shoe.material.get_shader_parameter("at")
	var turn: Vector2 = shoe.material.get_shader_parameter("turn")
	var size: float = shoe.material.get_shader_parameter("size")
	var tread := rider.vehicle.pedal_pose(side)
	var at := shoe.to_local(rider.vehicle.to_global(tread.origin))
	check(at.x > ankle.x, "Cổ chân nằm sau bàn đạp khi nhìn nghiêng")
	var point: Vector2 = legs.set_data.ankle[side] + (at - ankle).rotated(-turn.x) / size
	var down := Vector2.DOWN.rotated(tread.get_rotation() - turn.x) * 12.0
	var key: StringName = legs.set_data.art.shoe[side]
	var image := shoe.texture.get_image()
	var above := legs.atlas.uv(key, point - down) * Vector2(image.get_size())
	var below := legs.atlas.uv(key, point + down) * Vector2(image.get_size())
	check(image.get_pixelv(Vector2i(above)).a > 0.5 and image.get_pixelv(Vector2i(below)).a < 0.5,
		"Mép đế giày " + legs.who + " phải nằm trên mặt bàn đạp")
