extends RefCounted

const SIZE := Vector2(784, 558)
const SYSTEM := ["effects", "music", "screen"]
const Gear := preload("res://world/equipment/hunt_equipment.gd")
const GAMEPLAY := ["radius", "hp", "ce", "yen", "gear", "materials", "salvage_tier", "salvage_keep"]
const LABELS := {"effects":"Âm thanh hiệu ứng", "music":"Nhạc nền", "screen":"Màn hình",
	"radius":"Phạm vi Auto", "hp":"Tự dùng thuốc HP", "ce":"Tự dùng thuốc CE",
	"yen":"Nhặt Yên", "gear":"Nhặt trang bị", "materials":"Nhặt nguyên liệu",
	"salvage_tier":"Phân giải đến độ hiếm", "salvage_keep":"Giữ đồ có dòng"}
const INK := Color("fff3d8")
const GOLD := Color("ffdb85")
var open := false
var gameplay := false
var draft := {}
var dragging := -1
var error := ""

func show_panel(hud: CampusHUD, is_gameplay: bool) -> void:
	gameplay = is_gameplay
	open = true
	draft = hud.g.settings.values.duplicate()
	dragging = -1
	error = ""
	hud.g.settings.play_effect()

func origin(hud: CampusHUD) -> Vector2:
	return ((hud.size_ui() - SIZE) * 0.5).round()

func row(at: Vector2, i: int) -> Rect2:
	return Rect2(at + Vector2(38, 104 + i * (40 if gameplay else 52)), Vector2(708, 38 if gameplay else 50))

func track(box: Rect2) -> Rect2:
	return Rect2(box.position + Vector2(236, 21), Vector2(312, 8))

func button(at: Vector2, apply: bool) -> Rect2:
	return Rect2(at + Vector2(402 if apply else 216, 477), Vector2(166, 46))

func logout_button(at: Vector2) -> Rect2:
	return Rect2(at + Vector2(255, 334), Vector2(274, 52))

func logout(stage: CampusGame) -> void:
	stage.checkpoint()
	if stage.save_failed:
		error = "Chưa lưu được tiến độ, hãy thử lại."
		return
	var tree := stage.get_tree()
	tree.set_meta("show_login", true)
	if tree.change_scene_to_file("res://world/ui/entrance/entrance.tscn") != OK:
		error = "Không mở được màn đăng nhập."

func slide(hud: CampusHUD, at: Vector2, x: float) -> void:
	var bar := track(row(at, dragging))
	var fraction := clampf((x - bar.position.x) / bar.size.x, 0, 1)
	var key: String = (GAMEPLAY if gameplay else SYSTEM)[dragging]
	if key == "radius":
		var limit := hud.g.settings.max_radius
		var radius := maxi(100, roundi(fraction * limit / 100.0) * 100)
		draft.radius = 0 if radius == limit else radius
	else:
		draft[key] = roundi(fraction * 100)
		if not gameplay: hud.g.settings.set_audio(draft)

func close(hud: CampusHUD, apply: bool) -> void:
	var settings := hud.g.settings
	if apply and not settings.save(draft):
		error = "Không lưu được. Hãy thử lại."
		return
	if not apply: settings.set_audio(settings.values)
	open = false
	dragging = -1
	if apply and not hud.g.auto_combat.contains(hud.g.hero.position):
		hud.g.stop_auto(true)
		hud.shop.notify_player("Đã dừng Auto vì bạn ở ngoài phạm vi mới.")
	settings.play_effect()

func handle(hud: CampusHUD, event: InputEvent) -> void:
	var at := origin(hud)
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE: close(hud, false)
		elif event.keycode == KEY_ENTER: close(hud, true)
		return
	if event is InputEventMouseMotion and dragging >= 0:
		slide(hud, at, event.position.x / hud.scale.x)
		return
	if not event is InputEventMouseButton or event.button_index != MOUSE_BUTTON_LEFT: return
	if not event.pressed:
		if dragging >= 0 and not gameplay: hud.g.settings.play_effect()
		dragging = -1
		return
	var point: Vector2 = event.position / hud.scale
	if not gameplay and logout_button(at).has_point(point):
		logout(hud.g)
		return
	if hud.shop.close_rect(at, SIZE).has_point(point):
		close(hud, false)
		return
	for apply in [false, true]:
		if button(at, apply).has_point(point):
			close(hud, apply)
			return
	var keys := GAMEPLAY if gameplay else SYSTEM
	for i in keys.size():
		var box := row(at, i)
		if not box.has_point(point): continue
		var key: String = keys[i]
		if draft[key] is bool:
			draft[key] = not draft[key]
		elif key == "screen":
			var step := -1 if point.x < box.position.x + 450 else 1
			draft.screen = posmod(draft.screen + step, hud.g.settings.SIZES.size())
		elif key in ["salvage_tier", "salvage_keep"]:
			var step := -1 if point.x < box.get_center().x + 110 else 1
			if key == "salvage_tier": draft[key] = posmod(draft[key] + step + 1, Gear.RARITIES.size() + 1) - 1
			else: draft[key] = posmod(draft[key] + step, Gear.AFFIXES.maximums.size() + 1)
		elif track(box).grow(16).has_point(point):
			dragging = i
			slide(hud, at, point.x)
			return
		else: return
		hud.g.settings.play_effect()
		return

