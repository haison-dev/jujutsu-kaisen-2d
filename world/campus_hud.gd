class_name CampusHUD
extends Node2D

signal walk_requested(point: Vector2)

const Target := preload("res://world/combat_target.gd")
const ExpFormat := preload("res://world/exp_format.gd")
const ATLAS := preload("res://world/campus_icons.png")
const INK := Color("4b2824")
const COPPER := Color("835037")
const GOLD := Color("edbf70")
const IVORY := Color("fff3ce")
const SCARLET := Color("ff263c")
const LessonBook := preload("res://world/campus_lessons.gd")
const SKILLS := ["Đấm", LessonBook.LESSONS.flash_cut.title, LessonBook.LESSONS.double_hit.title,
	LessonBook.LESSONS.black_flash.title, LessonBook.LESSONS.energy_buff.title]
const YUJI_SKILLS := preload("res://world/hud_art/yuji_skills.png")
# Source centers in combat slot order, starting with the basic attack.
const SKILL_CENTERS: Array[Vector2] = [
	Vector2(269,255), Vector2(764,255), Vector2(1260,255), Vector2(488,742), Vector2(1031,742),
]
const KEYS := ["Space","1","2","3","4"]
const EXP_FRAME := preload("res://world/hud_art/exp_frame.svg")
const EXP_FILL := preload("res://world/hud_art/exp_fill.svg")
const EXP_TRACK := Rect2(16, 28, 500, 8)
const EXP_JADE := Color("82ffcc")
const ATTACK_INSET := Vector2(138,138)
const ARC_RADIUS := 162.0
const ARC_START := -67.5
const ARC_STEP := 45.0
const REFRESH_SECONDS := 1.0 / 30.0

func skill_center(slot: int) -> Vector2:
	var origin := size_ui()-ATTACK_INSET
	if slot==0: return origin
	return origin+Vector2.from_angle(deg_to_rad(ARC_START-(slot-1)*ARC_STEP))*ARC_RADIUS

func skill_radius(slot: int) -> float:
	return 60.0 if slot==0 else 36.0

func key_rect(slot: int) -> Rect2:
	var half := 34 if slot==0 else 14
	return Rect2(skill_center(slot)+Vector2(-half,skill_radius(slot)-11),Vector2(half*2,25))

func over_skill(slot: int, p: Vector2) -> bool:
	return p.distance_to(skill_center(slot))<=skill_radius(slot)+7 or key_rect(slot).has_point(p)

var skill_art := Node2D.new()
var _vitals := Node2D.new()
var _growth_layer := Node2D.new()
var _refresh_in := 0.0
var _last_vitals := Vector4i.ZERO
var _has_summoner_portrait := false
var skill_layout := Vector2.ZERO
var _shortcut_hover := -1
var target_hover := false
var target_locked := false
var target_visible := false
var g: CampusGame
var atlas := preload("res://world/campus_map.gd").new(self)
var dungeons := preload("res://world/dungeon_panel.gd").new()
var revival_panel := preload("res://world/campus_revival_panel.gd").new()
var shortcuts := preload("res://world/campus_shortcuts.gd").new()
var options := preload("res://world/settings_panel.gd").new()
var growth := preload("res://world/campus_growth_notice.gd").new()
var collapsed := false
var expanded := false
var quest_panel := preload("res://world/campus_quest_panel.gd").new()
var font := FontVariation.new()
@onready var shop := preload("res://world/campus_shop.gd").new(self)
@onready var forge := preload("res://world/campus_forge.gd").new(self)
@onready var lessons := preload("res://world/campus_lesson_panel.gd").new(self)
@onready var bag := preload("res://world/campus_bag.gd").new(self)

func _ready() -> void:
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	skill_art.show_behind_parent = true
	skill_art.draw.connect(draw_skill_art)
	add_child(skill_art)
	_vitals.show_behind_parent = true
	_vitals.draw.connect(_draw_vitals)
	add_child(_vitals)
	_growth_layer.show_behind_parent = true
	_growth_layer.draw.connect(func(): growth.draw(self, _growth_layer))
	add_child(_growth_layer)
	var base := SystemFont.new()
	base.font_names = PackedStringArray(["Tahoma","Segoe UI","Arial","DejaVu Sans"])
	base.font_weight = 700
	font.base_font = base
	font.variation_transform = Transform2D(Vector2(0.87,0),Vector2(0,1),Vector2.ZERO)
	font.spacing_glyph = -1
	add_child(atlas)
	bag.character.attach(self)

# Text and meters read well at 30 Hz. Damage numbers move, so they redraw every frame.
func refresh(dt: float) -> void:
	_growth_layer.queue_redraw()
	_refresh_in -= dt
	var animated := has_browsing_panel() or g.dialogue or g.revival.waiting or g.director.scene != g.director.Scene.NONE
	if _refresh_in > dt * 0.5 and not animated: return
	_refresh_in = REFRESH_SECONDS
	queue_redraw()

