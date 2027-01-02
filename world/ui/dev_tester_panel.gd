extends CanvasLayer

signal teleport_requested(map_index: int)
signal level_requested(level: int)
signal stats_requested(points: Dictionary[String, int])
signal yen_requested(yen: int)
signal refill_requested
signal invulnerability_requested(is_enabled: bool)
signal replay_requested
signal cooldown_reset_requested

const Look := preload("res://world/ui/hud_look.gd")
const FONT := preload("res://world/ui/art/FiraSansCondensed-Bold.ttf")
const Progress := preload("res://world/progression/hunt_progress.gd")
const Potential := preload("res://world/ui/inventory/campus_potential.gd")
const CONTROL_HEIGHT := 44.0

var _veil := ColorRect.new()
var _frame := PanelContainer.new()
var _body := VBoxContainer.new()
var _maps := OptionButton.new()
var _current_map := Label.new()
var _teleport := Button.new()
var _level := SpinBox.new()
var _yen := SpinBox.new()
var _stats: Dictionary[String, SpinBox] = {}
var _points := Label.new()
var _potential_toggle := Button.new()
var _potential_fields := VBoxContainer.new()
var _invulnerability := Button.new()
var _replay := Button.new()
var _status := Label.new()

func _ready() -> void:
	layer = 10
	_veil.color = Color(Look.DISC, 0.72)
	_veil.mouse_filter = Control.MOUSE_FILTER_STOP
	_veil.hide()
	add_child(_veil)
	_veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_veil.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.add_child(_frame)
	_frame.theme = _make_theme()
	_frame.custom_minimum_size.x = 676
	_frame.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	_frame.draw.connect(func(): Look.panel(_frame, Rect2(Vector2.ZERO, _frame.size)))
	var margin := MarginContainer.new()
	for edge: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + edge, 16)
	_frame.add_child(margin)
	margin.add_child(_body)
	_body.add_theme_constant_override("separation", 6)
	_build_header()
	_build_travel()
	_build_combat()
	_build_character()
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.clip_text = true
	_status.add_theme_font_size_override("font_size", 21)
	_status.custom_minimum_size.y = 28
	_body.add_child(_status)

func open(map_names: PackedStringArray, map_index: int, level: int, points: Dictionary[String, int], yen: int, is_invulnerable: bool, can_replay: bool) -> void:
	_maps.clear()
	for map_name: String in map_names:
		_maps.add_item(map_name)
	_maps.disabled = map_names.is_empty()
	update_map(map_index)
	_potential_toggle.set_pressed_no_signal(false)
	_show_potential(false)
	update_character(level, points, yen, is_invulnerable, can_replay)
	set_status("")
	_veil.show()
	if not _maps.disabled:
		_maps.grab_focus()

func close() -> void:
	_maps.get_popup().hide()
	var focused := get_viewport().gui_get_focus_owner()
	if focused and _veil.is_ancestor_of(focused):
		focused.release_focus()
	_veil.hide()

func is_open() -> bool:
	return _veil.is_visible_in_tree()

func update_map(map_index: int) -> void:
	var has_map := map_index >= 0 and map_index < _maps.item_count
	_maps.select(map_index if has_map else -1)
	_current_map.text = "Đang ở · " + _maps.get_item_text(map_index) if has_map else ""
	_teleport.disabled = not has_map

func update_character(level: int, points: Dictionary[String, int], yen: int, is_invulnerable: bool, can_replay: bool) -> void:
	_level.set_value_no_signal(level)
	_yen.set_value_no_signal(yen)
	update_points(points)
	_invulnerability.set_pressed_no_signal(is_invulnerable)
	_update_invulnerability(is_invulnerable)
	_replay.disabled = not can_replay

func update_points(points: Dictionary[String, int]) -> void:
	for id: String in _stats:
		_stats[id].set_value_no_signal(points.get(id, 0))
	_points.text = "Còn %d điểm" % points["free_points"] if points.has("free_points") else ""

func set_status(message: String) -> void:
	_status.text = message

