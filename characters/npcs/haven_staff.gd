extends RefCounted

enum Person { KUDO, ARAI, TAKEDA, MORI, FUJII, ONO }
const NAMES := ["Kudo Aya", "Arai Chiyo", "Takeda Ryo", "Mori Ren", "Fujii Kaede", "Ono Gaku"]
const SPACING := 480.0
# The envoy changes with the assignment. The other employees keep their jobs.
const ENVOYS := {
	12: [Person.FUJII, "Cao chuyên Kyoto"],
	15: [Person.MORI, "Hỗ trợ hiện trường"],
	19: [Person.FUJII, "Hồ sơ năm 2006"],
	23: [Person.ONO, "Đội tiền trạm"],
	27: [Person.MORI, "Tin từ các đội"],
}

static func add_to(g: CampusGame) -> void:
	const START := Vector2(885, 945)
	const STEP := Vector2(290, 0)
	const INSTRUCTORS := [Person.MORI, Person.FUJII, Person.ONO]
	_services(g, g.KAWASAKI, START, START + STEP, START + STEP * 2)
	g.add_service(g.KAWASAKI, g.Npc.NANAMI, "Nanami Kento", "Chiến thuật", START + STEP * 3, g.STAFF, 0)
	for index in INSTRUCTORS.size():
		_employee(g, g.INSTRUCTOR_AREA, g.INSTRUCTORS[index], INSTRUCTORS[index], g.EVENTS[index], START + STEP * (4 + index))
	for zone in g.zones:
		if not ENVOYS.has(zone.area): continue
		var entry: Array = ENVOYS[zone.area]
		var at := Vector2(1040, zone.walk_y.x + 70.0)
		var step := Vector2(SPACING, 0)
		g.add_service(zone.area, g.Npc.MEDIC, "Ieiri Shoko", "Hồi phục", at - step, g.STAFF, 1)
		_employee(g, zone.area, g.Npc.ENVOY, entry[0], entry[1], at)
		_services(g, zone.area, at + step, at + step * 3, at + step * 2)
		_employee(g, zone.area, g.Npc.TUTOR, Person.TAKEDA, "Kỹ năng", at + step * 4)

static func _services(g: CampusGame, area: int, hunt: Vector2, dungeon: Vector2, shop: Vector2) -> void:
	_employee(g, area, g.Npc.NITTA, Person.KUDO, "Việc săn", hunt)
	g.add_service(area, g.Npc.COORDINATOR, "Ijichi Kiyotaka", "Phó bản · Giải đấu", dungeon, g.NPC_ART, g.Npc.COORDINATOR)
	_employee(g, area, g.Npc.MEI_MEI, Person.ARAI, "Mua bán", shop)

static func _employee(g: CampusGame, area: int, id: CampusGame.Npc, person: Person, role: String, at: Vector2) -> void:
	g.add_service(area, id, NAMES[person], role, at, g.FIELD_STAFF, person)
