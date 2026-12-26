extends Node2D

const Rig := preload("res://characters/yuji/figure.gd")
const Look := preload("res://world/hud_look.gd")
const SCHOOL := preload("res://world/campus_pond.png")
const ICONS := preload("res://world/campus_icons.png")
const PROFILE := preload("res://world/campus_combat.tres")
const GROWTH := preload("res://world/growth.tres")
const GOLD := Color("ffda89")
const CREAM := Color("fff3d8")
var font: Font
var hero := Rig.new()
var elapsed := 0.0

func _ready() -> void:
	hero.position = Vector2(915, 798)
	hero.scale = Vector2.ONE * 2.55
	add_child(hero)

func _process(dt: float) -> void:
	elapsed += dt
	hero.idle(elapsed)

func line(value: String, x: int, y: int, width: int, pixels: int, color: Color, align := HORIZONTAL_ALIGNMENT_CENTER) -> void:
	draw_string(font, Vector2(x, y), value, align, width, pixels, color)

func _draw() -> void:
	var screen := Rect2(0, 0, 1920, 1080)
	draw_texture_rect_region(SCHOOL, screen, Rect2(529, 0, 560, 315))
	draw_rect(screen, Color("190e2090"))
	draw_rect(Rect2(0, 865, 1920, 215), Color("150e1bec"))
	draw_line(Vector2(0,865), Vector2(1920,865), Look.TAN, 3)
	Look.stage(self, Rect2(640, 690, 550, 150))
	draw_set_transform(hero.position, 0, Vector2(1, 0.15))
	draw_circle(Vector2.ZERO, 188, Color("180b18aa"), true, -1, true)
	draw_set_transform(Vector2.ZERO)
	title(PROFILE.class_name_vi, Rect2(690, 78, 450, 84), 44)
	Look.panel(self, Rect2(64, 180, 420, 580), Look.AMBER)
	title("CHỌN NHÂN VẬT", Rect2(94, 152, 360, 66), 34)
	var slot := Rect2(147, 324, 254, 254)
	Look.slot(self, slot.grow(9), Look.AMBER, true)
	draw_texture_rect_region(ICONS, slot, Rect2(Vector2.ZERO, ICONS.get_size() / Vector2(4, 2)))
	line("Yuji Itadori", 64, 662, 420, 40, CREAM)
	line("Cận chiến   ·   Thể thuật", 64, 711, 420, 26, GOLD)
	draw_scroll()

func title(value: String, box: Rect2, pixels: int) -> void:
	Look.plate(self, box, 16, Color("fff0c4"), Color("dca650"), Look.LIGHT)
	var y := int(box.get_center().y + pixels * 0.36)
	draw_string_outline(font, Vector2(box.position.x, y), value, HORIZONTAL_ALIGNMENT_CENTER, box.size.x, pixels, 12, Look.INK)
	line(value, int(box.position.x), y, int(box.size.x), pixels, Color.WHITE)

func draw_scroll() -> void:
	Look.panel(self, Rect2(1290, 180, 530, 580), Look.AMBER)
	title("CHỈ SỐ CẤP 1", Rect2(1375, 152, 360, 66), 34)
	var stats := [
		["Sinh lực", str(GROWTH.starting_hp)], ["Chú lực", str(GROWTH.starting_ce)],
		["Liên đấm", " → ".join(PROFILE.action_damage.slice(0, 3))],
		["Tỉ lệ chí mạng", "%d%%" % roundi(PROFILE.critical_chance * 100)]
	]
	for i in stats.size():
		var y := 228 + 51 * i
		if i % 2 == 0: draw_rect(Rect2(1320, y, 470, 51), Color("ffffff12"))
		line(stats[i][0], 1336, y+35, 236, 26, CREAM, HORIZONTAL_ALIGNMENT_LEFT)
		line(stats[i][1], 1550, y+35, 224, 26, GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
	line("Điểm mạnh", 1336, 486, 440, 32, GOLD, HORIZONTAL_ALIGNMENT_LEFT)
	line("Áp sát nhanh, ra đòn liên tiếp.", 1336, 530, 450, 26, CREAM, HORIZONTAL_ALIGNMENT_LEFT)
	line("Hắc Thiểm gây sát thương lớn.", 1336, 567, 450, 26, CREAM, HORIZONTAL_ALIGNMENT_LEFT)
	line("Lối chơi", 1336, 631, 440, 32, GOLD, HORIZONTAL_ALIGNMENT_LEFT)
	line("Bật cường hóa, dùng Đấm áp sát", 1336, 675, 450, 26, CREAM, HORIZONTAL_ALIGNMENT_LEFT)
	line("rồi nối tiếp bằng chuỗi đấm.", 1336, 712, 450, 26, CREAM, HORIZONTAL_ALIGNMENT_LEFT)
