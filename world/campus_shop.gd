extends RefCounted

const Economy := preload("res://world/hunt_economy.gd")
const PANEL := Vector2(1112, 680)
const COLUMNS := 2
enum Service { BUY, EXCHANGE, QUEST }
const SERVICE_LABELS := ["Mua hàng", "Đổi ấn chú cụ", "Nhiệm vụ phụ"]
const CARD_SIZE := Vector2(514, 148)
const Art := preload("res://world/hud_art.gd")
const RED := Color("ff8a70")
const BORDER := Color("b37a40")
const CREAM := Color("fff3d8")
const GOLD := Color("f5cb80")
const DARK := Color("24150e")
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
var font: Font = CampusHUD.FONT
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

func notify_player(note: String) -> void:
	message = note
	remaining = 2.4

func tick(dt: float) -> void:
	remaining = maxf(0, remaining - dt)

func toggle() -> void:
	stage.shop_open = not stage.shop_open
	_select_service(Service.BUY)

func _select_service(service: Service) -> void:
	quest_open = service == Service.QUEST
	exchanging = service == Service.EXCHANGE
	remaining = 0

func available_services() -> int:
	return SERVICE_LABELS.size() if stage.progress.forest_complete else Service.QUEST

func choose_service(point: Vector2) -> void:
	if not stage.dialogue or stage.speaker != stage.Npc.VENDOR or not stage.near_vendor(): return
	for i in available_services():
		if hud.service_button(i).has_point(point):
			stage.dialogue = false
			stage.shop_open = true
			_select_service(i as Service)
			return

func origin() -> Vector2:
	return ((hud.size_ui() - PANEL) * 0.5).round()

# Currencies sit in the title bar, next to the cross.
func wallet_position() -> Vector2:
	return origin() + Vector2(PANEL.x - 268, 36)

func close_button() -> Rect2:
	return close_rect(origin(), PANEL)

func close_rect(p: Vector2, size: Vector2) -> Rect2:
	return Rect2(p + Vector2(size.x - 45, 7), Vector2(46, 46))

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

func quest_action() -> Rect2:
	return Rect2(origin() + Vector2(403,438),Vector2(272,54))

func click(point: Vector2) -> bool:
	if stage.shop_open:
		if close_button().has_point(point):
			toggle()
			return true
		if not stage.near_vendor(): return true
		if quest_open:
			var q = stage.progress.quests
			if quest_action().has_point(point) and (not q.accepted(q.SIDE) or q.ready(q.SIDE)):
				stage.interact_quest(true)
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

func width(value: String, size: int) -> float:
	return font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x

# Light letters get a dark rim so they stay readable on any part of a window.
func label(value: String, at: Vector2, size: int, color: Color = CREAM) -> void:
	hud.text(value, at + Vector2(width(value, size) * 0.5, 0), size, color, 4 if color.get_luminance() > 0.35 else 0)

func centered(value: String, rect: Rect2, size: int, color: Color) -> void:
	while size > 11 and width(value, size) > rect.size.x: size -= 1
	hud.text(value, Vector2(rect.get_center().x, rect.position.y + rect.size.y * 0.5 + size * 0.35), size, color, 4 if color.get_luminance() > 0.35 else 0)

func frame(p: Vector2, size: Vector2, title: String, close: Rect2) -> void:
	hud.Look.window(hud, Rect2(p + Vector2(20, 30), size - Vector2(40, 44)), title, close.get_center())

func draw_wallet(at: Vector2) -> void:
	var chip := Rect2(at + Vector2(14, 3), Vector2(186, 27))
	var shape := hud.Look.slant(chip, -10)
	hud.Look.outline(hud, shape, hud.Look.INK, 5)
	hud.Look.shaded(hud, shape, Color("120a06"), Color("2f1c0e"))
	hud.Look.outline(hud, shape, hud.Look.AMBER, 1.5)
	Art.item(hud,"yen",at+Vector2(16,16),36)
	centered(hud.grouped(stage.progress.yen) + " Yên", chip.grow_individual(-24, 0, -10, 0), 19, CREAM)

