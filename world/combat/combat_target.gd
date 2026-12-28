extends Node2D

signal damaged(amount: int, critical: bool)
signal echo_landed

const BUILDS := preload("res://world/progression/build_rules.tres")
enum ControlKind { STUN, ROOT, SLOW }
const MAX_NAILS := 3
const NAIL_SECONDS := 10.0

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

func name_offset(font: Font, label: String, size: int, baseline: float, obstacle: Rect2) -> float:
	if not obstacle.has_area(): return 0.0
	var width := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var top_left := global_position + Vector2(-width * 0.5, baseline - font.get_ascent(size))
	var bounds := Rect2(top_left, Vector2(width, font.get_height(size))).grow(7.0)
	return obstacle.position.x - bounds.end.x if obstacle.intersects(bounds) else 0.0

func draw_name(font: Font, y: float, title: String, obstacle := Rect2()) -> void:
	var label := level_label(title)
	var size := 30 if boss else 26
	var at := Vector2(-260, y - 10)
	if obstacle.has_area(): at.x += name_offset(font, label, size, at.y, obstacle)
	# The letters are drawn at the zoom of the camera to stay sharp.
	var zoom := get_viewport().canvas_transform.get_scale().x
	draw_string_outline(font, at, label, HORIZONTAL_ALIGNMENT_CENTER, 520, size, 7, Color("260f20"), 3, 0, 0, zoom)
	draw_string(font, at, label, HORIZONTAL_ALIGNMENT_CENTER, 520, size, Color("ffdc8e") if boss else Color("ffeddb"), 3, 0, 0, zoom)

var max_hp := 200
var hp := max_hp
var flash := 0.0
var echo_timer := 0.0
var echo_damage := 0
var echo_critical := false
var echo_multiplier := 2.0
var echo_slow := 0.0
var echo_slow_duration := 0.0
var echo_control := 0.0
var selected := false
var boss := false
# Part of the scenery. Spirits hurt it but cannot drag it away.
var rooted := false
var guards := Vector2.ZERO
var hit_curse_weight := 0.0
var control_resist := 0.0
var stun_left := 0.0
var root_left := 0.0
var slow_left := 0.0
var slow_amount := 0.0
# Where a skill is throwing this target, and for how much longer.
var _shove_to := Vector2.ZERO
var _shove_left := 0.0
# Nails of Nobara stuck in this target. They fall out after a while.
var nails := 0:
	set(value):
		nails = clampi(value, 0, MAX_NAILS)
		if nails == 0: _nail_left = 0.0
var _nail_left := 0.0

func pin(count := 1) -> void:
	if hp <= 0: return
	nails += count
	_nail_left = NAIL_SECONDS

func control_duration(kind: ControlKind, seconds: float, power: float) -> float:
	if boss and kind != ControlKind.SLOW: return 0.0
	return seconds * (1.0 + clampf(power, 0.0, BUILDS.limits["control"])) \
		* (1.0 - clampf(control_resist, 0.0, BUILDS.limits["control_resist"]))

func apply_control(kind: ControlKind, seconds: float, power := 0.0, slow := 0.0) -> void:
	if hp <= 0: return
	var duration := control_duration(kind, seconds, power)
	if duration <= 0.0: return
	match kind:
		ControlKind.STUN: stun_left = maxf(stun_left, duration)
		ControlKind.ROOT: root_left = maxf(root_left, duration)
		ControlKind.SLOW:
			slow_left = maxf(slow_left, duration)
			slow_amount = maxf(slow_amount, slow * (BUILDS.base["boss_slow_scale"] if boss else 1.0))

# Thrown by a skill to a point the caller has already kept inside the zone. Bosses and scenery stay where they are.
func shove(to: Vector2, seconds: float) -> void:
	if hp <= 0 or boss or rooted or level == 0: return
	_shove_to = position.lerp(to, 1.0 - clampf(control_resist, 0.0, BUILDS.limits["control_resist"]))
	_shove_left = seconds

func move_factor() -> float:
	return 0.0 if stun_left > 0.0 or root_left > 0.0 else 1.0 - clampf(slow_amount, 0.0, 1.0)

static var shadow := make_shadow()

