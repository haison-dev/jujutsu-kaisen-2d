extends RefCounted

const Economy := preload("res://world/hunt_economy.gd")
const PANEL := Vector2(1112, 680)
const COLUMNS := 2
enum Service { BUY, EXCHANGE, QUEST }
const SERVICE_LABELS := ["Mua hàng", "Đổi ấn chú cụ", "Nhiệm vụ phụ"]
const CARD_SIZE := Vector2(514, 148)
const Art := preload("res://world/hud_art.gd")
const RED := Color("7a251e")
const BORDER := Color("b37a40")
const CREAM := Color("fff3d8")
const GOLD := Color("f5cb80")
const DARK := Color("301b23")
const MUTED := Color("d5bcb3")
const FOOTER := "Mỗi lần mua 1 món. Hai loại thuốc dùng chung hồi chiêu %d giây."
const ACCENTS := {
	Economy.HP: Color("ff897c"), Economy.CE: Color("5ce1df"),
	Economy.SHARD: Color("cfadff"), Economy.BAG: GOLD,
	Economy.STONE: Color("37d2c7"),
	Economy.REVIVE: Color("7ce1c5"),
	"cloud_imprint": Color("ff9b62"), "glasses_imprint": Color("75e3c3"),
}

var hud: CampusHUD
var stage: CampusGame
var font := SystemFont.new()
var message := ""
var remaining := 0.0
var exchanging := false
var quest_open := false
var products: Array[String] = []

func _init(owner_hud: CampusHUD) -> void:
	hud = owner_hud
	stage = hud.g
	for id in Economy.CATALOG:
		if Economy.CATALOG[id].buy > 0:
			products.append(id)
	font.font_names = PackedStringArray(["Segoe UI", "Tahoma", "Arial", "DejaVu Sans"])
	font.font_weight = 600

func notify_player(note: String) -> void:
	message = note
	remaining = 2.4

func tick(dt: float) -> void:
	remaining = maxf(0, remaining - dt)

func toggle() -> void:
	stage.shop_open = not stage.shop_open
	select_service(Service.BUY)

func select_service(service: Service) -> void:
	quest_open = service == Service.QUEST
	exchanging = service == Service.EXCHANGE
	remaining = 0

func available_services() -> int:
	return SERVICE_LABELS.size() if stage.progress.forest_complete else Service.QUEST

func choose_service(point: Vector2) -> void:
	if not stage.near_vendor(): return
	for i in available_services():
		if hud.service_button(i).has_point(point):
			stage.dialogue = false
			stage.shop_open = true
			select_service(i as Service)
			return

func tab(exchange: bool) -> Rect2:
	return Rect2(origin() + Vector2(431 if exchange else 226, 84), Vector2(198,49))

func origin() -> Vector2:
	return ((hud.size_ui() - PANEL) * 0.5).round()

func close_button() -> Rect2:
	return close_rect(origin(), PANEL)

func close_rect(p: Vector2, size: Vector2) -> Rect2:
	return Rect2(p + Vector2(size.x - 82, 17), Vector2(46, 46))

func card(index: int) -> Rect2:
	var column := index % COLUMNS
	var row := floori(float(index) / COLUMNS)
	var offset := Vector2(column * (CARD_SIZE.x + 12), row * (CARD_SIZE.y + 6))
	return Rect2(origin() + Vector2(36, 142) + offset, CARD_SIZE)

func action_button(index: int) -> Rect2:
	return Rect2(card(index).position + Vector2(311, 83), Vector2(158, 46))

func product_card(index: int) -> Rect2:
	var box := card(index)
	if products.size() <= COLUMNS * 2:
		box.size.y += 76
		if index >= COLUMNS: box.position.y += 76
	return box

func buy_button(index: int) -> Rect2:
	var box := product_card(index)
	var bottom := 20.0 + (box.size.y - CARD_SIZE.y) * 0.25
	return Rect2(box.position + Vector2(142, box.size.y - bottom - 46), Vector2(158, 46))

func quick_button(index: int) -> Rect2:
	return hud.shortcuts.potion(hud, index)

func quest_tab() -> Rect2:
	return Rect2(origin() + Vector2(636,84),Vector2(212,49))

func quest_action() -> Rect2:
	return Rect2(origin() + Vector2(403,438),Vector2(272,54))

func click(point: Vector2) -> bool:
	if stage.shop_open:
		if close_button().has_point(point):
			toggle()
			return true
		for exchange in [false,true]:
			if tab(exchange).has_point(point):
				select_service(Service.EXCHANGE if exchange else Service.BUY)
				return true
		if stage.progress.forest_complete and quest_tab().has_point(point):
			select_service(Service.QUEST)
			return true
		if quest_open:
			var q = stage.progress.quests
			if stage.near_vendor() and quest_action().has_point(point) and (not q.accepted(q.SIDE) or q.ready(q.SIDE)):
				stage.interact_quest(true)
			return true
		if not stage.near_vendor():
			return true
		var ids := Economy.Tools.CATALOG.keys() if exchanging else products
		for index in ids.size():
			var button_rect := action_button(index) if exchanging else buy_button(index)
			if button_rect.has_point(point):
				if exchanging: stage.exchange(ids[index])
				else: stage.buy(ids[index])
				return true
		return true
	return false

