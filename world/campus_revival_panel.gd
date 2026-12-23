extends RefCounted

const Art := preload("res://world/hud_art.gd")
const Shop := preload("res://world/campus_shop.gd")
const Economy := preload("res://world/hunt_economy.gd")
const SIZE := Vector2(664, 218)

func bounds(hud: CampusHUD) -> Rect2:
	var screen: Vector2 = hud.size_ui()
	var feet: Vector2 = hud.get_viewport().canvas_transform * hud.g.hero.position / hud.scale
	var y := screen.y - SIZE.y - 26
	if feet.y + 22 > y:
		y = 26
	return Rect2(Vector2(roundf((screen.x - SIZE.x) * 0.5), y), SIZE)

func button(hud: CampusHUD, on_site: bool) -> Rect2:
	return Rect2(bounds(hud).position + Vector2(342 if on_site else 30, 110), Vector2(292, 57))

func click(hud: CampusHUD, point: Vector2) -> void:
	for on_site in [false, true]:
		if button(hud, on_site).has_point(point):
			hud.g.revival.choose(hud.g, on_site)
			return

func draw(hud: CampusHUD) -> void:
	var panel := bounds(hud)
	var p := panel.position
	var shop = hud.shop
	var count: int = hud.g.progress.inventory.get(Economy.REVIVE, 0)
	hud.draw_rect(Rect2(Vector2.ZERO, hud.size_ui()), Color("130f223d"))
	hud.paper(panel, Color("301822f9"), 14, Shop.BORDER)
	hud.paper(panel.grow(-5), Color("301822"), 10, Color("815337"))
	if hud.g.map_index == hud.g.Story.JOGO:
		shop.centered("ĐẤU TẬP VỚI JOGO", Rect2(p + Vector2(0,16), Vector2(SIZE.x,40)), 25, Shop.GOLD)
		shop.centered("Bắt đầu lại từ đường núi, không tốn bùa.", Rect2(p + Vector2(0,56), Vector2(SIZE.x,40)), 20, Shop.CREAM)
		shop.button(button(hud, false), "Về trường")
		shop.button(button(hud, true), "Thử lại", true)
		return
	Art.control(hud, Rect2(p + Vector2(176, -19), Vector2(312, 58)), Art.RED)
	shop.centered("HỒI SINH", Rect2(p + Vector2(176, -19), Vector2(312, 58)), 25, Shop.CREAM)
	Art.item(hud, Economy.REVIVE, p + Vector2(212, 73), 50)
	shop.centered("Bùa hồi sinh   × %d" % count, Rect2(p + Vector2(242, 48), Vector2(230, 48)), 22, Shop.GOLD)
	shop.button(button(hud, false), "Về làng", count == 0)
	shop.button(button(hud, true), "Hồi sinh tại chỗ", true, count > 0)
	var note: String = hud.g.revival.message
	if note.is_empty():
		note = "Về làng miễn phí  ·  Hồi sinh tại chỗ dùng 1 bùa" if count > 0 else (
			"Về làng miễn phí  ·  Mua bùa tại Maki với %d Yên" % Economy.CATALOG[Economy.REVIVE].buy)
	shop.centered(note, Rect2(p + Vector2(12, 170), Vector2(SIZE.x - 24, 36)), 18, Shop.CREAM)
