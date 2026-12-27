extends Node2D

const ClassIcons := preload("res://world/ui/class_icons.gd")
const Rig := preload("res://characters/yuji/figure.gd")
const Motion := preload("res://characters/megumi/motion.gd")
const Look := preload("res://world/ui/hud_look.gd")
const Gear := preload("res://world/equipment/hunt_equipment.gd")
const SCHOOL := preload("res://world/zones/campus/background.png")
const ICONS := preload("res://world/ui/campus_icons.png")
const GOLD := Color("ffda89")
const CREAM := Color("fff3d8")
const FONT := preload("res://world/ui/art/FiraSansCondensed-Bold.ttf")
const Classes := preload("res://characters/character_classes.gd")
const CLASSES: Array[StringName] = [Classes.YUJI, Classes.MEGUMI, Classes.NOBARA, Classes.PANDA]
const STYLES := ["Cận chiến  ·  Thể thuật", "Tầm xa  ·  Thức thần", "Tầm xa  ·  Đinh chú lực", "Cận chiến  ·  Chống chịu"]
const TACTICS := [
	["Áp sát bằng chuỗi đấm liên tiếp.", "Dùng Hắc Thiểm để dồn sát thương."],
	["Gọi Ngọc Khuyển bám theo đối thủ.", "Dùng Cóc giữ chân rồi gọi Nue."],
	["Ghim đinh vào mục tiêu từ xa.", "Kích nổ đinh khi quái tụ lại."],
	["Lao vào giữa nhóm quái.", "Dùng lõi Gorilla để tăng sức mạnh."]
]
const FEET := Vector2(955, 794)
var hero := Rig.new()
var summoner := Motion.new()
var elapsed := 0.0
var profession := 0
var creating := false
var count := 0
var capacity := 0

func _ready() -> void:
	hero.position = FEET
	hero.scale = Vector2.ONE * 2.55
	summoner.position = FEET
	summoner.scale = Vector2.ONE * 2.55
	add_child(hero)
	add_child(summoner)
	select(profession)

func select(index: int) -> void:
	profession = index
	hero.visible = index == 0
	summoner.visible = index == 1
	queue_redraw()

func _process(dt: float) -> void:
	elapsed += dt
	if summoner.visible: summoner.breathe(elapsed)
	elif hero.visible: hero.idle(elapsed)

func line(value: String, x: int, y: int, width: int, pixels: int, color: Color, align := HORIZONTAL_ALIGNMENT_CENTER) -> void:
	draw_string(FONT, Vector2(x, y), value, align, width, pixels, color)

func _draw() -> void:
	var screen := Rect2(0, 0, 1920, 1080)
	draw_texture_rect_region(SCHOOL, screen, Rect2(529, 0, 560, 315))
	draw_rect(screen, Color("190e207a"))
	draw_rect(Rect2(0, 876, 1920, 204), Color("150e1bf5"))
	draw_line(Vector2(0,876), Vector2(1920,876), Look.TAN, 3)
	Look.stage(self, Rect2(665, 695, 580, 150))
	if CLASSES[profession] in ClassIcons.SHEETS:
		Look.disc(self, Vector2(955,495),202)
		ClassIcons.face(self, CLASSES[profession], Vector2(955,495),186)
	draw_set_transform(FEET, 0, Vector2(1, 0.15))
	draw_circle(Vector2.ZERO, 188, Color("180b18aa"), true, -1, true)
	draw_set_transform(Vector2.ZERO)
	title("TẠO NHÂN VẬT" if creating else "CHỌN NHÂN VẬT", Rect2(663, 62, 584, 90), 47)
	Look.panel(self, Rect2(62, 224, 508, 560), Look.AMBER)
	title("CHỌN LỚP" if creating else "NHÂN VẬT   %d / %d" % [count, capacity], Rect2(110, 190, 412, 72), 34)
	if creating:
		line("Mỗi nhân vật chỉ dùng một lớp.", 62, 750, 508, 24, GOLD)
	Look.panel(self, Rect2(1340, 224, 518, 560), Look.AMBER)
	title(Gear.CLASSES[CLASSES[profession]], Rect2(1393, 190, 412, 72), 36)
	line(Classes.NAMES[CLASSES[profession]], 1340, 352, 518, 42, CREAM)
	line(STYLES[profession], 1340, 401, 518, 28, GOLD)
	draw_line(Vector2(1390, 445), Vector2(1808, 445), Look.TAN, 2)
	line("Lối chơi", 1382, 518, 444, 32, GOLD, HORIZONTAL_ALIGNMENT_LEFT)
	for i in 2:
		line(TACTICS[profession][i], 1382, 573+i*47, 444, 26, CREAM, HORIZONTAL_ALIGNMENT_LEFT)
	line("Tiến độ và trang bị lưu riêng", 1340, 722, 518, 25, GOLD)

func title(value: String, box: Rect2, pixels: int) -> void:
	Look.plate(self, box, 16, Color("fff0c4"), Color("dca650"), Look.LIGHT)
	var y := int(box.get_center().y + pixels * 0.36)
	draw_string_outline(FONT, Vector2(box.position.x, y), value, HORIZONTAL_ALIGNMENT_CENTER, box.size.x, pixels, 12, Look.INK)
	line(value, int(box.position.x), y, int(box.size.x), pixels, Color.WHITE)

static func draw_choice(control: Button, index: int, caption: String, detail: String) -> void:
	var box := Rect2(Vector2.ZERO,control.size)
	var selected := control.button_pressed
	Look.card(control, box, selected or control.is_hovered() or control.has_focus())
	var center := Vector2(65,box.size.y*0.5)
	Look.disc(control, center, 46)
	if index == 0:
		var shape := PackedVector2Array()
		var uv := PackedVector2Array()
		for i in 48:
			var v := Vector2.from_angle(i * TAU / 48)
			shape.append(center + v * 44)
			uv.append(Vector2(0.125, 0.25) + v * Vector2(0.12, 0.24))
		control.draw_polygon(shape, PackedColorArray([Color.WHITE]), uv, ICONS)
	elif index == 1:
		control.draw_texture_rect(Motion.HEAD, Rect2(center-Vector2.ONE*39,Vector2.ONE*78),false)
	elif index >= 0 and CLASSES[index] in ClassIcons.SHEETS:
		ClassIcons.face(control, CLASSES[index], center, 41)
	else:
		for axis in [Vector2.RIGHT,Vector2.DOWN]:
			control.draw_line(center-19*axis,center+19*axis,GOLD,5,true)
	var px := 32
	while px > 19 and FONT.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x > 268: px -= 1
	control.draw_string(FONT, Vector2(132,center.y-3),caption,HORIZONTAL_ALIGNMENT_LEFT,268,px,CREAM)
	control.draw_string(FONT, Vector2(132,center.y+35),detail,HORIZONTAL_ALIGNMENT_LEFT,288,24,GOLD)
	if selected: Look.check(control, Vector2(box.end.x-27,27),26)