func request_walk(point: Vector2) -> void:
	atlas.hide()
	walk_requested.emit(point)

func has_browsing_panel() -> bool:
	return options.open or dungeons.visible or bag.open or g.shop_open or lessons.open or forge.open

func size_ui() -> Vector2:
	return get_viewport_rect().size/scale

func text(s: String,p: Vector2,sz:=19,color:=Color("fff9e9"),outline:=4,layer: CanvasItem = self) -> void:
	p.x -= font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x*0.5
	if outline: layer.draw_string_outline(font,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,outline,Color(INK, color.a))
	layer.draw_string(font,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,color)

func paper(rect: Rect2,fill: Color,radius:=8,edge:=GOLD,layer: CanvasItem = self) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(2)
	style.set_corner_radius_all(radius)
	style.shadow_size = 3
	style.shadow_color = Color("180e18aa")
	layer.draw_style_box(style,rect)

func icon(id: int,center: Vector2,r: float, round_portrait := false, layer: CanvasItem = self) -> void:
	if id!=0:
		layer.draw_circle(center,r+7,INK)
		layer.draw_circle(center,r+5,Color("b5c3d6") if id >= 2 else GOLD)
		layer.draw_circle(center,r+2,Color("34435b") if id >= 2 else COPPER)
	var pts := PackedVector2Array()
	var uv := PackedVector2Array()
	var diamond := id == 0 and not round_portrait
	var sides := 4 if diamond else 48
	if diamond:
		for i in 3:
			var d := r+12-i*4
			layer.draw_colored_polygon([center+Vector2.LEFT*d,center+Vector2.UP*d,center+Vector2.RIGHT*d,center+Vector2.DOWN*d],[INK,GOLD,COPPER][i])
	var texture := YUJI_SKILLS if id >= 2 else ATLAS
	var origin := SKILL_CENTERS[id - 2] / texture.get_size() if id >= 2 else (Vector2(id, 0) + Vector2(0.5, 0.5)) / Vector2(4, 2)
	var extent := Vector2.ONE * 226.0 / texture.get_size() if id >= 2 else Vector2(0.12, 0.24)
	if id == 0 and g.megumi:
		texture = g.megumi.Motion.HEAD
		origin = Vector2(0.50,0.50)
		extent = Vector2.ONE*0.50
		layer.draw_colored_polygon([center+Vector2.LEFT*r,center+Vector2.UP*r,center+Vector2.RIGHT*r,center+Vector2.DOWN*r],INK)
	for i in sides:
		var v := Vector2.from_angle(i*TAU/sides)
		pts.append(center+v*r)
		uv.append(origin + v * extent)
	layer.draw_polygon(pts, PackedColorArray([Color.WHITE]), uv, texture)
	if diamond:
		for side in [-1,1]:
			var tip := center+Vector2(42*side,-21)
			layer.draw_circle(tip,6,INK)
			layer.draw_circle(tip,4,GOLD)
		pts.append(pts[0])
		layer.draw_polyline(pts,IVORY,2,true)
		return
	layer.draw_arc(center,r,0,TAU,48,INK,2,true)
	layer.draw_arc(center,r+4,PI,1.72*PI,32,IVORY,2,true)

func _draw_vitals() -> void:
	_gauge(_vitals,Vector2(69,41),255,Color("c0e335"),float(g.life)/g.max_life,"%d / %d" % [g.life,g.max_life])
	_gauge(_vitals,Vector2(69,71),239,Color("28dbdc"),g.energy/g.progress.max_energy,"%d / %d" % [g.energy,g.progress.max_energy])
	icon(0,Vector2(68,67),48,false,_vitals)

func _gauge(layer: CanvasItem,p: Vector2,w: float,c: Color,amount: float,caption: String) -> void:
	for i in 4:
		var a := p+Vector2(0,2*i)
		var end := w-2*i if i<3 else (w-6)*amount
		var h := 32-i*4
		var col: Color = [INK,GOLD,Color("422b2b"),c][i]
		if end>0:
			layer.draw_colored_polygon([a,a+Vector2(end,0),a+Vector2(maxf(0,end-13),h),a+Vector2(0,h)],col)
	for j in range(52,int((w-6)*amount)-16,10):
		layer.draw_arc(p+Vector2(j,16),12,-0.93,0.93,8,Color("ffffff40"),1.5,true)
	layer.draw_line(p+Vector2(0,8),p+Vector2((w-10)*amount,8),Color("ffffff65"),3)
	text(caption,p+Vector2(w*0.53,22),17,Color("fff9e9"),4,layer)

func exp_bar() -> Rect2:
	var screen := size_ui()
	var size := EXP_FRAME.get_size() * 0.5
	return Rect2(Vector2((screen.x - size.x) * 0.5, screen.y - size.y - 4), size)

