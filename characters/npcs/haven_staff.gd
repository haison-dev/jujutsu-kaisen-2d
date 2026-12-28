extends RefCounted

# The people and boards of the safe zones past Kawasaki.
const Sheet := preload("res://characters/sprite_atlas.gd")
const ENVOYS_PATH := "res://characters/npcs/envoys.tres"
const SPACING := 480.0
const SERVICE_SIZE := Vector2(222, 290)
# Zone, name, role and frame of whoever gives the next chapter there.
const ENVOYS := {
	12: ["Iori Utahime", "Cao chuyên Kyoto", 0],
	15: ["Nitta Akari", "Hỗ trợ hiện trường", 1],
	19: ["Bảng hồ sơ", "Hồ sơ năm 2006", 3],
	23: ["Ino Takuma", "Đội tiền trạm", 2],
	27: ["Bảng liên lạc", "Tin từ các đội", 3],
}

static func add_to(g: CampusGame, services: Sheet) -> void:
	var envoys: Sheet = load(ENVOYS_PATH)
	for zone in g.zones:
		if not ENVOYS.has(zone.area): continue
		var entry: Array = ENVOYS[zone.area]
		var at := Vector2(1040, zone.walk_y.x + 70.0)
		var step := Vector2(SPACING, 0)
		g.add_service(zone.area, g.Npc.MEDIC, "Trạm y tế", "Hồi phục", at - step, services, 1)
		g.add_service(zone.area, g.Npc.ENVOY, entry[0], entry[1], at, envoys, entry[2])
		g.add_service(zone.area, g.Npc.NITTA, "Bảng việc săn", "Việc săn", at + step, services, 0)
		g.add_service(zone.area, g.Npc.MEI_MEI, "Máy tiếp tế", "Mua bán", at + step * 2.0, services, 1)
		g.add_service(zone.area, g.Npc.COORDINATOR, "Bảng phó bản", "Phó bản", at + step * 3.0, services, 0)
		g.add_service(zone.area, g.Npc.TUTOR, "Bàn hướng dẫn", "Kỹ năng", at + step * 4.0, envoys, 3)
