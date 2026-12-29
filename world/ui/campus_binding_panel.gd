extends RefCounted

const Bindings := preload("res://world/settings/campus_bindings.gd")
const Art := preload("res://world/ui/hud_art.gd")
const Look := preload("res://world/ui/hud_look.gd")
const DRAG_DISTANCE := 8.0
const READY := Color("aaf985")
const WARNING := Color("ffad89")
var hud: CampusHUD
var open := false
var _skill := 0
var _item := ""
var _pressed := Vector2.INF
var _dragging := false
var _pointer := Vector2.ZERO
var _listening := -1
var _message := ""
var _color := READY

func _init(owner: CampusHUD) -> void:
	hud = owner

func close() -> void:
	open = false
	_listening = -1
	_pressed = Vector2.INF
	_dragging = false
	_message = ""

func arm_skill(id: int, point: Vector2) -> void:
	close()
	_skill = id
	_item = ""
	_pressed = point

func arm_item(id: String, point: Vector2) -> void:
	close()
	_item = id
	_skill = 0
	_pressed = point

func show_skill(id: int) -> void:
	arm_skill(id, Vector2.INF)
	_show()

func show_item(id: String) -> void:
	arm_item(id, Vector2.INF)
	_show()

func _show() -> void:
	open = true
	if hud.bag.open:
		hud.bag.character.rig.hide()
		hud.bag.hovered = ""

func _count() -> int:
	return Bindings.SKILL_SLOTS if _skill else Bindings.ITEM_SLOTS

func _key_index(index: int) -> int:
	return index if _skill else Bindings.SKILL_SLOTS + index

func frame() -> Rect2:
	var size := Vector2(1140 if _skill else 600, 458)
	var at := ((hud.size_ui() - size) * 0.5).round()
	# Leave both arcs clear when dragging onto the live HUD.
	if _skill:
		at.x -= 90
		at.y = 18
	return Rect2(at, size)

func source() -> Vector2:
	return frame().position + Vector2(82, 121)

func close_button() -> Vector2:
	return frame().position + Vector2(frame().size.x - 22, 20)

func card(index: int) -> Rect2:
	var pitch := (frame().size.x - 36) / _count()
	return Rect2(frame().position + Vector2(24 + pitch * index, 194), Vector2(pitch - 12, 136))

func key_button(index: int) -> Rect2:
	var box := card(index)
	return Rect2(box.position + Vector2(0, 148), Vector2(box.size.x, 43))

func _hud_slot(index: int) -> Vector2:
	return hud.skill_center(index + 1) if _skill else hud.shortcuts.potion(hud, index).get_center()

func _target(point: Vector2) -> int:
	for index in _count():
		if card(index).has_point(point): return index
		var over_slot := hud.over_skill(index + 1, point) if _skill else point.distance_to(_hud_slot(index)) < 43
		if _dragging and (key_button(index).has_point(point) or over_slot):
			return index
	return -1

func handle(event: InputEvent) -> bool:
	if not open and not _pressed.is_finite(): return false
	if hud.g.revival.waiting or hud.g.transition.visible or hud.g.director.scene != hud.g.director.Scene.NONE \
			or not (hud.lessons.open if _skill else hud.bag.open):
		close()
		return false
	if event is InputEventKey and event.pressed and not event.echo:
		if not open:
			close()
			return false
		if event.keycode == KEY_ESCAPE:
			if _listening < 0: close()
			else: _stop_listening()
		elif _listening >= 0:
			_change_key(event)
		return true
	if event is InputEventMouseMotion or event is InputEventMouseButton:
		_pointer = event.position / hud.scale
		if event is InputEventMouseMotion and not _dragging and _pressed.is_finite() and _pointer.distance_to(_pressed) > DRAG_DISTANCE:
			_dragging = true
			_show()
		if event is InputEventMouseButton:
			if event.button_index == MOUSE_BUTTON_LEFT:
				if event.pressed and open:
					_click(_pointer)
					return true
				if not event.pressed: return _release()
			elif event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
				close()
				return true
	return open

func _click(point: Vector2) -> void:
	if point.distance_to(close_button()) < 27:
		close()
		return
	_stop_listening()
	if point.distance_to(source()) < 55:
		_pressed = point
		return
	for index in _count():
		if key_button(index).has_point(point):
			_listening = index
			return
	var target := _target(point)
	if target >= 0: _assign(target)

func _release() -> bool:
	_pressed = Vector2.INF
	if not _dragging: return open
	var index := _target(_pointer)
	_dragging = false
	if index >= 0: _assign(index)
	else: _notice("Chưa gán. Hãy thả vào một ô được đánh dấu.", WARNING)
	return true

func _notice(message: String, color := READY) -> void:
	_message = message
	_color = color

