extends RefCounted

const Catalog := preload("res://world/ui/handbook_catalog.gd")
const Entry := Catalog.Entry
const Art := preload("res://world/ui/hud_art.gd")
const SIZE := Vector2(1136, 684)
const SEARCH := Rect2(25, 60, 370, 43)
const DETAIL := Rect2(414, 178, 697, 480)
const PREV := Rect2(25, 616, 103, 42)
const NEXT := Rect2(292, 616, 103, 42)
const BACK := Rect2(435, 590, 202, 46)
const LINK_PREV := Rect2(918, 594, 82, 43)
const LINK_NEXT := Rect2(1009, 594, 82, 43)
const ROWS := 8
const LINKS := 6
enum Tab { GUIDE, ITEMS, BOSSES }
const TABS := ["Hướng dẫn", "Vật phẩm", "Boss"]
const GROUPS := [
	["Tất cả", "Tân thủ", "Hoạt động"],
	["Tất cả", Catalog.SUPPLY, Catalog.GEM, Catalog.GEAR, Catalog.SHOPS],
	["Tất cả", Catalog.HUNT, Catalog.STORY, Catalog.SOLO, Catalog.CUP],
]
var hud: CampusHUD
var open := false
var tab := Tab.GUIDE
var catalog: Catalog
var search: LineEdit
var results: Array[Entry] = []
var selected: Entry
var first := 0
var group := 0
var link_page := 0
var _from_boss: Entry
var _query := ""
var _previous_group := 0
var _previous_first := 0
var _previous_link_page := 0
var _lines := PackedStringArray()

func _init(owner: CampusHUD) -> void:
	hud = owner

func _setup_search() -> void:
	search = LineEdit.new()
	search.placeholder_text = "Tìm theo tên hoặc khu vực"
	search.max_length = 50
	search.clear_button_enabled = true
	search.add_theme_font_override("font", hud.font)
	search.add_theme_font_size_override("font_size", 20)
	search.add_theme_color_override("font_color", hud.IVORY)
	search.add_theme_color_override("font_placeholder_color", Color("dbbd93"))
	search.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	search.text_changed.connect(_search)
	search.text_submitted.connect(func(_text: String) -> void: search.release_focus())
	hud.add_child(search)

func toggle() -> void:
	open = not open
	if not search: _setup_search()
	search.visible = open
	if open:
		catalog = Catalog.new(hud.g)
		_select_tab(Tab.GUIDE)
	else:
		search.release_focus()
	hud.queue_redraw()

func origin() -> Vector2:
	return ((hud.size_ui() - SIZE) * 0.5).round()

func close_button() -> Rect2:
	return Rect2(origin() + Vector2(SIZE.x - 27, -19), Vector2(48, 48))

func tab_rect(index: int) -> Rect2:
	return Rect2(414 + index * 234, 60, 229, 44)

func group_rect(index: int) -> Rect2:
	return Rect2(414 + index * 139, 121, 135, 42)

func row(index: int) -> Rect2:
	return Rect2(25, 121 + index * 61, 370, 56)

func link_rect(index: int) -> Rect2:
	return Rect2(435 + (index % 2) * 330, 433 + floori(index / 2.0) * 50, 324, 45)

func _select_tab(next: Tab) -> void:
	tab = next
	group = 0
	search.text = ""
	_search("")

func _search(query: String) -> void:
	_from_boss = null
	first = 0
	results.clear()
	var entries := catalog.guides
	if tab == Tab.ITEMS: entries = catalog.items.values()
	if tab == Tab.BOSSES: entries = catalog.bosses
	var term := _normalized(query.strip_edges())
	for entry in entries:
		if group > 0 and entry.category != GROUPS[tab][group]: continue
		if term.is_empty() or _normalized(entry.title + " " + entry.subtitle).contains(term):
			results.append(entry)
	_select(null if results.is_empty() else results[0])

func _normalized(value: String) -> String:
	var result := value.to_lower()
	for vowels in ["aàáạảãâầấậẩẫăằắặẳẵ", "eèéẹẻẽêềếệểễ", "iìíịỉĩ", "oòóọỏõôồốộổỗơờớợởỡ", "uùúụủũưừứựửữ", "yỳýỵỷỹ", "dđ"]:
		for i in range(1, vowels.length()): result = result.replace(vowels[i], vowels[0])
	return result

func _select(entry: Entry) -> void:
	selected = entry
	link_page = 0
	_lines.clear()
	if not entry: return
	for line in entry.lines:
		for paragraph in line.split("\n"):
			var text := ""
			for word in paragraph.split(" ", false):
				var candidate := word if text.is_empty() else text + " " + word
				if hud.shop.width(candidate, 20) > 648:
					_lines.append(text)
					text = word
				else: text = candidate
			_lines.append(text)

func _view_item(index: int) -> void:
	_from_boss = selected
	_query = search.text
	_previous_group = group
	_previous_first = first
	_previous_link_page = link_page
	var item := catalog.items[selected.links[index]]
	var boss := _from_boss
	_select_tab(Tab.ITEMS)
	_from_boss = boss
	first = mini(results.find(item), maxi(0, results.size() - ROWS))
	_select(item)

func _go_back() -> void:
	var boss := _from_boss
	tab = Tab.BOSSES
	group = _previous_group
	search.text = _query
	_search(_query)
	first = _previous_first
	_select(boss)
	link_page = _previous_link_page

func _scroll(amount: int) -> void:
	first = clampi(first + amount, 0, maxi(0, results.size() - ROWS))

