extends "res://tools/check_classes.gd"

const Mount := preload("res://characters/mounts/mount.gd")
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
	var feet := 0.0
	var hand := 0.0
	for hz in [30, 60, 120]:
		var dt := 1.0 / float(hz)
		for face in [1, -1]:
			stage.movement.facing = face
			var wheel := rider.vehicle.wheel
			var unit := rider.scale.y * rider.vehicle.scale.y
			for i in 2 * hz:
				var at := stage.hero.position + Vector2(face, 0.0) * 420.0 * dt
				stage.hero.position = at
				stage.clock += dt
				var stamp := Time.get_ticks_usec()
				mount.sync(dt)
				usec += Time.get_ticks_usec() - stamp
				frames += 1
				for side in 2:
					var grip := rider.fist(rider.body, side)
					hand = maxf(hand, grip.distance_to(rider.handles[side]) * rider.scale.y)
					feet = maxf(feet, rider.feet[side].distance_to(rider.targets[side]) * rider.scale.y)
				check(mount.position == at and signf(mount.scale.x) == face, "Không thay vị trí hoặc hướng")
			if not rider.vehicle.airborne():
				var radius := 59.0 if mount.active == "bicycle" else 48.0
				near(wrapf(rider.vehicle.wheel - wheel - 840.0 / (unit * radius), -PI, PI), 0, "Bánh lăn theo quãng đường", 0.002)
			var held := rider.vehicle.wheel
			for rest in hz:
				stage.clock += dt
				mount.sync(dt)
			check(rider.vehicle.wheel == held and mount.effort == 0.0, "Đứng yên không trượt bánh")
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
