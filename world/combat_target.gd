extends Node2D

signal damaged(amount: int, critical: bool)

var level := 0
var title: String
var portrait: AtlasTexture

func set_portrait(sheet: Texture2D, region: Rect2) -> void:
	portrait = AtlasTexture.new()
	portrait.atlas = sheet
	portrait.region = region

func level_label(title := "") -> String:
	if level == 0: return title
	return "Lv.%d" % level if title.is_empty() else "Lv.%d  %s" % [level, title]

func draw_name(font: Font, y: float, title: String, size: int) -> void:
	var label := level_label(title)
	var at := Vector2(-232, y - 10)
	draw_string_outline(font, at, label, HORIZONTAL_ALIGNMENT_CENTER, 464, size, 5, Color("260f20"))
	draw_string(font, at, label, HORIZONTAL_ALIGNMENT_CENTER, 464, size, Color("ffdc8e") if boss else Color("ffeddb"))

var max_hp := 200
var hp := max_hp
var flash := 0.0
var echo_timer := 0.0
var echo_damage := 0
var echo_critical := false
var selected := false
var boss := false

func draw_target_arrow(tip: float) -> void:
	draw_colored_polygon([Vector2(-16,tip-23),Vector2(16,tip-23),Vector2(0,tip)],Color("42151c"))
	draw_colored_polygon([Vector2(-11,tip-20),Vector2(11,tip-20),Vector2(0,tip-5)],Color("ffdf79"))

func reset() -> void:
	hp = max_hp
	flash = 0
	echo_timer = 0
	echo_critical = false
	selected = false
	queue_redraw()

func strike(damage: int, critical: bool) -> void:
	take_hit(damage * 2 if critical else damage, critical)

func take_hit(damage: int, critical := false) -> void:
	var actual := mini(damage, hp)
	if actual <= 0: return
	hp -= actual
	damaged.emit(actual, critical)
	flash = 0.10
	queue_redraw()

func tick(dt: float,player_y: float) -> void:
	z_index = 1 if player_y<position.y else -1
	if flash>0:
		flash = maxf(0,flash-dt)
		queue_redraw()
	if echo_timer>0:
		echo_timer -= dt
		if echo_timer <= 0 and hp > 0:
			strike(echo_damage, echo_critical)
			echo_critical = false