func _turn_links(amount: int) -> void:
	link_page = clampi(link_page + amount, 0, maxi(0, ceili(selected.links.size() / float(LINKS)) - 1))

func handle(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		if _from_boss: _go_back()
		else: toggle()
	elif event is InputEventMouseButton and event.pressed:
		var point: Vector2 = event.position / hud.scale
		var local := point - origin()
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			var amount := 1 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1
			if selected and DETAIL.has_point(local) and not selected.links.is_empty(): _turn_links(amount)
			else: _scroll(amount)
		elif event.button_index == MOUSE_BUTTON_LEFT:
			search.release_focus()
			if close_button().has_point(point): toggle()
			else: _click(local)
	hud.queue_redraw()

func _click(point: Vector2) -> void:
	for index in TABS.size():
		if not tab_rect(index).has_point(point): continue
		_select_tab(index as Tab)
		return
	for index in GROUPS[tab].size():
		if not group_rect(index).has_point(point): continue
		group = index
		_search(search.text)
		return
	if PREV.has_point(point): _scroll(-ROWS)
	elif NEXT.has_point(point): _scroll(ROWS)
	elif _from_boss and BACK.has_point(point): _go_back()
	elif selected and not selected.links.is_empty():
		if LINK_PREV.has_point(point): _turn_links(-1)
		elif LINK_NEXT.has_point(point): _turn_links(1)
		for index in mini(LINKS, selected.links.size() - link_page * LINKS):
			if not link_rect(index).has_point(point): continue
			_view_item(index + link_page * LINKS)
			return
	for index in mini(ROWS, results.size() - first):
		if not row(index).has_point(point): continue
		_select(results[first + index])
		return

func _box(local: Rect2) -> Rect2:
	return Rect2(origin() + local.position, local.size)

func draw() -> void:
	var at := origin()
	hud.Look.window(hud, Rect2(at, SIZE), "CẨM NANG", close_button().get_center())
	hud.shop.centered(Catalog.Sets.NAMES[hud.g.class_id] + "   ·   Cấp %d" % hud.g.level, Rect2(at + Vector2(780, 0), Vector2(300, 42)), 20, hud.GOLD)
	hud.Look.panel(hud, _box(SEARCH))
	search.position = at + SEARCH.position + Vector2(10, 0)
	search.size = SEARCH.size - Vector2(20, 0)
	for index in TABS.size():
		hud.Look.filter(hud, _box(tab_rect(index)), TABS[index], tab == index)
	for index in GROUPS[tab].size():
		hud.shop.button(_box(group_rect(index)), GROUPS[tab][index], group == index)
	for index in mini(ROWS, results.size() - first):
		var box := _box(row(index))
		var entry := results[first + index]
		hud.Look.card(hud, box, entry == selected)
		if not entry.icon.is_empty():
			Art.item(hud, entry.icon, box.position + Vector2(30, 28), 40)
			box = box.grow_individual(-50, 0, 0, 0)
		hud.shop.centered(entry.title, box.grow_individual(-9, 0, -9, -23), 20, hud.IVORY)
		hud.shop.centered(entry.subtitle, box.grow_individual(-9, -28, -9, -3), 16, hud.GOLD)
	hud.shop.button(_box(PREV), "Trước", false, first > 0)
	hud.shop.button(_box(NEXT), "Sau", false, first + ROWS < results.size())
	var count := "%d–%d / %d" % [mini(first + 1, results.size()), mini(first + ROWS, results.size()), results.size()]
	hud.text(count, at + Vector2(210, 644), 19, hud.IVORY)
	hud.Look.panel(hud, _box(DETAIL))
	if not selected:
		hud.shop.centered("Không tìm thấy kết quả. Thử tên khác hoặc chọn Tất cả.", _box(DETAIL), 21, hud.IVORY)
		return
	var center := at + Vector2(762, 207)
	hud.shop.centered(selected.title, Rect2(center - Vector2(318, 21), Vector2(636, 42)), 28, hud.GOLD)
	hud.shop.centered(selected.subtitle, Rect2(center + Vector2(-318, 18), Vector2(636, 30)), 19, hud.IVORY)
	hud.draw_line(at + Vector2(436, 264), at + Vector2(1089, 264), hud.Look.TAN, 1.5)
	var pitch := 24 if not selected.links.is_empty() else 31
	for index in _lines.size():
		hud.shop.label(_lines[index], at + Vector2(437, 290 + pitch * index), 20, hud.IVORY)
	if _from_boss: hud.shop.button(_box(BACK), "Quay lại boss", true)
	if not selected.links.is_empty(): _draw_drops()

func _draw_drops() -> void:
	var start := link_page * LINKS
	var total := selected.links.size()
	for index in mini(LINKS, total - start):
		var box := _box(link_rect(index))
		var id := selected.links[start + index]
		var item := catalog.items[id]
		hud.Look.card(hud, box, box.has_point(hud.get_local_mouse_position()))
		Art.item(hud, id, box.position + Vector2(26, 22), 34)
		var name := item.title
		if item.category == Catalog.GEAR: name += " · " + str(Catalog.Gear.rarity(id).name)
		hud.shop.centered(name, box.grow_individual(-49, 0, -6, 0), 18, hud.IVORY)
	hud.shop.label("Có thể rơi  ·  Chạm để xem  ·  %d / %d" % [link_page + 1, ceili(total / float(LINKS))], origin() + Vector2(436, 622), 19, hud.GOLD)
	hud.shop.button(_box(LINK_PREV), "Trước", false, start > 0)
	hud.shop.button(_box(LINK_NEXT), "Sau", false, start + LINKS < total)