func _build_header() -> void:
	var row := _row(_body)
	var header := VBoxContainer.new()
	header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_theme_constant_override("separation", 0)
	row.add_child(header)
	var title := _label(header, "Công cụ kiểm thử")
	title.add_theme_font_size_override("font_size", 31)
	_label(header, "Tiến độ chỉ lưu trong phiên này.", Look.CREAM).add_theme_font_size_override("font_size", 21)
	var dismiss := _button(row, "Đóng", close, 88)
	dismiss.size_flags_horizontal = Control.SIZE_FILL
	dismiss.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	dismiss.tooltip_text = "Esc hoặc F10"

func _build_travel() -> void:
	var heading := _row(_body)
	_label(heading, "Bản đồ", Look.CREAM)
	_current_map.clip_text = true
	_current_map.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_current_map.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_current_map.add_theme_font_size_override("font_size", 21)
	heading.add_child(_current_map)
	var row := _row(_body)
	_maps.name = "MapSelector"
	_maps.action_mode = BaseButton.ACTION_MODE_BUTTON_RELEASE
	_maps.custom_minimum_size.y = CONTROL_HEIGHT
	_maps.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_maps.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_maps.fit_to_longest_item = false
	row.add_child(_maps)
	_maps.get_popup().theme = _frame.theme
	_maps.item_selected.connect(func(index: int): _teleport.disabled = index < 0)
	_teleport.name = "Teleport"
	_teleport.text = "Dịch chuyển"
	_teleport.pressed.connect(_request_teleport)
	_add_button(row, _teleport)
	_teleport.size_flags_horizontal = Control.SIZE_FILL

func _build_character() -> void:
	var fields := _row(_body)
	var levels := _row(fields)
	var currency := _row(fields)
	levels.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	currency.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_label(levels, "Cấp")
	_number(levels, _level, "Level", 1, Progress.GROWTH.MAX_LEVEL)
	_level.custom_minimum_size.x = 80
	var set_level := _button(levels, "Đặt cấp", func(): level_requested.emit(_read_number(_level)))
	set_level.size_flags_horizontal = Control.SIZE_FILL
	_label(currency, "Yên")
	_number(currency, _yen, "Yen", 0, 0x7fffffff)
	var set_yen := _button(currency, "Đặt Yên", func(): yen_requested.emit(_read_number(_yen)))
	set_yen.size_flags_horizontal = Control.SIZE_FILL
	_build_potential()

func _build_potential() -> void:
	var heading := _row(_body)
	_potential_toggle.name = "PotentialToggle"
	_potential_toggle.toggle_mode = true
	_potential_toggle.toggled.connect(_show_potential)
	_add_button(heading, _potential_toggle)
	_potential_toggle.size_flags_horizontal = Control.SIZE_FILL
	_points.add_theme_font_size_override("font_size", 21)
	heading.add_child(_points)
	_potential_fields.name = "PotentialFields"
	_potential_fields.add_theme_constant_override("separation", 6)
	_body.add_child(_potential_fields)
	_show_potential(false)

	var attributes := GridContainer.new()
	attributes.columns = 2
	attributes.add_theme_constant_override("h_separation", 18)
	attributes.add_theme_constant_override("v_separation", 6)
	_potential_fields.add_child(attributes)
	for id: String in Progress.ATTRIBUTES:
		var row := _row(attributes)
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_label(row, Potential.NAMES[id]).custom_minimum_size.x = 112
		var stat := SpinBox.new()
		_stats[id] = stat
		_number(row, stat, id, 0, Progress.GROWTH.MAX_POINTS_PER_LEVEL * (Progress.GROWTH.MAX_LEVEL - 1))
	var action := _button(_potential_fields, "Đặt điểm tiềm năng", _request_stats)
	action.size_flags_horizontal = Control.SIZE_SHRINK_END

func _show_potential(is_expanded: bool) -> void:
	if not is_expanded and _potential_fields.visible:
		for stat: SpinBox in _stats.values():
			stat.apply()
	_potential_toggle.text = "Thu gọn tiềm năng" if is_expanded else "Chỉnh tiềm năng"
	_potential_fields.visible = is_expanded