func exp_ratio() -> float:
	if g.progress.at_level_cap: return 1.0
	return clampf(g.progress.current_exp / g.progress.exp_required, 0.0, 1.0)

func exp_percent(ratio: float) -> String:
	if ratio >= 1: return "100%"
	if ratio > 0 and ratio < 0.001: return "<0,1%"
	return ("%.1f%%" % (floorf(ratio * 1000) / 10)).replace(".", ",")

func draw_exp_bar() -> void:
	var frame := exp_bar()
	var ratio := exp_ratio()
	var caption := "Đã đạt cấp tối đa"
	if not g.progress.at_level_cap:
		caption = "%s  /  %s" % [ExpFormat.compact(g.progress.current_exp), ExpFormat.compact(g.progress.exp_required)]
	draw_texture_rect(EXP_FRAME, frame, false)
	var baseline := frame.position + Vector2(frame.size.x * 0.5, 20)
	text("EXP", baseline - Vector2(152, 0), 16, GOLD, 0)
	text(caption, baseline, 16, IVORY, 0)
	text(exp_percent(ratio), baseline + Vector2(150, 0), 15, EXP_JADE, 0)
	var track := Rect2(frame.position + EXP_TRACK.position, EXP_TRACK.size)
	var width := track.size.x * ratio
	if width > 0:
		var fill := Rect2(track.position, Vector2(width, track.size.y))
		draw_texture_rect_region(EXP_FILL, fill, Rect2(Vector2.ZERO, fill.size * 2))
	for step in range(1, 10):
		var mark := track.position + Vector2(track.size.x * step / 10.0, 0)
		draw_rect(Rect2(mark, Vector2(1.5, track.size.y)), Color("110c20bf"))
		draw_rect(Rect2(mark, Vector2(1.5, 4 if step == 5 else 2)), GOLD)
	if ratio > 0 and ratio < 1:
		var tip := track.position + Vector2(clampf(width, 2, track.size.x - 2), track.size.y * 0.5)
		draw_line(tip - Vector2(0, 4), tip + Vector2(0, 4), Color("82ffcc80"), 5)
		draw_line(tip - Vector2(0, 5), tip + Vector2(0, 5), Color("ecfff5"), 2)

func bubble_position() -> Vector2:
	return g.GOJO-Vector2(0,g.GOJO_SIZE.y+116)

func show_bubble() -> bool:
	var x: float = (get_viewport().canvas_transform*g.GOJO).x/scale.x
	return x>245 and x<size_ui().x-365

func draw_names(layer: Node2D) -> void:
	var player: Vector2 = g.hero.position-Vector2(0,209)
	var teacher: Vector2 = g.GOJO-Vector2(0,g.GOJO_SIZE.y+17)
	var vendor: Vector2 = g.MAKI-Vector2(0,g.MAKI_SIZE.y+17)
	if g.map_index == 0 and absf(player.y-vendor.y)<44:
		var shift := maxf(0,203-absf(player.x-vendor.x))*0.5*signf(player.x-vendor.x)
		player.x += shift
		vendor.x -= shift
	var show_teacher: bool = g.map_index==0 and show_bubble()
	if show_teacher and absf(player.y-teacher.y)<44:
		var gap := maxf(0,203-absf(player.x-teacher.x))
		var shift := gap*0.5*(1 if player.x>=teacher.x else -1)
		player.x += shift
		teacher.x -= shift
	var entities := []
	if not g.hero.vanished() and not g.revival.waiting:
		entities.append([player,"Megumi Fushiguro" if g.megumi else g.player_name])
		var collection := g.progress.collection
		var title := collection.visible_item("collection_title")
		if title:
			var at := player - Vector2(145, 37)
			layer.draw_string_outline(font, at, title.name, HORIZONTAL_ALIGNMENT_CENTER, 290, 23, 7, INK)
			layer.draw_string(font, at, title.name, HORIZONTAL_ALIGNMENT_CENTER, 290, 23, GOLD)
		for slot in ["collection_outfit", "collection_mount"]:
			var item := collection.visible_item(slot)
			if item:
				var side := -1 if slot == "collection_outfit" else 1
				shop.Art.item(layer, item.icon, player + Vector2(side * 110, -12), 32)
	if show_teacher: entities.append([teacher,"Gojo Satoru"])
	if g.map_index == 0:
		entities.append([vendor,"Maki Zenin"])
		var coordinator := g.IJICHI - Vector2(0, g.MAKI_SIZE.y + 17)
		entities.append([coordinator,"Ijichi Kiyotaka"])
		layer.draw_string_outline(font,coordinator-Vector2(145,37),"Phó bản",HORIZONTAL_ALIGNMENT_CENTER,290,23,7,INK)
		layer.draw_string(font,coordinator-Vector2(145,37),"Phó bản",HORIZONTAL_ALIGNMENT_CENTER,290,23,GOLD)
		var tag := vendor-Vector2(145,37)
		layer.draw_string_outline(font,tag,"Cửa hàng · Đổi ấn",HORIZONTAL_ALIGNMENT_CENTER,290,23,7,INK)
		layer.draw_string(font,tag,"Cửa hàng · Đổi ấn",HORIZONTAL_ALIGNMENT_CENTER,290,23,GOLD)
	for entry in entities:
		var p: Vector2 = entry[0]-Vector2(145,0)
		layer.draw_string_outline(font,p,entry[1],HORIZONTAL_ALIGNMENT_CENTER,290,31,8,INK)
		layer.draw_string(font,p,entry[1],HORIZONTAL_ALIGNMENT_CENTER,290,31,Color("fff9ed"))
	if g.map_index!=0 or g.dialogue or not show_bubble(): return
	var at: Vector2 = bubble_position()
	var box := StyleBoxFlat.new()
	box.bg_color = Color("fff5dcf5")
	box.border_color = COPPER
	box.set_border_width_all(2)
	box.set_corner_radius_all(16)
	layer.draw_style_box(box,Rect2(at-Vector2(155,48),Vector2(310,96)))
	layer.draw_colored_polygon([at+Vector2(-12,46),at+Vector2(12,46),at+Vector2(0,61)],box.bg_color)
	var lines := ["Yuji, vào sân", "luyện tập nào!"]
	if g.training == 3:
		var s = g.progress.story
		lines = ["Nhiệm vụ mới",s.current.title]
		if s.step == s.Step.REPORT: lines = ["Vất vả rồi!", "Đến nhận thưởng nhé."]
		elif s.step == s.Step.COMPLETE: lines = ["Có tin báo từ", "rạp phim!"]
	for i in 2:
		layer.draw_string(font,at+Vector2(-150,-5+33*i),lines[i],HORIZONTAL_ALIGNMENT_CENTER,300,26,INK)

