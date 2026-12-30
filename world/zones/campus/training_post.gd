extends "res://world/combat/combat_target.gd"
# A straw dummy to practise on. In the school yard it never falls, so every blow shows its full damage.

const DUMMY := preload("res://world/zones/campus/straw_dummy.png")
const HEIGHT := 174.0
const BASE_TOP := 1050.0
const HEALTH := 1_000_000_000
var falls := false

func _init() -> void:
	max_hp = HEALTH
	hp = HEALTH
	texture_filter = TEXTURE_FILTER_NEAREST

func take_hit(damage: int, critical := false) -> void:
	if not falls:
		damage = mini(damage, max_hp - 1)
		if hp > 0 and damage >= hp: hp = max_hp
	super(damage, critical)

func _draw() -> void:
	draw_contact(63)
	var size := DUMMY.get_size()
	var factor := HEIGHT / size.y
	var origin := Vector2(-size.x * 0.5, -size.y) * factor
	if hp <= 0:
		# Only the stand remains until the yard is reset.
		var base := Rect2(0, BASE_TOP, size.x, size.y - BASE_TOP)
		draw_texture_rect_region(DUMMY, Rect2(origin + base.position * factor, base.size * factor), base)
		return
	var shift := Vector2(3 * signf(flash), 0)
	var tint := Color.WHITE.lerp(Color(1.6, 1.25, 1.1), flash * 10)
	draw_texture_rect(DUMMY, Rect2(origin + shift, size * factor), false, tint)
	if selected or falls and hp < max_hp:
		draw_meter(66, -193, float(hp) / max_hp, Color("ef4745"))
	if selected:
		draw_target_arrow(-201)
