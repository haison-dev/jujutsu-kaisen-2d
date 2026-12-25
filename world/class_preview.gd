extends Node2D

const Rig := preload("res://characters/yuji/locomotion.gd")
const ART := preload("res://world/hud_art.gd")
const SCHOOL := preload("res://world/campus_pond.png")
const ICONS := preload("res://world/campus_icons.png")
const PROFILE := preload("res://world/campus_combat.tres")
const GROWTH := preload("res://world/growth.tres")
const GOLD := Color("ffda89")
const INK := Color("402326")
const WINE := Color("84222d")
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
	draw_line(Vector2(0,865), Vector2(1920,865), Color("95623f"), 3)
	draw_set_transform(hero.position, 0, Vector2(1, 0.15))
	draw_circle(Vector2.ZERO, 188, Color("180b18aa"), true, -1, true)
	draw_arc(Vector2.ZERO, 198, 0, TAU, 96, GOLD, 4, true)
	draw_set_transform(Vector2.ZERO)
	ART.control(self, Rect2(640, 75, 550, 112), ART.RED)
	line(PROFILE.class_name_vi, 640, 145, 550, 42, GOLD)
	draw_rect(Rect2(64, 180, 420, 580), Color("20111df2"))
	draw_rect(Rect2(70, 186, 408, 568), Color("bd814d"), false, 2)
	line("CHỌN NHÂN VẬT", 64, 263, 420, 33, GOLD)
	var slot := Rect2(147, 324, 254, 254)
	draw_rect(slot.grow(7), Color("70302b"))
	draw_rect(slot.grow(3), GOLD)
	draw_texture_rect_region(ICONS, slot, Rect2(Vector2.ZERO, ICONS.get_size() / Vector2(4, 2)))
	for y in [300, 573]:
		ART.control(self, Rect2(115, y, 318, 28), ART.GOLD)
	line("Yuji Itadori", 64, 662, 420, 38, Color("fff2d7"))
	line("Cận chiến   ·   Thể thuật", 64, 711, 420, 24, GOLD)
	draw_scroll()

func draw_scroll() -> void:
	draw_rect(Rect2(1280, 110, 550, 678), Color("641a27"))
	draw_rect(Rect2(1300, 110, 510, 678), Color("f1d7ad"))
	for y in [85, 764]:
		ART.control(self, Rect2(1250, y, 610, 48), ART.PLUM)
	ART.card(self, Rect2(1300, 134, 510, 86))
	line("Chỉ số cơ bản   ·   Cấp 1", 1300, 189, 510, 30, WINE)
	var stats := [
		["Sinh lực", str(GROWTH.starting_hp)], ["Chú lực", str(GROWTH.starting_ce)],
		["Liên đấm", " → ".join(PROFILE.action_damage.slice(0, 3))],
		["Tỉ lệ chí mạng", "%d%%" % roundi(PROFILE.critical_chance * 100)]
	]
	for i in stats.size():
		var y := 228 + 51 * i
		if i % 2 == 0: draw_rect(Rect2(1320, y, 470, 51), Color("b37a383c"))
		line(stats[i][0], 1336, y+35, 236, 25, INK, HORIZONTAL_ALIGNMENT_LEFT)
		line(stats[i][1], 1550, y+35, 224, 25, WINE, HORIZONTAL_ALIGNMENT_RIGHT)
	line("Điểm mạnh", 1336, 486, 440, 30, WINE, HORIZONTAL_ALIGNMENT_LEFT)
	line("Áp sát nhanh, ra đòn liên tiếp.", 1336, 530, 450, 25, INK, HORIZONTAL_ALIGNMENT_LEFT)
	line("Hắc Thiểm gây sát thương lớn.", 1336, 567, 450, 25, INK, HORIZONTAL_ALIGNMENT_LEFT)
	line("Lối chơi", 1336, 631, 440, 30, WINE, HORIZONTAL_ALIGNMENT_LEFT)
	line("Bật cường hóa, dùng Đấm áp sát", 1336, 675, 450, 25, INK, HORIZONTAL_ALIGNMENT_LEFT)
	line("rồi nối tiếp bằng chuỗi đấm.", 1336, 712, 450, 25, INK, HORIZONTAL_ALIGNMENT_LEFT)