func _stop_listening() -> void:
	_listening = -1
	_message = ""

func _change_key(event: InputEventKey) -> void:
	var code := event.keycode
	if event.ctrl_pressed or event.alt_pressed or event.meta_pressed or event.shift_pressed:
		_notice("Chỉ dùng một phím chữ hoặc số.", WARNING)
		return
	var bindings := hud.g.bindings
	var index := _key_index(_listening)
	var other := bindings.find_key(code)
	var old := bindings.label(index)
	var result := bindings.assign_key(index, code)
	if result == ERR_ALREADY_IN_USE:
		_notice("Phím %s đang dùng cho %s. Chọn phím khác." % [OS.get_keycode_string(code), Bindings.RESERVED[code]], WARNING)
	elif result == ERR_INVALID_PARAMETER:
		_notice("Hãy chọn một phím chữ hoặc số.", WARNING)
	elif result != OK:
		_notice("Không lưu được. Vẫn dùng phím cũ.", WARNING)
	else:
		_stop_listening()
		hud.skill_art.queue_redraw()
		var key := bindings.label(index)
		_notice("Đã đổi chỗ phím %s và %s." % [old, key] if other >= 0 and other != index else "Đã lưu phím %s." % key)

func _assign(index: int) -> void:
	var bindings := hud.g.bindings
	var result := bindings.assign_skill(index + 1, _skill) if _skill else bindings.assign_item(index, _item)
	if result != OK:
		_notice("Không lưu được. Các ô vẫn giữ nguyên.", WARNING)
		return
	hud.skill_art.queue_redraw()
	_notice("Đã gán %s vào phím %s." % [_name(_skill, _item), bindings.label(_key_index(index))])

func _name(skill: int, item: String) -> String:
	return hud.skill_caption(skill) if skill else hud.shortcuts.item_name(item)

func _icon(skill: int, item: String, at: Vector2, radius: float) -> void:
	if skill:
		hud.icon(skill + 2, at, radius)
		var state := hud.g.skills.skill_state(skill)
		if not state.is_learned: hud.draw_locked_skill(state, at, radius)
	else:
		Look.disc(hud, at, radius + 3)
		Art.item(hud, item, at, radius * 1.6)

func draw() -> void:
	var box := frame()
	var at := box.position
	var title := "GÁN KỸ NĂNG" if _skill else "GÁN VẬT PHẨM"
	Look.window(hud, box, title, close_button())
	Look.panel(hud, Rect2(at + Vector2(24, 64), Vector2(box.size.x - 48, 114)))
	_icon(_skill, _item, source(), 39)
	hud.shop.label(_name(_skill, _item), at + Vector2(148, 110), 26, Look.LIGHT)
	hud.shop.label("Kéo biểu tượng hoặc bấm ô muốn gán.", at + Vector2(148, 143), 19, Look.CREAM)
	var target := _target(_pointer)
	for index in _count():
		_draw_slot(index, target == index)
	var hint := "Bấm Đổi phím để đặt phím mới. Phím trùng sẽ đổi chỗ."
	if _listening >= 0: hint = "Nhấn một chữ hoặc số để gán. Esc để hủy."
	if _dragging: hint = "Thả vào ô bên trên hoặc ô trên thanh phím tắt."
	var show_message := not _message.is_empty() and not _dragging
	hud.shop.centered(_message if show_message else hint, Rect2(at + Vector2(20, 394), Vector2(box.size.x - 40, 53)), 19, _color if show_message else Look.CREAM)
	if _dragging: _icon(_skill, _item, _pointer + Vector2(0, -20), 28)

func _draw_slot(index: int, hover: bool) -> void:
	var bindings := hud.g.bindings
	var skill := bindings.skill(index + 1) if _skill else 0
	var item := "" if _skill else bindings.item(index)
	var current := skill == _skill and item == _item
	var box := card(index)
	var center := box.get_center()
	var label := bindings.label(_key_index(index))
	Look.card(hud, box, hover or current)
	_icon(skill, item, center - Vector2(0, 12), 32)
	Look.key(hud, hud, box.position + Vector2(23, 23), label)
	if current: Look.check(hud, Vector2(box.end.x - 23, box.position.y + 23), 17)
	hud.shop.centered(_name(skill, item), Rect2(box.position + Vector2(6, 96), Vector2(box.size.x - 12, 31)), 18, Look.LIGHT)
	var listening := _listening == index
	hud.shop.button(key_button(index), "Nhấn phím…" if listening else "Đổi phím  ·  " + label, listening)
	if _dragging:
		var spot := _hud_slot(index)
		hud.draw_circle(spot, 44, Look.AMBER if hover else Look.CREAM)
		_icon(skill, item, spot, 34)
		Look.key(hud, hud, spot + Vector2(0, 36), label)
