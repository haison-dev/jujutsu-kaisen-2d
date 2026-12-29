extends RefCounted

const SIZE := Vector2(954, 578)
const EVENTS := CampusGame.EVENTS
const ACTION := Rect2(492, 450, 286, 55)
var hud: CampusHUD
var open := false
var selected := 0

func _init(owner: CampusHUD) -> void:
	hud = owner

func origin() -> Vector2:
	return ((hud.size_ui() - SIZE) * 0.5).round()

func close_button() -> Rect2:
	return Rect2(origin() + Vector2(SIZE.x - 27, -19), Vector2(48, 48))

func row(index: int) -> Rect2:
	return Rect2(30, 78 + 154 * index, 292, 143)

func toggle() -> void:
	open = not open
	hud.queue_redraw()

func show_event(index: int) -> void:
	selected = index
	open = true
	hud.queue_redraw()

func handle(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		toggle()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var point: Vector2 = event.position / hud.scale
		if close_button().has_point(point):
			toggle()
			return
		var local := point - origin()
		for i in EVENTS.size():
			if row(i).has_point(local):
				show_event(i)
				return
		if ACTION.has_point(local) and _can_walk():
			toggle()
			hud.g.approach_instructor(selected)

func _can_walk() -> bool:
	if hud.g.dungeons.active or hud.g.zone_locked(hud.g.INSTRUCTOR_AREA): return false
	return not hud.g.in_npc_range(hud.g.INSTRUCTORS[selected])

func draw() -> void:
	var at := origin()
	var location := hud.g.zones[hud.g.INSTRUCTOR_AREA].title
	var requirement := hud.atlas.route_requirement(hud.g.INSTRUCTOR_AREA)
	hud.Look.window(hud, Rect2(at, SIZE), "HOẠT ĐỘNG", close_button().get_center())
	hud.text(location + "   ·   Khu giáo viên", at + Vector2(626, 29), 21, hud.IVORY)
	for i in EVENTS.size():
		var box := row(i)
		box.position += at
		hud.Look.card(hud, box, selected == i)
		hud.text(EVENTS[i], box.get_center() - Vector2(0, 6), 25, hud.IVORY)
		hud.text("Chưa mở", box.get_center() + Vector2(0, 28), 19, hud.GOLD)
	var detail := Rect2(at + Vector2(344, 78), Vector2(580, 451))
	hud.Look.panel(hud, detail)
	var middle := detail.get_center()
	hud.Look.glyph(hud, hud.Look.Glyph.ACTIVITIES, middle - Vector2(0, 156), 86)
	hud.text(EVENTS[selected], middle - Vector2(0, 72), 30, hud.GOLD)
	hud.text("Khu giáo viên  ·  " + location, middle - Vector2(0, 25), 22)
	var status := "Chưa mở đăng ký" if requirement.is_empty() else "Cần mở " + location
	hud.text(status, middle + Vector2(0, 38), 21, hud.GOLD)
	var note := "Điều kiện và phần thưởng chưa công bố." if requirement.is_empty() else requirement + " để mở khu vực."
	hud.text(note, middle + Vector2(0, 79), 19)
	var can_walk := _can_walk()
	var caption := "Đến gặp giáo viên"
	if hud.g.dungeons.active: caption = "Đang trong phó bản"
	elif not requirement.is_empty(): caption = "Khu vực chưa mở"
	elif not can_walk: caption = "Đã ở cạnh giáo viên"
	hud.shop.button(Rect2(at + ACTION.position, ACTION.size), caption, true, can_walk)