func label(value: String, at: Vector2, size: int, color: Color = CREAM) -> void:
	hud.draw_string(font, at, value, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)

func centered(value: String, rect: Rect2, size: int, color: Color) -> void:
	var baseline := rect.position + Vector2(0, rect.size.y * 0.5 + size * 0.35)
	hud.draw_string(font, baseline, value, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, size, color)

func frame(p: Vector2, size: Vector2, title: String, close: Rect2) -> void:
	hud.draw_rect(Rect2(Vector2.ZERO,hud.size_ui()),Color("140e18ce"))
	# The cornice and tassels extend beyond the clickable panel.
	var bounds := Rect2(p - Vector2(size.x * 0.067, 56), Vector2(size.x * 1.134, size.y + 70))
	hud.draw_texture_rect_region(Art.FRAME,bounds,Rect2(Vector2.ZERO,Art.FRAME.get_size()))
	var title_center := bounds.position + bounds.size * Vector2(0.5,0.11)
	centered(title,Rect2(title_center-Vector2(134,26),Vector2(268,52)),30,CREAM)
	var hover := close.has_point(hud.get_local_mouse_position())
	var center := close.get_center()
	hud.draw_circle(center, 22, DARK, true, -1, true)
	hud.draw_circle(center, 20, Color("a23423") if hover else RED, true, -1, true)
	hud.draw_arc(center, 20, 0, TAU, 48, CREAM if hover else GOLD, 2, true)
	for sign_x in [-1, 1]:
		var v := Vector2(8 * sign_x, 8)
		hud.draw_line(center - v, center + v, CREAM, 3.5, true)

func draw_wallet(at: Vector2) -> void:
	Art.control(hud,Rect2(at,Vector2(171,43)),Art.PLUM)
	Art.item(hud,"yen",at+Vector2(26,22),29)
	label("%d Yên" % stage.progress.yen,at+Vector2(49,28),18,GOLD)

func button(rect: Rect2, caption: String, primary := false, available := true) -> void:
	var region := Art.GOLD if primary else Art.RED
	if not available:
		region = Art.PLUM
	var hovered: bool = available and rect.has_point(hud.get_local_mouse_position())
	Art.control(hud,rect.grow(2 if hovered else 0),region)
	var ink := DARK if primary and available else CREAM
	centered(caption,rect,19,ink if available else MUTED)

func draw_notification() -> void:
	if remaining > 0:
		var note := Vector2(hud.size_ui().x * 0.5 - 220, hud.size_ui().y - 90)
		hud.paper(Rect2(note,Vector2(440,48)), DARK, 10)
		hud.draw_string(font,note+Vector2(0,31),message,HORIZONTAL_ALIGNMENT_CENTER,440,20,GOLD)

func draw_quest(nearby: bool) -> void:
	var q = stage.progress.quests
	var quest = q.SIDE
	var p := origin()
	var caption := "Nhận nhiệm vụ"
	if q.paid(quest): caption = "Đã nhận thưởng"
	elif q.ready(quest): caption = "Nhận thưởng"
	elif q.accepted(quest): caption = "Đang làm  ·  " + q.tally(quest)
	hud.paper(Rect2(p+Vector2(72,177),Vector2(968,365)),DARK,10,BORDER)
	draw_maki(p + Vector2(237,357))
	label(quest.title,p + Vector2(403,245),28,GOLD)
	label("Hạ %d nguyền hồn thường ở Đền hoang." % quest.goal,p+Vector2(403,305),22)
	hud.draw_line(p+Vector2(403,340),p+Vector2(959,340),BORDER,1)
	Art.item(hud,"yen",p+Vector2(421,386),34)
	label(quest.reward(),p+Vector2(452,393),21,GOLD)
	button(quest_action(),caption,true,nearby and (not q.accepted(quest) or q.ready(quest)))
	var hint := "Nhận nhiệm vụ chính từ Gojo để mở Đền hoang."
	if q.accepted(q.MAIN): hint = "Gặp Gojo để đến đền. Quay lại gặp Maki để nhận thưởng."
	if q.paid(quest): hint = "Đã hoàn thành nhiệm vụ phụ."
	if not nearby: hint = "Gặp Maki ở trường để nhận hoặc trả nhiệm vụ."
	centered(message if remaining > 0 else hint,Rect2(p+Vector2(0,562),Vector2(PANEL.x,40)),18,CREAM)

func draw_maki(center: Vector2, extent := 246.0) -> void:
	var portrait: Texture2D = stage.vendor_portrait
	var size := portrait.get_size() * (extent / maxf(portrait.get_width(), portrait.get_height()))
	hud.draw_texture_rect(portrait,Rect2(center-size*0.5,size),false)