func button(rect: Rect2, caption: String, primary := false, available := true) -> void:
	hud.Look.button(hud, rect, caption, primary, available)

func notice() -> Rect2:
	var size := hud.size_ui()
	return Rect2(size.x * 0.5 - 300, size.y - 162, 600, 36)

func draw_notification() -> void:
	if remaining <= 0: return
	var box := notice()
	hud.Look.strip(hud, box, Color("1c0d0ac8"), 150, 150, Color("e6b25c"))
	hud.text(message, box.get_center() + Vector2(0, 7), 20, Color("ffd75e"), 5)

func draw_quest(nearby: bool) -> void:
	var q = stage.progress.quests
	var quest = q.SIDE
	var p := origin()
	var caption := "Nhận nhiệm vụ"
	if q.paid(quest): caption = "Đã nhận thưởng"
	elif q.ready(quest): caption = "Nhận thưởng"
	elif q.accepted(quest): caption = "Đang làm  ·  " + q.tally(quest)
	hud.Look.panel(hud, Rect2(p+Vector2(72,177),Vector2(968,365)))
	draw_maki(p + Vector2(237,357))
	label(quest.title,p + Vector2(403,245),28,GOLD)
	label("Hạ %d nguyền hồn thường ở Đền hoang." % quest.goal,p+Vector2(403,305),22)
	hud.draw_line(p+Vector2(403,340),p+Vector2(959,340),BORDER,1)
	Art.item(hud,"yen",p+Vector2(421,386),34)
	label(quest.reward(),p+Vector2(452,393),21,GOLD)
	button(quest_action(),caption,true,nearby and (not q.accepted(quest) or q.ready(quest)))
	var hint := "Nhận nhiệm vụ ở trường để mở Đền hoang."
	if q.accepted(q.MAIN): hint = "Đến Đền hoang rồi quay lại đây để nhận thưởng."
	if q.paid(quest): hint = "Đã hoàn thành nhiệm vụ phụ."
	if not nearby: hint = "Đến gần %s ở trường để nhận hoặc trả nhiệm vụ." % vendor_name()
	centered(message if remaining > 0 else hint,Rect2(p+Vector2(0,562),Vector2(PANEL.x,40)),18,CREAM)

func vendor_name() -> String:
	return "Tủ tiếp tế" if stage.maki_gone else "Maki Zenin"

func draw_maki(center: Vector2, extent := 246.0) -> void:
	var portrait: Texture2D = stage.vendor_portrait
	var size := portrait.get_size() * (extent / maxf(portrait.get_width(), portrait.get_height()))
	hud.draw_texture_rect(portrait,Rect2(center-size*0.5,size),false)

