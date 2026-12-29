extends RefCounted

const Economy := preload("res://world/equipment/hunt_economy.gd")
const Gear := Economy.Gear
const Sets := Gear.ShopSets
const Gems := Gear.GEMS
const Info := preload("res://world/ui/inventory/campus_item_tooltip.gd")
const PointShop := preload("res://world/dungeons/point_shop.gd")
const Spawn := preload("res://world/encounters/encounter_spawn.gd")
const Definition := preload("res://world/encounters/encounter_definition.gd")
const BOSS_KINDS := [Spawn.Kind.FOREST_BOSS, Spawn.Kind.SHRINE_BOSS, Spawn.Kind.HOSTAGE_CURSE, Spawn.Kind.FINGER_BEARER, Spawn.Kind.JOGO]
const SUPPLY := "Vật dụng"
const GEAR := "Trang bị"
const SHOPS := "Bộ cửa hàng"
const GEM := "Ngọc"
const HUNT := "Bãi săn"
const STORY := "Nhiệm vụ"
const SOLO := "Cá nhân"
const CUP := "Giải đấu"

class Entry:
	var title: String
	var category: String
	var subtitle: String
	var lines: PackedStringArray
	var icon := ""
	var links: Array[String] = []

	func _init(name: String, group: String, info: String, details: PackedStringArray) -> void:
		title = name
		category = group
		subtitle = info
		lines = details

var items: Dictionary[String, Entry] = {}
var bosses: Array[Entry] = []
var guides: Array[Entry] = []
var _drops: Array[String] = []

func _init(stage: CampusGame) -> void:
	_supplies(stage)
	_equipment(stage)
	_bosses(stage)
	_guides(stage)

func _item(id: String, name: String, category: String, info: String, effect: String, source: String) -> void:
	var entry := Entry.new(name, category, info, [effect, source])
	entry.icon = id
	if PointShop.PRICES.has(id):
		entry.lines.append("Đổi tại Ijichi  ·  %d điểm mỗi món" % PointShop.PRICES[id])
	items[id] = entry

func _supplies(stage: CampusGame) -> void:
	var progress := stage.progress
	_item(Economy.YEN, "Yên", SUPPLY, "Tiền tệ", "Mua vật phẩm, cường hóa và khảm ngọc.", "Nhận từ nhiệm vụ, phó bản và đồ rơi.")
	for id: String in Economy.CATALOG.keys() + [Economy.STONE, progress.CHARM] + Economy.Tools.CATALOG.keys():
		var effect := Info.effect(id, progress)
		var source := "Rơi khi đánh quái hoặc boss. Cũng có trong thưởng phó bản."
		if id == Economy.BAG: effect = "Tăng sức chứa của túi thêm %d ô." % progress.EXTRA_SLOTS
		if id == progress.CHARM:
			source = "Hoàn thành Rừng trúc lần đầu  ·  %d mảnh" % progress.CHARM_COUNT
		elif Economy.Tools.CATALOG.has(id):
			source = "Đổi ấn chú cụ  ·  %d Mảnh nguyền" % Economy.Tools.CATALOG[id].cost
		elif Economy.CATALOG.has(id) and Economy.CATALOG[id].buy > 0:
			source = "Cửa hàng  ·  %d Yên" % Economy.CATALOG[id].buy
		elif id == Economy.SHARD:
			source += " Có thể phân giải trang bị để lấy thêm."
		_item(id, Info.supply_name(id), SUPPLY, "Vật dụng và nguyên liệu", effect, source)
	for level in range(1, Gems.maximum_level + 1):
		for type in Gems.types:
			var id := Gems.make_id(type, level)
			var source := "Có thể rơi khi hạ quái hoặc boss."
			if level > 1: source = "Ghép %d viên cùng loại cấp %d." % [Gems.merge_quantity, level - 1]
			_item(id, Gems.name_of(id), GEM, "Khảm vào trang bị đã có lỗ", Gems.effect(id), source)
	for id: String in Economy.RATES.boss:
		if Economy.RATES.boss[id] > 0: _drops.append(id)
	if Gems.drop_chance > 0:
		for type in Gems.types: _drops.append(Gems.make_id(type, 1))