func service_button(row: int) -> Rect2:
	var sz := size_ui()
	return Rect2(sz.x/2+295,sz.y-109-row*72,281,58)

func choice() -> Rect2:
	return service_button(0)

func shrine_button() -> Rect2:
	return service_button(2)

func close_at() -> Vector2:
	return Vector2(size_ui().x/2+242,size_ui().y-221)

const MINI_SIZE := Vector2(174, 112)
const MINI_HEADER := 29.0
const MINI_FOOTER := 23.0
const MINI_TOGGLE := 27.0

# The inner rectangle is shared by terrain, markers and click-to-walk.
func minimap() -> Rect2:
	return Rect2(Vector2(size_ui().x - MINI_SIZE.x - 16, 14 + MINI_HEADER), MINI_SIZE)

func minimap_frame() -> Rect2:
	var m := minimap()
	return m.grow_individual(3, MINI_HEADER, 3, -m.size.y if collapsed else MINI_FOOTER)

func area_badge() -> Rect2:
	var m := minimap()
	return Rect2(m.position.x - 8, m.end.y - 2, 55, 25)

func draw_minimap() -> void:
	var m := minimap()
	var frame := minimap_frame()
	paper(frame, Color("392027"), 8, COPPER)
	var top := frame.position
	var center := Vector2(m.get_center().x, top.y + 20)
	var title: String = g.zone.title
	if g.map_index == g.Story.JOGO and g.trial.domain >= 1: title = "Cái Quan Thiết Vi Sơn"
	var title_size := 16
	while title_size > 12 and font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, title_size).x > m.size.x - 48:
		title_size -= 1
	text(title, center, title_size, IVORY, 0)
	text("M", Vector2(frame.end.x - 13, center.y), 14, GOLD, 0)
	for i in 2:
		var a := top + Vector2(14, (9 if collapsed else 14) + i * 6)
		var tip := a + Vector2(0, 5 if collapsed else -5)
		draw_polyline([a - Vector2(7,0), tip, a + Vector2(7,0)], GOLD, 3, true)
	if collapsed:
		return
	g.draw_ground(self, m)
	draw_rect(m, Color("12172b38"))
	draw_rect(m.grow(0.5), Color("bb8750"), false, 1)
	atlas.local_marks(self, m, true)
	var badge := area_badge()
	paper(badge, Color("621b2a"), 7)
	text("Khu %d" % (g.map_index + 1), badge.get_center() + Vector2(0, 5), 14, IVORY, 0)
	var coords := "X %d   Y %d" % [g.hero.position.x, g.hero.position.y]
	text(coords, Vector2((badge.end.x + m.end.x) * 0.5, m.end.y + 16), 14, IVORY, 0)

const AUTO_SIZE := Vector2(94,40)
# Sweep directly into the screen edges, leaving the Space key clear.
func target_contour() -> PackedVector2Array:
	var edge := size_ui()
	var start := Vector2(0, 134)
	var shape := PackedVector2Array()
	for i in 41:
		var offset := start.bezier_interpolate(Vector2(49,115), Vector2(115,49), Vector2(134,0), i / 40.0)
		shape.append(edge - offset)
	shape.append(edge)
	return shape