func draw_window() -> void:
	var p := origin()
	var nearby: bool = stage.near_vendor()
	if quest_open:
		frame(p, PANEL, "NHIỆM VỤ PHỤ", close_button())
		draw_quest(nearby)
		return
	if exchanging:
		frame(p, PANEL, "ĐỔI ẤN CHÚ CỤ", close_button())
		draw_exchange(nearby)
		return
	frame(p, PANEL, "CỬA HÀNG", close_button())
	label("Mei Mei" if stage.npcs.has(stage.Npc.MEI_MEI) else vendor_name(), p + Vector2(58, 116), 23, GOLD)
	draw_wallet(wallet_position())
	for index in products.size():
		var id := products[index]
		var item: Dictionary = Economy.CATALOG[id]
		var count: int = stage.progress.inventory.get(id, 0)
		var box := product_card(index)
		var at := box.position + Vector2(0,(box.size.y - CARD_SIZE.y) * 0.5)
		var header := box.position.lerp(at, 0.5)
		hud.Look.card(hud,box)
		Art.tile(hud,id,at+Vector2(75,74),ACCENTS[id],96)
		label(item.name, header+Vector2(142,44),23,GOLD)
		var detail := ""
		if item.restore > 0:
			detail = "Hồi %d %s" % [Economy.potion_amount(stage.progress, id), "HP" if id == Economy.HP else "CE"]
		elif id == Economy.BAG:
			detail = "Mở ngay %d ô vĩnh viễn" % stage.progress.EXTRA_SLOTS
		elif id == Economy.REVIVE:
			detail = "Hồi sinh tại chỗ với đầy HP"
		label(detail, at+Vector2(142,64),18,CREAM)
		var stock := "%d ô" % stage.progress.bag_capacity if id == Economy.BAG else "Có %d" % count
		centered(stock,Rect2(header+Vector2(355,18),Vector2(116,40)),18,CREAM)
		hud.draw_line(at+Vector2(142,75),at+Vector2(490,75),BORDER,1)
		var buy := buy_button(index)
		button(buy,"Mua",true,nearby and stage.progress.yen >= item.buy)
		Art.item(hud,"yen",buy.get_center()+Vector2(132,0),30)
		label("%d Yên" % item.buy,buy.get_center()+Vector2(154,7),20,GOLD if stage.progress.yen >= item.buy else RED)
	var footer := message if remaining > 0 else FOOTER % Economy.POTION_DELAY
	if not nearby:
		var at := "Mei Mei" if stage.npcs.has(stage.Npc.MEI_MEI) else vendor_name() + " ở Cao chuyên Tokyo"
		footer = "Đang xem hàng  ·  Đến gần %s để mua hàng." % at
	centered(footer,Rect2(p+Vector2(20,PANEL.y-86),Vector2(PANEL.x-40,62)),18,GOLD if remaining > 0 else CREAM)

func draw_exchange(nearby: bool) -> void:
	var p := origin()
	var stock = stage.progress.inventory
	var shards: int = stock.get(Economy.SHARD, 0)
	var counter := p + Vector2(PANEL.x - 228, 110)
	Art.item(hud, Economy.SHARD, counter, 40)
	label("Mảnh nguyền  × %d" % shards, counter + Vector2(30,6), 18, GOLD)
	var i := 0
	for id in Economy.Tools.CATALOG:
		var item: Dictionary = Economy.Tools.CATALOG[id]
		var box := card(i)
		var at := box.position
		hud.Look.card(hud, box)
		Art.tile(hud,id,at+Vector2(75,74),ACCENTS[id],96)
		label(item.name, at+Vector2(142,41),23,GOLD)
		label(Economy.Tools.effect(id) + " trong 5 phút",at+Vector2(142,68),18,CREAM)
		label("Có %d" % stock.get(id,0),at+Vector2(424,41),18,CREAM)
		Art.item(hud,Economy.SHARD,at+Vector2(153,105),31)
		label("%d Mảnh nguyền" % item.cost,at+Vector2(173,112),17,GOLD if shards >= item.cost else RED)
		button(action_button(i),"Đổi 1 ấn",true,nearby and shards >= item.cost)
		i += 1
	hud.Look.panel(hud, Rect2(p+Vector2(36,315),Vector2(1040,265)))
	draw_maki(p+Vector2(187,448))
	label(vendor_name(),p+Vector2(312,379),24,GOLD)
	label("Dùng Mảnh nguyền từ Rừng trúc để đổi ấn.",p+Vector2(312,426),20)
	label("Mở Túi đồ, chọn ấn rồi bấm Dùng trước khi vào trận.",p+Vector2(312,467),20)
	label("Mỗi lần dùng một ấn. Hiệu lực kéo dài 5 phút theo giờ thực.",p+Vector2(312,525),18,MUTED)
	var note := "Chọn ấn tăng Công hoặc Phòng thủ."
	if remaining > 0: note = message
	if not nearby: note = "Đến gần %s ở Cao chuyên Tokyo để đổi ấn." % vendor_name()
	centered(note,Rect2(p+Vector2(20,598),Vector2(PANEL.x-40,58)),19,GOLD)
