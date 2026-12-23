extends "res://world/combat_target.gd"

const DUMMY := preload("res://world/straw_dummy.png")
const HEIGHT := 174.0
const BASE_TOP := 1050.0

func _init() -> void:
	texture_filter = TEXTURE_FILTER_NEAREST

func _draw() -> void:
	draw_set_transform(Vector2.ZERO,0,Vector2(1,0.24))
	draw_circle(Vector2.ZERO,63,Color("15133065"))
	draw_set_transform(Vector2.ZERO)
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
		draw_rect(Rect2(-66,-193,132,15),Color("28141b"))
		draw_rect(Rect2(-63,-190,126.0*hp/max_hp,9),Color("ef4745"))
	if selected:
		draw_target_arrow(-201)