func _equipment(stage: CampusGame) -> void:
	var profession := stage.class_id
	for tier in Gear.RARITIES.size():
		for slot: String in Gear.SLOTS:
			for id in Gear.possible_pieces(slot, tier, profession):
				var sources := PackedStringArray()
				for rank: String in Economy.GEAR_RATES:
					if Economy.GEAR_RATES[rank].get(tier, 0) <= 0: continue
					match rank:
						"wound": sources.append("khi địch còn nửa máu")
						"normal": sources.append("quái thường")
						"elite": sources.append("tinh anh")
						"boss":
							sources.append("boss")
							_drops.append(id)
				if sources.is_empty(): continue
				_item(id, Gear.item(id).name, GEAR, Gear.SLOTS[slot] + "  ·  " + Gear.rarity(id).name,
					Info.stats(stage.progress.gear, id, false), "Có thể rơi từ " + ", ".join(sources) + ".")
	for band in Sets.bands:
		for id in Sets.stock(profession, band):
			var row := Gear.item(id)
			var source := "Cửa hàng  ·  Bộ cấp %s  ·  %d Yên" % [Sets.interval(band), row.price]
			var effect := "Thuộc tính chính  ·  " + str(Gear.STAT_NAMES[row.primary])
			_item(id, row.name, SHOPS, "Cấp %d  ·  %s" % [band, Gear.SLOTS[row.slot]], effect, source)
			for stat: String in row.lines: items[id].lines.append(Gear.line_text(stat, row.lines[stat]))

func _bosses(stage: CampusGame) -> void:
	var progress := stage.progress
	var hunt := progress.sukuna
	for area in [stage.FOREST_BOSS, stage.SHRINE, hunt.AREA]:
		var condition := "Đi qua cổng Sân phong ấn trong Rừng trúc."
		var reward := "Hoàn thành Rừng trúc lần đầu  ·  %d Mảnh bùa trúc" % progress.CHARM_COUNT
		if area == stage.SHRINE:
			condition = "Nhận việc Đền hoang hoặc nhận nhiệm vụ Roppongi."
			reward = "Trả nhiệm vụ cho %s  ·  " % ("Takeda" if stage.gojo_gone else "Gojo") + progress.quests.MAIN.reward()
		elif area == hunt.AREA:
			condition = "Nhận thưởng S17. Boss hồi sau %d phút." % (hunt.DELAY / 60)
			reward = "Một lần khi gây đủ %d sát thương  ·  %d Yên" % [hunt.DAMAGE_GOAL, hunt.YEN]
		_add_fight(stage, stage.zones[area].encounter, area, HUNT, condition, reward)
	for chapter in progress.story.chapters:
		var area := chapter.fight_area()
		var fight := chapter.fight if chapter.fight else stage.zones[area].encounter
		if not fight: continue
		var condition := "Cấp %d  ·  Nhận %s tại %s." % [chapter.min_level, chapter.id.to_upper(), stage.zones[chapter.giver_area].title]
		_add_fight(stage, fight, area, STORY, condition, "Thưởng nhiệm vụ một lần  ·  " + chapter.reward())
	var runs := stage.dungeons
	var domain := progress.domain
	for index in runs.list.size():
		var run := runs.list[index]
		var cup := index >= runs.BANDS.size()
		var need := "Nhận thưởng " + domain.CHAPTER.to_upper() if cup else "Mở " + stage.zones[run.haven].title
		var condition := "Ijichi  ·  Cấp %d–%d  ·  %s" % [run.levels.x, run.levels.y, need]
		var reward := ("Vô địch  ·  " if cup else "Vượt phó bản  ·  ") + run.reward()
		if run.points > 0: reward += "  ·  %d điểm" % run.points
		var amount := runs.tournament_reward() if cup else domain.DUNGEON_SHARDS
		reward += "\nĐủ điều kiện  ·  Tối đa %d Mảnh Lãnh địa" % amount
		_add_fight(stage, run.fight, run.area, CUP if cup else SOLO, condition, reward)

func _add_fight(stage: CampusGame, fight: Definition, area: int, category: String, condition: String, reward: String) -> void:
	for spawn in fight.spawns:
		if spawn.kind not in BOSS_KINDS: continue
		var name := spawn.skin_title if spawn.has_skin() else spawn.title
		if name.is_empty(): name = stage.encounters.boss_name(area)
		var source := "%s  ·  Cấp %d  ·  %s" % [stage.zones[area].title, fight.boss_level, category]
		var entry := Entry.new(name, category, source, [condition, reward])
		bosses.append(entry)
		if category == CUP or spawn.skin == &"todo" or area == stage.Story.JOGO:
			entry.lines.append("Không rơi vật phẩm trong trận này.")
			continue
		var rates: Dictionary = Economy.RATES.boss
		entry.lines.append("Khi hạ boss  ·  Yên %d%%  ·  Mảnh nguyền %d%%  ·  Đá cường hóa %d%%" % [rates[Economy.YEN], rates[Economy.SHARD], rates[Economy.STONE]])
		entry.lines.append("Ngọc cấp 1  ·  %s%% cho một viên ngẫu nhiên" % String.num(Gems.drop_chance * 100.0, 2))
		entry.links = _drops

