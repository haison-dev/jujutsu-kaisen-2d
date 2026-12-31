extends RefCounted

const SIZE := Vector2(954, 578)
const EVENTS := CampusGame.EVENTS
const DETAIL := Rect2(344, 78, 580, 451)
const ACTION := Rect2(492, 450, 286, 55)
var hud: CampusHUD
var open := false
var selected := 0
var _instructor := -1
var _error := ""
var _schedule := ""
var _goals := ""
var _summary := PackedStringArray()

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
	_instructor = -1
	if open: _select(selected)
	else: hud.queue_redraw()

# Only a choice in the NPC menu opens registration.
func show_event(index: int) -> void:
	_instructor = index
	open = true
	_select(index)

func _select(index: int) -> void:
	selected = index
	_error = ""
	var board := hud.g.dungeons.activities
	var activity := board.list[index]
	_summary = activity.summary.split(". ", false)
	_schedule = activity.schedule()
	_goals = ""
	var band := board.band(hud.g)
	if index == board.HUNT and band >= 0:
		var goals := PackedStringArray()
		for goal in board.RULES.bands[band].goals: goals.append(str(goal))
		_goals = "Mốc thưởng   ·   " + "   /   ".join(goals) + " điểm"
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
				_select(i)
				return
		if ACTION.has_point(local): _act()

func _at_instructor() -> bool:
	return _instructor == selected and hud.g.in_npc_range(hud.g.INSTRUCTORS[selected])

func _act() -> void:
	var stage := hud.g
	if stage.dungeons.active or stage.zone_locked(stage.INSTRUCTOR_AREA): return
	if not _at_instructor():
		toggle()
		stage.approach_instructor(selected)
		return
	var board := stage.dungeons.activities
	if not board.blocked(stage, selected).is_empty(): return
	if board.enter(stage, selected):
		toggle()
	else:
		_error = hud.shop.message
		hud.queue_redraw()

func draw() -> void:
	var at := origin()
	var board := hud.g.dungeons.activities
	var activity := board.list[selected]
	var location := hud.g.zones[hud.g.INSTRUCTOR_AREA].title
	var requirement := hud.atlas.route_requirement(hud.g.INSTRUCTOR_AREA)
	hud.Look.window(hud, Rect2(at, SIZE), "HOẠT ĐỘNG", close_button().get_center())
	hud.text(location + "   ·   Khu giáo viên", at + Vector2(626, 29), 21, hud.IVORY)
	for i in EVENTS.size():
		var box := row(i)
		box.position += at
		hud.Look.card(hud, box, selected == i)
		hud.text(EVENTS[i], box.get_center() - Vector2(0, 6), 25, hud.IVORY)
		hud.text(board.status(hud.g, i), box.get_center() + Vector2(0, 28), 19, hud.GOLD)
	var detail := Rect2(at + DETAIL.position, DETAIL.size)
	hud.Look.panel(hud, detail)
	var middle := detail.get_center()
	hud.Look.glyph(hud, hud.Look.Glyph.ACTIVITIES, middle - Vector2(0, 168), 70)
	hud.text(activity.title, middle - Vector2(0, 100), 30, hud.GOLD)
	if not _schedule.is_empty(): hud.text(_schedule, middle - Vector2(0, 62), 23, hud.IVORY)
	if not _goals.is_empty(): hud.text(_goals, middle + Vector2(0, 55), 19, hud.GOLD)
	for i in _summary.size():
		hud.text(_summary[i].trim_suffix(".") + ".", middle + Vector2(0, -20 + i * 29), 20)
	var blocked := board.blocked(hud.g, selected)
	var note := blocked if not blocked.is_empty() else _error
	if not requirement.is_empty(): note = requirement + " để mở khu vực."
	if note.is_empty(): note = "Bấm giáo viên để đăng ký." if not _at_instructor() else "Vào thi sẽ dùng một lượt."
	hud.text(note, middle + Vector2(0, 106), 20, hud.IVORY)
	var caption := "Đến gặp giáo viên"
	var enabled := not hud.g.dungeons.active and requirement.is_empty()
	if hud.g.dungeons.active: caption = "Đang trong phó bản"
	elif not requirement.is_empty(): caption = "Khu vực chưa mở"
	elif _at_instructor():
		enabled = blocked.is_empty()
		caption = "Vào thi" if enabled else "Chưa thể tham gia"
	hud.shop.button(Rect2(at + ACTION.position, ACTION.size), caption, true, enabled)
