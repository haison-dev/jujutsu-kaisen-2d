extends "res://tools/check_eight_skills.gd"

const Collection := preload("res://world/ui/inventory/campus_collection.gd")
const Pieces := preload("res://characters/figure/pieces.gd")
const SLOT := "collection_outfit"

# Exercise the HUD-to-field connection without buying anything or changing a save.
func run() -> void:
	started = true
	DirAccess.make_dir_absolute(test_dir)
	for class_id in Classes.PROFILES:
		var stage := arena(class_id, [Vector2.ZERO])
		var items := stage.progress.collection
		var allowed: bool = class_id in [Classes.YUJI, Classes.MEGUMI]
		for id in ["outfit_gojo", "outfit_sukuna"]:
			items.equipped[SLOT] = Collection.Item.new(id, id)
			_refresh(stage, id if allowed else "")
			stage.cast(1 if id == "outfit_gojo" else 3)
			for i in 88:
				stage.advance(TICK)
				var skin := _visible_skin(stage)
				var actual := skin.form.id if skin.form else ""
				check(actual == (id if allowed else ""), "Sai ngoại trang khi đổi dáng " + skin.name)
			check(stage.class_id == class_id, "Ngoại trang thay lớp gốc")
			check(items.equipped[SLOT].icon == id, "Kiểm tra hiển thị làm thay đổi món đã lưu")
			items.hidden.append(SLOT)
			_refresh(stage, "")
			items.hidden.erase(SLOT)
			_refresh(stage, id if allowed else "")
		# The old Megumi viewport is gone, but the hero's previous item is unchanged.
		stage.load_ground()
		_refresh(stage, "outfit_sukuna" if allowed else "")
		items.equipped.erase(SLOT)
		_refresh(stage, "")
		stage.free()
	if failures == 0: print("OK: three field rigs, two forms, combat, hide/show, zone reload and removal")
	finish()

func _visible_skin(stage: CampusGame) -> Pieces:
	var model: Node2D = stage.hero.rig
	if stage.megumi: model = stage.megumi.pose.fighter
	elif stage.hero.class_fighter: model = stage.hero.class_fighter
	return model._sets[model.look]

func _refresh(stage: CampusGame, id: String) -> void:
	stage.hud.refresh(1.0)
	var skin := _visible_skin(stage)
	var actual := skin.form.id if skin.form else ""
	check(skin.is_visible_in_tree() and actual == id, "Sai hình %s khi mặc %s" % [stage.class_id, id])
	check(skin.parts.head.self_modulate.a == (1.0 if id.is_empty() else 0.0), "Lộ hình lớp gốc")