func target_center() -> Vector2:
	return size_ui() - Vector2(47, 48)

func over_target(p: Vector2) -> bool:
	return Rect2(size_ui() - Vector2(134,134), Vector2(134,134)).has_point(p) and Geometry2D.is_point_in_polygon(p, target_contour())

func draw_target_button() -> void:
	var shape := target_contour()
	var hover := target_hover
	var locked := target_locked
	var accent := IVORY if hover else Color("ffda90")
	var tint := Color("782536ac") if hover or locked else Color("24132684")
	var colors := PackedColorArray()
	var edge := size_ui()
	for point in shape:
		colors.append(tint.lerp(Color("240f1deb"), 1.0 - point.distance_to(edge) / 134.0))
	skill_art.draw_polygon(shape, colors)
	shape.resize(shape.size() - 1)
	skill_art.draw_polyline(shape, Color("341424bb"), 4, true)
	skill_art.draw_polyline(shape, Color(accent, 0.8 if hover else 0.52), 1.5, true)
	var at := target_center()
	# Paired arrows around a sight, with a red center for a locked target.
	for shadow in [true, false]:
		var ink := Color("301321") if shadow else accent
		var weight := 5.0 if shadow else 2.5
		for angle in [0.55, PI + 0.55]:
			var end: float = angle + 2.0
			skill_art.draw_arc(at, 21, angle, end, 28, ink, weight + 1, true)
			var radial := Vector2.from_angle(end)
			var head := at + radial * 21
			var tangent := radial.orthogonal()
			var arrow := PackedVector2Array([head + tangent * 8 - radial,
				head - tangent * 4 + radial * 6, head - tangent * 4 - radial * 6])
			skill_art.draw_colored_polygon(arrow, ink)
			if shadow:
				arrow.append(arrow[0])
				skill_art.draw_polyline(arrow, ink, 2, true)
		skill_art.draw_arc(at, 12, 0, TAU, 36, ink, weight, true)
		for axis in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			skill_art.draw_line(at + axis * 8, at + axis * 16, ink, weight, true)
	skill_art.draw_circle(at, 5, Color("321b27"), true, -1, true)
	skill_art.draw_circle(at, 3.5, Color("ff5946") if locked else IVORY, true, -1, true)

func auto_center() -> Vector2:
	return skill_center(1)-Vector2(0,84)

func over_auto(p: Vector2) -> bool:
	var local := p - auto_center()
	var radius := AUTO_SIZE.y * 0.5
	local.x = maxf(0,absf(local.x) - (AUTO_SIZE.x * 0.5 - radius))
	return local.length() <= radius + 2

func draw_auto() -> void:
	var center := auto_center()
	var active: bool = g.auto_enabled
	var hover := over_auto(get_local_mouse_position())
	var rim := Color("8dffbc") if active else GOLD
	var box := Rect2(center - AUTO_SIZE * 0.5, AUTO_SIZE)
	paper(box.grow(2),INK,22,INK)
	paper(box,Color("106448") if active else Color("392027"),20,IVORY if hover else rim)
	var mark := center - Vector2(26,0)
	if active:
		for x in [-6,2]:
			draw_rect(Rect2(mark+Vector2(x,-7),Vector2(4,14)),IVORY)
	else:
		draw_colored_polygon([mark+Vector2(-5,-8),mark+Vector2(8,0),mark+Vector2(-5,8)],GOLD)
	text("Auto",center+Vector2(11,6),19,IVORY,0)
	if hover:
		var note := "Q  ·  Tắt tự đánh" if active else "Q  ·  Bật tự đánh"
		if active and g.auto_target<0:
			note = ("Chờ quái hồi sinh" if g.map_index!=0 else "Chờ người rơm hồi phục") + "  ·  Q để tắt"
		text(note,center-Vector2(46,34),17)

func buff_rect() -> Rect2:
	var y := quest_panel.PANEL.end.y + 9 if expanded else 177.0
	if quest_panel.social_open: y = quest_panel.PANEL.end.y + quest_panel.social_offset(self).y + 9
	return Rect2(102, y, 48, 65)

func draw_buff(mouse: Vector2) -> void:
	var tools = g.progress.tools
	var timer: String = tools.countdown()
	if timer.is_empty(): return
	var box := buff_rect()
	var at := box.position + Vector2(box.size.x * 0.5, 23)
	shop.Art.item(self, tools.active, at, 46)
	text(timer, at + Vector2(0,37), 16, IVORY, 4)
	if g.dialogue or atlas.visible or not box.has_point(mouse): return
	var tip := Rect2(box.position + Vector2(56,0), Vector2(180,65))
	paper(tip, Color("321c26f5"), 8)
	text(tools.CATALOG[tools.active].name, tip.get_center() - Vector2(0,7), 18, GOLD, 0)
	text(tools.effect(tools.active), tip.get_center() + Vector2(0,19), 17, IVORY, 0)