func draw_window() -> void:
	var p := origin()
	var nearby: bool = stage.near_vendor()
	frame(p,PANEL,"CỬA HÀNG",close_button())
	label("Maki Zenin",p+Vector2(58,116),23,GOLD)
	button(tab(false),SERVICE_LABELS[Service.BUY],not exchanging and not quest_open)
	button(tab(true),SERVICE_LABELS[Service.EXCHANGE],exchanging)
	draw_wallet(p+Vector2(PANEL.x-218,90))
	if stage.progress.forest_complete:
		button(quest_tab(),SERVICE_LABELS[Service.QUEST],quest_open)
	if quest_open:
		draw_quest(nearby)
		return
	if exchanging:
		draw_exchange(nearby)
		return
	for index in products.size():
		var id := products[index]
		var item: Dictionary = Economy.CATALOG[id]
		var count: int = stage.progress.inventory.get(id, 0)
		var box := product_card(index)
		var at := box.position + Vector2(0,(box.size.y - CARD_SIZE.y) * 0.5)
		var header := box.position.lerp(at, 0.5)
		Art.card(hud,box)
		Art.tile(hud,id,at+Vector2(75,74),ACCENTS[id],96)
		label(item.name, header+Vector2(142,44),23,RED)
		var detail := ""
		if item.restore > 0:
			detail = "Hồi %d %s" % [item.restore, "HP" if id == Economy.HP else "CE"]
		elif id == Economy.BAG:
			detail = "Mở ngay %d ô vĩnh viễn" % stage.progress.EXTRA_SLOTS
		elif id == Economy.REVIVE:
			detail = "Hồi sinh tại chỗ với đầy HP"
		label(detail, at+Vector2(142,64),18,DARK)
		var stock := "%d ô" % stage.progress.bag_capacity if id == Economy.BAG else "Có %d" % count
		centered(stock,Rect2(header+Vector2(355,18),Vector2(116,40)),18,DARK)
		hud.draw_line(at+Vector2(142,75),at+Vector2(470,75),Color("c19058"),1)
		var buy := buy_button(index)
		button(buy,"Mua",true,nearby and stage.progress.yen >= item.buy)
		Art.item(hud,"yen",buy.get_center()+Vector2(132,0),30)
		label("%d Yên" % item.buy,buy.get_center()+Vector2(154,7),20,RED)
	var footer := message if remaining > 0 else FOOTER % Economy.POTION_DELAY
	if not nearby:
		footer = "Đang xem hàng  ·  Đến gặp Maki bên phải Gojo ở Cao chuyên Tokyo để mua hàng."
	centered(footer,Rect2(p+Vector2(20,PANEL.y-86),Vector2(PANEL.x-40,62)),18,GOLD if remaining > 0 else CREAM)

func draw_exchange(nearby: bool) -> void:
	var p := origin()
	var stock = stage.progress.inventory
	var shards: int = stock.get(Economy.SHARD, 0)
	var counter := p + (Vector2(785,377) if stage.progress.forest_complete else Vector2(688,110))
	Art.item(hud, Economy.SHARD, counter, 40)
	label("Mảnh nguyền  × %d" % shards, counter + Vector2(30,6), 18, GOLD)
	var i := 0
	for id in Economy.Tools.CATALOG:
		var item: Dictionary = Economy.Tools.CATALOG[id]
		var box := card(i)
		var at := box.position
		Art.card(hud, box)
		Art.tile(hud,id,at+Vector2(75,74),ACCENTS[id],96)
		label(item.name, at+Vector2(142,41),23,RED)
		label(Economy.Tools.effect(id) + " trong 5 phút",at+Vector2(142,68),18,DARK)
		label("Có %d" % stock.get(id,0),at+Vector2(404,41),18,DARK)
		Art.item(hud,Economy.SHARD,at+Vector2(153,105),31)
		label("%d Mảnh nguyền" % item.cost,at+Vector2(173,112),17,RED)
		button(action_button(i),"Đổi 1 ấn",true,nearby and shards >= item.cost)
		i += 1
	hud.paper(Rect2(p+Vector2(46,315),Vector2(1020,265)),DARK,10,BORDER)
	draw_maki(p+Vector2(187,448))
	label("Maki Zenin",p+Vector2(312,379),24,GOLD)
	label("Mang Mảnh nguyền từ Rừng trúc về đây. Tôi sẽ đổi cho cậu một ấn.",p+Vector2(312,426),20)
	label("Mở Túi đồ, chọn ấn rồi bấm Dùng trước khi vào trận.",p+Vector2(312,467),20)
	label("Mỗi lần dùng một ấn. Hiệu lực kéo dài 5 phút theo giờ thực.",p+Vector2(312,525),18,MUTED)
	var note := "Chọn ấn tăng Công hoặc Phòng thủ."
	if remaining > 0: note = message
	if not nearby: note = "Đến gặp Maki bên phải Gojo ở Cao chuyên Tokyo để đổi ấn."
	centered(note,Rect2(p+Vector2(20,598),Vector2(PANEL.x-40,58)),19,GOLD)