static func make_shadow() -> GradientTexture2D:
	var texture := GradientTexture2D.new()
	texture.width = 128
	texture.height = 64
	texture.gradient = Gradient.new()
	texture.gradient.offsets = PackedFloat32Array([0, 0.44, 0.8, 1])
	texture.gradient.colors = PackedColorArray([Color("100b1ecb"), Color("140e24a0"), Color("19132d51"), Color("19132d00")])
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1, 0.5)
	return texture

func draw_contact(radius: float, offset := Vector2.ZERO) -> void:
	var half := radius * Vector2(1.22, 0.30)
	draw_texture_rect(shadow, Rect2(offset - half, half * 2), false)
	if not selected: return
	draw_set_transform(Vector2.ZERO, 0, Vector2(1, 0.23))
	draw_arc(Vector2.ZERO, radius + 10, 0, TAU, 48, Color("28152bd9"), 11, true)
	draw_arc(Vector2.ZERO, radius + 10, 0, TAU, 48, Color("ffdc76"), 6, true)
	draw_set_transform(Vector2.ZERO)

func draw_meter(radius: float, y: float, ratio: float, accent: Color, ornate := false) -> void:
	var track := Rect2(-radius, y, radius * 2, 14)
	draw_rect(track, Color("190f20"))
	if ornate or selected:
		draw_rect(track.grow(-1), Color("d49a54"), false, 2)
	var bar := track.grow(-3)
	draw_rect(bar, Color("4a2635"))
	bar.size.x = roundf(bar.size.x * clampf(ratio, 0, 1))
	if bar.size.x > 0:
		draw_rect(bar, accent.darkened(0.38))
		draw_rect(Rect2(bar.position, Vector2(bar.size.x, 6)), accent)
		draw_rect(Rect2(bar.position, Vector2(bar.size.x, 2)), accent.lightened(0.32))

func draw_target_arrow(tip: float) -> void:
	draw_colored_polygon([Vector2(-16,tip-23),Vector2(16,tip-23),Vector2(0,tip)],Color("42151c"))
	draw_colored_polygon([Vector2(-11,tip-20),Vector2(11,tip-20),Vector2(0,tip-5)],Color("ffdf79"))

# A shikigami landed a blow. Only opponents that must be held off care.
func press() -> void:
	pass

func reset() -> void:
	hp = max_hp
	flash = 0
	echo_timer = 0
	echo_critical = false
	echo_multiplier = 2.0
	echo_slow = 0.0
	echo_slow_duration = 0.0
	echo_control = 0.0
	stun_left = 0.0
	root_left = 0.0
	slow_left = 0.0
	slow_amount = 0.0
	_shove_left = 0.0
	nails = 0
	selected = false
	queue_redraw()

func strike(damage: int, critical: bool, critical_multiplier := 2.0) -> void:
	take_hit(roundi(damage * critical_multiplier) if critical else damage, critical)

func take_hit(damage: int, critical := false) -> void:
	var actual := mini(damage, hp)
	if actual <= 0: return
	hp -= actual
	damaged.emit(actual, critical)
	flash = 0.10
	queue_redraw()

func tick(dt: float,player_y: float) -> void:
	stun_left = maxf(0.0, stun_left - dt)
	root_left = maxf(0.0, root_left - dt)
	slow_left = maxf(0.0, slow_left - dt)
	if slow_left == 0.0: slow_amount = 0.0
	if _shove_left > 0.0:
		position = position.lerp(_shove_to, minf(1.0, dt / _shove_left))
		_shove_left = maxf(0.0, _shove_left - dt)
	if nails > 0:
		_nail_left -= dt
		if _nail_left <= 0.0: nails = 0
	z_index = 1 if player_y<position.y else -1
	if flash>0:
		flash = maxf(0,flash-dt)
		queue_redraw()
	if echo_timer>0:
		echo_timer -= dt
		if echo_timer <= 0 and hp > 0:
			var previous_hp := hp
			strike(echo_damage, echo_critical, echo_multiplier)
			if hp < previous_hp: echo_landed.emit()
			if echo_slow > 0.0: apply_control(ControlKind.SLOW, echo_slow_duration, echo_control, echo_slow)
			echo_critical = false