func click(p: Vector2) -> bool:
	if forge.open:
		forge.click(p)
		return true
	if lessons.open:
		lessons.click(p)
		return true
	if not g.dialogue and not g.shop_open and shortcuts.click(self, p):
		return true
	if g.dialogue:
		if p.distance_to(close_at())<34: g.dialogue = false
		elif g.speaker == g.Npc.VENDOR: shop.choose_service(p)
		elif lessons.entry().has_point(p): lessons.toggle()
		elif g.progress.forest_complete and shrine_button().has_point(p): g.choose_shrine()
		elif choice().has_point(p): g.choose_training()
		g.refresh_overlay()
		return true
	if buff_rect().has_point(p) and g.progress.tools.remaining() > 0: return true
	if over_target(p):
		g.cycle_target()
		return true
	if over_auto(p):
		g.toggle_auto()
		return true
	var m := minimap()
	var on_badge := not collapsed and area_badge().has_point(p)
	if minimap_frame().has_point(p) or on_badge:
		if p.x < m.position.x + MINI_TOGGLE and p.y < m.position.y: collapsed = not collapsed
		elif not collapsed and not on_badge and m.has_point(p):
			var place := (p-m.position)/m.size*g.MAP_SIZE
			if not atlas.select_campus_point(place, 130.0): request_walk(place)
		else: atlas.open_map()
		return true
	if quest_panel.click(self,p): return true
	for i in 5:
		if over_skill(i,p):
			g.cast(i)
			return true
	return false

func target_frame() -> Rect2:
	return Rect2(size_ui().x * 0.5 - 168, 14, 336, 80)

func framed_target() -> Target:
	var index := g.selected_target
	if g.map_index == g.Story.JOGO and g.trial.phase == g.trial.Phase.BOSS:
		index = g.targets.size() - 1
	if index < 0 or index >= g.targets.size(): return null
	var enemy: Target = g.targets[index]
	return enemy if enemy.hp > 0 and enemy.level > 0 else null

func draw_enemy(enemy: Target) -> void:
	var frame := target_frame()
	var at := frame.position
	var rim := GOLD if enemy.boss else Color("c58d56")
	paper(frame, Color("291621f5"), 12, rim)
	var center := at + Vector2(40, 40)
	draw_circle(center, 34, rim, true, -1, true)
	draw_circle(center, 32, Color("581f28") if enemy.boss else Color("180f1b"), true, -1, true)
	var size := enemy.portrait.get_size()
	size *= 56.0 / maxf(size.x, size.y)
	draw_texture_rect(enemy.portrait, Rect2(center - size * 0.5, size), false)
	text(enemy.title, at + Vector2(171, 30), 18, GOLD if enemy.boss else IVORY, 2)
	text("Lv.%d" % enemy.level, at + Vector2(294, 30), 16, GOLD, 2)
	var bar := Rect2(at + Vector2(82, 40), Vector2(240, 26))
	draw_rect(bar.grow(1), rim)
	draw_rect(bar, Color("421920"))
	var fill := bar
	fill.size.x *= float(enemy.hp) / enemy.max_hp
	draw_rect(fill, Color("ce2846") if enemy.boss else Color("da4331"))
	draw_rect(Rect2(fill.position, Vector2(fill.size.x, 4)), Color("ffffff35"))
	if g.map_index == g.Story.JOGO and enemy.boss:
		var mark := bar.position + Vector2(bar.size.x * g.trial.DOMAIN_AT, 0)
		draw_line(mark, mark + Vector2(0, bar.size.y), GOLD, 2)
	text("%d / %d" % [enemy.hp, enemy.max_hp], bar.get_center() + Vector2(0, 6), 17)

func draw_trial(mid: float, has_frame: bool) -> void:
	var trial = g.trial
	var top := 122 if has_frame else 30
	if not trial.casts.is_empty():
		var cast = trial.casts[0]
		text(trial.CASTS[cast.name],Vector2(mid,top),20,IVORY,6)
		draw_rect(Rect2(mid-110,top+8,220,4),INK)
		draw_rect(Rect2(mid-110,top+8,220*minf(1,cast.age/cast.wind),4),GOLD)

func draw_nearby_npc(mid: float) -> void:
	if (g.approaching and g.npc_target == g.Npc.COORDINATOR) or g.in_npc_range(g.Npc.COORDINATOR):
		paper(Rect2(mid-161,32,322,46), Color("392027"))
		text("Ijichi Kiyotaka   ·   Phó bản",Vector2(mid,62),18,GOLD)
	elif (g.approaching and g.npc_target == g.Npc.TEACHER) or g.near_teacher():
		_gauge(self,Vector2(mid-82,44),224,Color("98c64a"),1,"100 / 100")
		icon(1,Vector2(mid-94,61),35)
		text("Lv.100",Vector2(mid-94,110),16,GOLD)
		text("Gojo Satoru",Vector2(mid+31,96),19,IVORY)
	elif g.near_vendor() or g.heading_to_shop:
		paper(Rect2(mid-161,32,322,46), Color("392027"))
		text("Maki Zenin   ·   Cửa hàng và đổi ấn",Vector2(mid,62),18,GOLD)