func draw(hud: CampusHUD) -> void:
	var at := origin(hud)
	var shop := hud.shop
	var keys := GAMEPLAY if gameplay else SYSTEM
	shop.frame(at, SIZE, "THIẾT LẬP" if gameplay else "CÀI ĐẶT", shop.close_rect(at, SIZE))
	hud.Look.panel(hud, Rect2(at + Vector2(30, 94), Vector2(724, 366)))
	for i in keys.size():
		var key: String = keys[i]
		var box := row(at, i)
		if i % 2 == 0: hud.draw_rect(box, Color("ffffff10"))
		shop.label(LABELS[key], box.position + Vector2(17,26 if gameplay else 32), 18, INK)
		if key == "screen":
			for side in [-1, 1]:
				var arrow := Rect2(box.position + Vector2(430 + side * 192, 5), Vector2(44,40))
				shop.button(arrow, "‹" if side < 0 else "›", true)
			shop.centered(hud.g.settings.SCREENS[draft.screen], Rect2(box.position + Vector2(302,0), Vector2(300,50)), 19, INK)
		elif key in ["salvage_tier", "salvage_keep"]:
			var option: int = draft[key]
			var name := "Tắt"
			if key == "salvage_tier" and option >= 0: name = Gear.RARITIES[option].name
			elif key == "salvage_keep": name = "Không lọc dòng" if option == 0 else Gear.STAT_NAMES[Gear.AFFIXES.maximums.keys()[option - 1]]
			for side in [-1, 1]:
				var arrow := Rect2(box.position + Vector2(450 + side * 176, 2), Vector2(46, 34))
				shop.button(arrow, "‹" if side < 0 else "›", true)
			shop.centered(name, Rect2(box.position + Vector2(327, 0), Vector2(291, box.size.y)), 17, INK)
		elif draft[key] is bool:
			var enabled: bool = draft[key]
			var toggle := box.position + Vector2(640, 25)
			hud.paper(Rect2(toggle - Vector2(30,14), Vector2(60,28)), Color("3f9a2c") if enabled else Color("4a3528"), 14, shop.BORDER)
			hud.draw_circle(toggle + Vector2(15 if enabled else -15, 0), 10, GOLD)
			shop.label("Bật" if enabled else "Tắt", toggle - Vector2(82,-6), 16, INK)
		else:
			draw_slider(hud, box, key)
	var hint := "Tâm là vị trí bật Auto  ·  Ưu tiên HP  ·  Hồi thuốc 3 giây" if gameplay else "Kích thước cửa sổ tự vừa màn hình  ·  F11 để đổi nhanh"
	if not gameplay:
		shop.centered("Đăng nhập lại để chọn nhân vật khác.", row(at, 3), 19, INK)
		shop.button(logout_button(at), "Lưu và đăng xuất")
	shop.centered(error if error else hint, Rect2(at + Vector2(42,417), Vector2(700,38)), 16, INK if error.is_empty() else shop.RED)
	shop.button(button(at, false), "Hủy")
	shop.button(button(at, true), "Áp dụng", true)

func draw_slider(hud: CampusHUD, box: Rect2, key: String) -> void:
	var value: int = draft[key]
	var fraction := value / 100.0
	var caption := "%d%%" % value
	if key == "radius":
		fraction = float(value) / hud.g.settings.max_radius if value else 1.0
		caption = "%d ô" % value if value else "Toàn bản đồ"
	elif gameplay:
		caption = "≤ %d%%" % value if value else "Tắt"
	var bar := track(box)
	var knob := bar.position + Vector2(bar.size.x * fraction, 4)
	hud.draw_rect(bar.grow(1), hud.Look.INK)
	hud.draw_rect(Rect2(bar.position, Vector2(bar.size.x * fraction, 8)), hud.Look.AMBER)
	hud.draw_circle(knob, 12, hud.Look.INK, true, -1, true)
	hud.draw_circle(knob, 9, GOLD, true, -1, true)
	hud.shop.centered(caption, Rect2(box.position + Vector2(562,0), Vector2(142,50)), 17, INK)