func _build_combat() -> void:
	var row := _row(_body)
	_invulnerability.name = "Invulnerability"
	_invulnerability.toggle_mode = true
	_invulnerability.toggled.connect(func(is_enabled: bool):
		_update_invulnerability(is_enabled)
		invulnerability_requested.emit(is_enabled))
	_add_button(row, _invulnerability)
	_button(row, "Hồi HP và CE", func(): refill_requested.emit())
	_button(row, "Xóa hồi chiêu", func(): cooldown_reset_requested.emit())
	_replay.name = "ReplayStoryFight"
	_replay.text = "Đánh lại trận"
	_replay.tooltip_text = "Đánh lại trận cốt truyện ở khu hiện tại"
	_replay.pressed.connect(func(): replay_requested.emit())
	_add_button(row, _replay)

func _row(parent: Container) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	parent.add_child(row)
	return row

func _label(parent: Container, caption: String, tint := Look.LIGHT) -> Label:
	var label := Label.new()
	label.text = caption
	label.add_theme_color_override("font_color", tint)
	parent.add_child(label)
	return label

func _number(parent: Container, field: SpinBox, field_name: String, minimum: int, maximum: int) -> void:
	field.name = field_name
	field.min_value = minimum
	field.max_value = maximum
	field.custom_minimum_size = Vector2(130, CONTROL_HEIGHT)
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(field)
	field.get_line_edit().max_length = 10

func _button(parent: Container, caption: String, action: Callable, width := 0.0) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size.x = width
	button.pressed.connect(action)
	_add_button(parent, button)
	return button

func _add_button(parent: Container, button: Button) -> void:
	button.custom_minimum_size.y = CONTROL_HEIGHT
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	parent.add_child(button)

func _request_teleport() -> void:
	if _maps.selected >= 0:
		teleport_requested.emit(_maps.selected)

func _request_stats() -> void:
	var points: Dictionary[String, int] = {}
	for id: String in _stats:
		points[id] = _read_number(_stats[id])
	stats_requested.emit(points)

func _read_number(field: SpinBox) -> int:
	field.apply()
	return roundi(field.value)

func _update_invulnerability(is_enabled: bool) -> void:
	_invulnerability.text = "Bất tử · Bật" if is_enabled else "Bất tử · Tắt"

func _make_theme() -> Theme:
	var theme := Theme.new()
	theme.default_font = FONT
	theme.default_font_size = 24
	theme.set_color("font_color", "Label", Look.LIGHT)
	var focus := _box(Color.TRANSPARENT, Look.AMBER)
	for type: String in ["Button", "OptionButton"]:
		theme.set_stylebox("normal", type, _box(Look.CREAM, Look.INK))
		theme.set_stylebox("hover", type, _box(Look.LIGHT, Look.TAN))
		theme.set_stylebox("pressed", type, _box(Look.AMBER, Look.INK))
		theme.set_stylebox("disabled", type, _box(Look.INK, Look.TAN))
		theme.set_stylebox("focus", type, focus)
		for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
			theme.set_color(state, type, Look.INK)
		theme.set_color("font_disabled_color", type, Look.CREAM)
	theme.set_color("icon_normal_color", "OptionButton", Look.INK)
	theme.set_color("icon_hover_color", "OptionButton", Look.INK)
	theme.set_stylebox("normal", "LineEdit", _box(Look.DISC, Look.TAN))
	theme.set_stylebox("focus", "LineEdit", focus)
	theme.set_color("font_color", "LineEdit", Look.LIGHT)
	theme.set_stylebox("panel", "PopupMenu", _box(Look.DISC, Look.TAN))
	theme.set_stylebox("hover", "PopupMenu", _box(Look.INK, Look.TAN))
	theme.set_color("font_color", "PopupMenu", Look.LIGHT)
	theme.set_color("font_hover_color", "PopupMenu", Look.LIGHT)
	theme.set_constant("v_separation", "PopupMenu", 8)
	return theme

func _box(fill: Color, edge: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = edge
	box.set_border_width_all(2)
	box.set_corner_radius_all(5)
	box.content_margin_left = 10
	box.content_margin_right = 10
	return box