func draw_skill_art() -> void:
	# Link the four equal sectors behind the medallions.
	var hub := skill_center(0)
	for i in range(1,4):
		var a := deg_to_rad(ARC_START-i*ARC_STEP)
		var b := a+deg_to_rad(ARC_STEP)
		skill_art.draw_arc(hub,ARC_RADIUS,a,b,18,INK,5,true)
		skill_art.draw_arc(hub,ARC_RADIUS,a,b,18,GOLD,2,true)
		var joint := hub+Vector2.from_angle((a+b)*0.5)*ARC_RADIUS
		skill_art.draw_circle(joint,6,INK)
		skill_art.draw_circle(joint,3.5,GOLD)
	for i in 5:
		if g.megumi:
			var r := skill_radius(i)
			var at := skill_center(i)
			skill_art.draw_circle(at,r+3,GOLD)
			skill_art.draw_texture_rect_region(g.megumi.ICONS,Rect2(at-Vector2(r,r),Vector2.ONE*r*2),Rect2(g.megumi.CENTERS[i]-Vector2(245,245),Vector2(490,490)))
		else:
			icon(i + 2, skill_center(i), skill_radius(i), false, skill_art)

		var rect := key_rect(i)
		paper(rect,Color("321820"),10,GOLD,skill_art)
		text(KEYS[i],rect.get_center()+Vector2(0,6),16,GOLD,0,skill_art)
	if target_visible:
		draw_target_button()
		shortcuts.draw_icons(self, _shortcut_hover)

