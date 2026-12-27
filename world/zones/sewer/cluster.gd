extends "res://world/zones/sewer/stationary.gd"

signal broken
const MISSION := preload("res://world/zones/theatre/s05.tres")

func setup(point: Vector2, species: int) -> void:
	title = MISSION.boss
	max_hp = MISSION.boss_hp
	super(point, species)

# Level stays at zero, so damage gives no EXP. The base curse would also roll loot.
func take_hit(damage: int, critical := false) -> void:
	var actual := mini(damage, hp)
	if actual <= 0: return
	hp -= actual
	damaged.emit(actual, critical)
	flash = 0.10
	queue_redraw()
	if hp == 0: broken.emit()

func _draw() -> void:
	if hp <= 0: return
	draw_contact(76.0)
	draw_name(field.font, -196.0, title)
	draw_meter(76.0, -196.0, float(hp) / max_hp, Color("ff6847"))
	if selected: draw_target_arrow(-237.0)
