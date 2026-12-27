extends "res://world/combat/combat_target.gd"

const DUMMY := preload("res://world/zones/campus/straw_dummy.png")
const HEIGHT := 174.0
const BASE_TOP := 1050.0

func _init() -> void:
	texture_filter = TEXTURE_FILTER_NEAREST

func _draw() -> void:
	draw_contact(63)
	var size := DUMMY.get_size()
	var factor := HEIGHT / size.y
	var origin := Vector2(-size.x * 0.5, -size.y) * factor
	if hp <= 0:
		# Only the stand remains until the training group resets.
		var base := Rect2(0, BASE_TOP, size.x, size.y - BASE_TOP)
		draw_texture_rect_region(DUMMY, Rect2(origin + base.position * factor, base.size * factor), base)
		return
	var shift := Vector2(3 * signf(flash), 0)
	var tint := Color.WHITE.lerp(Color(1.6, 1.25, 1.1), flash * 10)
	draw_texture_rect(DUMMY, Rect2(origin + shift, size * factor), false, tint)
	if selected or hp<max_hp:
		draw_meter(66, -193, float(hp) / max_hp, Color("ef4745"))
	if selected:
		draw_target_arrow(-201)