func _draw() -> void:
	var sz := size_ui()
	skill_art.visible = not (options.open or dungeons.visible or g.revival.waiting or bag.open or g.shop_open or lessons.open or forge.open)
	_vitals.visible = skill_art.visible
	_growth_layer.visible = skill_art.visible
	if options.open:
		options.draw(self)
		return
	var show_target := not g.dialogue
	var over := show_target and over_target(get_local_mouse_position())
	var locked := g.selected_target >= 0
	var shortcut := shortcuts.hovered(self, get_local_mouse_position()) if show_target else -1
	if skill_layout != sz or target_hover != over or target_locked != locked or target_visible != show_target or shortcut != _shortcut_hover:
		_shortcut_hover = shortcut
		target_hover = over
		target_locked = locked
		target_visible = show_target
		skill_layout = sz
		skill_art.queue_redraw()
	if dungeons.visible:
		dungeons.draw(self)
		return
	if g.revival.waiting:
		revival_panel.draw(self)
		return
	if bag.open:
		bag.draw_window()
		return
	if g.shop_open:
		shop.draw_window()
		return
	if forge.open:
		forge.draw()
		return
	if lessons.open:
		lessons.draw()
		return
	var mid := sz.x/2
	var vitals := Vector4i(g.life, g.max_life, int(g.energy * 4), g.progress.max_energy)
	if vitals != _last_vitals or _has_summoner_portrait != (g.megumi != null):
		_last_vitals = vitals
		_has_summoner_portrait = g.megumi != null
		_vitals.queue_redraw()
	text("Lv.%d" % g.level,Vector2(68,133),19,GOLD)
	var identity := g.player_name + "  ·  " + g.COMBAT_PROFILE.class_name_vi
	if g.map_index == 1:
		var mode := "F6  ·  Megumi"
		if g.megumi:
			identity = "Megumi  ·  Triệu hồi sư"
			mode = "F6  ·  Yuji       5  ·  Ma Hư La  " + ("%d s" % ceili(g.megumi.cooldowns[5]) if g.megumi.cooldowns[5] > 0 else "80 CE")
		text(mode,Vector2(mid,sz.y-102),18,GOLD)
	var name_size := mini(19, floori(19 * 235.0 / font.get_string_size(identity, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x))
	text(identity,Vector2(218,32),name_size,IVORY)
	draw_exp_bar()
	if g.save_failed:
		text("Chưa lưu được tiến độ",Vector2(mid,145),19,SCARLET)
	quest_panel.draw(self)
	var enemy := framed_target()
	if enemy: draw_enemy(enemy)
	if g.map_index == g.Story.JOGO:
		draw_trial(mid, enemy != null)
	elif enemy == null and g.map_index == 0:
		draw_nearby_npc(mid)
	draw_minimap()
	draw_auto()
	var mouse := get_local_mouse_position()
	draw_buff(mouse)
	var hover := -1
	var hub := skill_center(0)
	for i in 5:
		var p := skill_center(i)
		var r := skill_radius(i)
		if over_skill(i,mouse): hover = i
		var delay: float = g.megumi.cooldowns[i] if g.megumi else g.hero.cooldown(i)
		if delay > 0:
			var color: Color = g.hero.SkillFX.BLUE if i == 4 else IVORY
			var fraction: float = g.megumi.cooldown_fraction(i) if g.megumi else minf(1.0, delay / g.combat.cooldown_duration(i, g.progress))
			draw_arc(p,r+9,-PI/2,TAU*fraction-PI/2,48,color,4,true)
			draw_circle(p,r-2,Color("10091ab0"))
			text(str(ceili(delay)),p+Vector2(0,7),22)
		elif i>0 and g.hero.action==i+2:
			var remaining: float = 1.0-g.hero.elapsed/g.hero.TIMES[i+2]
			draw_arc(p,r+9,-PI/2,TAU*remaining-PI/2,48,IVORY,4,true)
	if hover>=0 and not g.dialogue:
		var tip := hub-Vector2(135,ARC_RADIUS+72)
		tip.x = minf(tip.x,sz.x-96)
		var skill_name: String = SKILLS[hover]
		if g.megumi:
			skill_name = g.megumi.NAMES[hover]
		elif hover > 0:
			var rank := g.progress.lessons.level_for(g.COMBAT_PROFILE.skill_slots[hover])
			skill_name += " · Cấp %d" % rank
		text(skill_name,tip,18)
	if not g.dialogue:
		text("Tab", target_center() + Vector2(24, 34), 16, IVORY, 3)
		if target_hover:
			text("Đổi mục tiêu", skill_center(0) - Vector2(0, 87), 17)
		shortcuts.draw_counts(self, _shortcut_hover)
		if g.director.scene != g.director.Scene.NONE:
			g.director.draw(self)
		else:
			shop.draw_notification()
		return
	draw_rect(Rect2(Vector2.ZERO,sz),Color("0f081ab0"))
	var start := Vector2(mid-502,sz.y-223)
	paper(Rect2(start,Vector2(766,173)),Color("663928f5"),10)
	paper(Rect2(start,Vector2(766,47)),Color("482223"),7)
	if g.speaker == g.Npc.VENDOR:
		draw_vendor_choices(start)
	else:
		draw_teacher_choices(start)
	var cross := close_at()
	draw_circle(cross,25,INK)
	draw_arc(cross,24,0,TAU,40,GOLD,2)
	for sign_x in [-1,1]:
		var v := Vector2(sign_x*11,11)
		draw_line(cross-v,cross+v,GOLD,5,true)
	if shop.remaining > 0:
		text(shop.message,Vector2(mid,sz.y-272),18,GOLD)

func draw_vendor_choices(start: Vector2) -> void:
	text("Maki Zenin",start+Vector2(177,32),24,GOLD)
	shop.draw_maki(start+Vector2(9,82),182.0)
	text("Cần tiếp tế hay muốn đổi ấn chú cụ?",start+Vector2(393,95),23)
	text("Muốn bán vật phẩm thì mở Túi đồ khi ở gần tôi.",start+Vector2(393,134),20,IVORY)
	for i in shop.available_services():
		shop.button(service_button(i),shop.SERVICE_LABELS[i],i == shop.Service.BUY)

func draw_teacher_choices(start: Vector2) -> void:
	text("Gojo Satoru",start+Vector2(177,32),24,GOLD)
	icon(1,start+Vector2(9,89),91)
	var label := "Bắt đầu tập   ›" if g.training == 0 else "Tiếp tục tập   ›"
	if g.training == 3:
		var s = g.progress.story
		var lines: PackedStringArray = s.teacher_lines()
		label = s.action() + "   ›"
		text(lines[0],start+Vector2(408,95),22)
		text(lines[1],start+Vector2(408,134),20,IVORY)
		if g.progress.forest_complete:
			var q = g.progress.quests
			var caption := "Phụ  ·  Nhận việc ở đền"
			if q.ready(q.MAIN): caption = "Phụ  ·  Nhận thưởng"
			elif q.accepted(q.MAIN): caption = "Phụ  ·  Đến Đền hoang"
			shop.button(shrine_button(),caption)
	elif g.training == 2:
		text("Cú đấm tốt lắm, Yuji.",start+Vector2(393,95),23)
		text("Giờ áp sát người rơm rồi tung Hắc Thiểm [3].",start+Vector2(393,134),21,IVORY)
	else:
		text("Yuji, luyện tập với dãy người rơm dưới sân nhé.",start+Vector2(393,95),23)
		text("Đấm áp sát [1] rồi tung Hắc Thiểm [3].",start+Vector2(393,134),21,IVORY)
	var btn := choice()
	shop.button(lessons.entry(),"Học kỹ năng",true)
	paper(btn,Color("a56837"),10,IVORY)
	paper(btn.grow(-5),Color("825030"),7)
	text(label,btn.get_center()+Vector2(0,8),22,IVORY)