func _guides(stage: CampusGame) -> void:
	var progress := stage.progress
	var domain := progress.domain
	var keys := stage.bindings
	var shortcuts := PackedStringArray()
	for slot in keys.SKILL_SLOTS:
		var state := stage.skills.skill_state(keys.skill(slot + 1))
		shortcuts.append("%s  ·  %s" % [keys.label(slot), state.title])
	for index in keys.ITEM_SLOTS:
		shortcuts.append("%s  ·  %s" % [keys.label(keys.SKILL_SLOTS + index), Info.supply_name(keys.item(index))])
	guides.append(Entry.new("Bắt đầu ở Cao chuyên", "Tân thủ", "Đi lại và nhận nhiệm vụ", [
		"Chạm nền để đi. Chạm Gojo để nhận bài tập. Nếu ở xa, nhân vật tự đi tới.",
		"Làm theo mục tiêu bên trái màn hình. Chạm người giao nhiệm vụ để nhận thưởng.",
		"Chạm bản đồ để chọn đường đi qua cổng. Khi gục, bạn có thể về trường miễn phí."]))
	guides.append(Entry.new("Phím điều khiển", "Tân thủ", "Phím đang gán cho nhân vật", [
		"Chạm một ô để dùng. Trên máy tính, phím cách đánh thường, Q bật Auto, Tab đổi mục tiêu.",
		"B hoặc I mở túi, C mở Nhân vật, K mở Kỹ năng, M mở bản đồ.",
		"   •   ".join(shortcuts)]))
	guides.append(Entry.new("Học và gán kỹ năng", "Tân thủ", "Mở bảng Kỹ năng", [
		"Chọn chiêu để xem điều kiện. Đủ điều kiện thì chạm Học. Dùng chiêu trong trận để tăng độ thành thục.",
		"Chọn chiêu đã học, chạm Gán rồi chọn ô. Chạm Đổi phím để đặt lại phím tắt."]))
	guides.append(Entry.new("Cường hóa và khảm ngọc", "Tân thủ", "Nâng cấp trang bị", [
		"Mở Cường hóa, chọn món và xem tỉ lệ trước khi thử. Mỗi lần dùng Yên và Đá cường hóa, tối đa +%d." % Gear.RULES.MAX_LEVEL,
		"Nếu thất bại, trang bị giữ nguyên cấp. Dùng ô đã mở để khảm ngọc. Ghép %d viên cùng loại và cấp để lên một cấp." % Gems.merge_quantity]))
	guides.append(Entry.new("Tự đánh và hồi phục", "Tân thủ", "Thiết lập Auto", [
		"Mở Thiết lập để chọn phạm vi săn, ngưỡng uống thuốc và loại đồ cần nhặt.",
		"Chạm Auto để bắt đầu hoặc dừng. Chạm mục tiêu để chọn địch. Auto không đi qua cổng."]))
	var run := stage.dungeons.list[0]
	guides.append(Entry.new("Phó bản cá nhân", "Hoạt động", "Gặp Ijichi ở trường hoặc khu an toàn", [
		"Chọn Cá nhân theo đúng cấp. Mỗi dải có %d lượt mỗi ngày, trừ khi vào. Ba ải dùng chung %d phút." % [progress.dungeon_log.RUNS_PER_DAY, run.seconds / 60],
		"Dọn hai ải quái rồi hạ boss. Khi boss còn sống, quái ải đầu hồi sinh và tăng máu.",
		"Hạ boss để nhận điểm. Chọn Đổi điểm tại Ijichi, chọn món và số lượng. Tổ đội chưa mở."]))
	var cup := stage.dungeons.list[stage.dungeons.BANDS.size()]
	guides.append(Entry.new("Giải đấu sức mạnh", "Hoạt động", "Giải PvE tại Ijichi", [
		"Cấp %d và nhận thưởng %s. Mỗi ngày một lượt, trừ ngay khi vào." % [domain.MIN_LEVEL, domain.CHAPTER.to_upper()],
		"Thắng %d trận trong %d phút để nhận thưởng cuối giải. Các đối thủ không rơi đồ." % [cup.fight.last_wave + 1, cup.seconds / 60]]))
	var control_note := "Khi đã học, chạm ô Lãnh địa trong trận để kết ấn."
	if not stage.megumi:
		control_note = "Cùng một ô dùng Lãnh địa khi sẵn sàng và chiêu lớn khi Lãnh địa đang mở hoặc hồi. Học chiêu lớn ở bảng Kỹ năng."
	guides.append(Entry.new("Lãnh địa", "Hoạt động", stage.hud.domain_caption(), [
		domain.note(progress),
		"Cấp %d và nhận thưởng %s. Thắng phó bản hoặc giải PvE để tích mảnh." % [domain.MIN_LEVEL, domain.CHAPTER.to_upper()],
		"Đổi %d mảnh ở thẻ Lãnh địa khi gặp Ijichi. Mặc định dùng ô 8." % domain.PRICE,
		control_note,
		"Đã học" if domain.unlocked else "Đang có %d / %d mảnh" % [domain.shards, domain.PRICE]]))
