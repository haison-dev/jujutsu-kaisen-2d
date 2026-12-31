class_name CampusHUD
extends Node2D

signal walk_requested(point: Vector2)

const Target := preload("res://world/combat/combat_target.gd")
const Look := preload("res://world/ui/hud_look.gd")
const FONT := preload("res://world/ui/art/FiraSansCondensed-Bold.ttf")
const ATLAS := preload("res://world/ui/campus_icons.png")
const INK := Color("4b2824")
const COPPER := Color("835037")
const GOLD := Color("edbf70")
const IVORY := Color("fff3ce")
const SCARLET := Color("ff263c")
const JADE := Color("7bfadd")
const ClassIcons := preload("res://world/ui/class_icons.gd")
const CharacterPreview := preload("res://world/ui/character_preview.gd")
const SkillBar := preload("res://world/combat/skill_bar.gd")
const Bindings := preload("res://world/settings/campus_bindings.gd")
const YUJI_SKILLS := preload("res://characters/yuji/skills.png")
const DOMAIN_ICONS := {
	CampusGame.Classes.YUJI: preload("res://characters/yuji/domain_icon.png"),
	CampusGame.Classes.NOBARA: preload("res://characters/nobara/domain_icon.png"),
	CampusGame.Classes.PANDA: preload("res://characters/panda/domain_icon.png"),
}
# Source centers in combat slot order, starting with the basic attack.
const SKILL_CENTERS: Array[Vector2] = [
	Vector2(269,255), Vector2(764,255), Vector2(1260,255), Vector2(488,742), Vector2(1031,742),
]

const EXP_FRAME := preload("res://world/ui/art/exp_frame.svg")
const EXP_FILL := preload("res://world/ui/art/exp_fill.svg")
const EXP_TRACK := Rect2(6, 3, 300, 14)
const ATTACK_INSET := Vector2(112,122)
const INNER_SLOTS := 3
const ARC_RADIUS := 130.0
const ARC_START := -81.0
const ARC_STEP := 54.0
const OUTER_RADIUS := 228.0
const OUTER_START := -77.0
const OUTER_STEP := 29.0
const REFRESH_SECONDS := 1.0 / 30.0

func skill_center(slot: int) -> Vector2:
	var origin := size_ui() - ATTACK_INSET
	if slot == 0: return origin
	if slot <= INNER_SLOTS:
		return origin + Vector2.from_angle(deg_to_rad(ARC_START - (slot - 1) * ARC_STEP)) * ARC_RADIUS
	return origin + Vector2.from_angle(deg_to_rad(OUTER_START - (slot - INNER_SLOTS - 1) * OUTER_STEP)) * OUTER_RADIUS

func skill_radius(slot: int) -> float:
	return 56.0 if slot == 0 else 34.0

func key_rect(slot: int) -> Rect2:
	var half := 34 if slot==0 else 14
	return Rect2(skill_center(slot)+Vector2(-half,skill_radius(slot)-11),Vector2(half*2,25))

func over_skill(slot: int, p: Vector2) -> bool:
	return p.distance_to(skill_center(slot))<=skill_radius(slot)+7 or key_rect(slot).has_point(p)

var skill_art := Node2D.new()
var _vitals := Node2D.new()
var _growth_layer := Node2D.new()
var _refresh_in := 0.0
var _next_sample_ms := 0
var _fps := 0
var _ping_ms := -1
var _last_vitals := []
var _identity := ""
var skill_layout := Vector2.ZERO
var _shared_id := ""
var _shortcut_hover := -1
var target_hover := false
var target_locked := false
var target_visible := false
var g: CampusGame
var atlas := preload("res://world/map/campus_map.gd").new(self)
var dungeons := preload("res://world/ui/dungeon_panel.gd").new()
var handbook := preload("res://world/ui/handbook_panel.gd").new(self)
var activities := preload("res://world/ui/activity_panel.gd").new(self)
var revival_panel := preload("res://world/ui/campus_revival_panel.gd").new()
var shortcuts := preload("res://world/ui/campus_shortcuts.gd").new()
var options := preload("res://world/ui/settings_panel.gd").new()
var growth := preload("res://world/ui/campus_growth_notice.gd").new()
var collapsed := false
var expanded := false
var station := preload("res://world/ui/station_panel.gd").new()
var quest_panel := preload("res://world/ui/campus_quest_panel.gd").new()
var font: Font = FONT
@onready var shop := preload("res://world/ui/inventory/campus_shop.gd").new(self)
@onready var forge := preload("res://world/ui/inventory/campus_forge.gd").new(self)
@onready var lessons := preload("res://world/ui/campus_lesson_panel.gd").new(self)
@onready var bag := preload("res://world/ui/inventory/campus_bag.gd").new(self)
@onready var binding_panel := preload("res://world/ui/campus_binding_panel.gd").new(self)

func bound_skill(slot: int) -> int:
	return g.bindings.skill(slot)

func has_skill(id: int) -> bool:
	return not g.skills.state(id).id.is_empty()

func is_domain_skill(id: int) -> bool:
	return g.megumi != null and id == SkillBar.DOMAIN_SLOT

func is_ritual_skill(id: int) -> bool:
	return g.megumi != null and id == SkillBar.RITUAL_SLOT

func learned_skill(id: int) -> bool:
	return g.skills.skill_state(id).is_learned

func skill_caption(id: int) -> String:
	return g.skills.skill_state(id).title

func draw_locked_skill(state: SkillBar.State, at: Vector2, radius: float) -> void:
	var caption := ""
	if state.id == "domain":
		var domain := g.progress.domain
		caption = "%d/%d" % [domain.shards, domain.PRICE]
	elif state.lock_reason.begins_with("Cần cấp "):
		caption = "Cấp " + state.lock_reason.trim_prefix("Cần cấp ")
	elif lessons.learnable(state.id):
		caption = "Học"
	draw_circle(at, radius, Color("140b07b8"), true, -1, true)
	if caption.is_empty() or radius < 27:
		Look.lock(self, at, radius * 0.9)
		return
	Look.lock(self, at - Vector2(0, 10), radius * 0.65)
	text(caption, at + Vector2(0, 17), 15, GOLD)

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
	add_child(atlas)
	bag.character.attach(self)
	if g.class_id == g.Classes.PANDA:
		var guardian := preload("res://characters/panda/fx.gd").new()
		guardian.attach(g)
		growth.hits_cleared.connect(guardian.reset)
	elif g.class_id == g.Classes.NOBARA:
		var effects := preload("res://characters/nobara/nails.gd").new()
		effects.attach(g)
		growth.hits_cleared.connect(effects.reset)

# Text and meters read well at 30 Hz. Damage numbers move, so they redraw every frame.
func refresh(dt: float) -> void:
	_growth_layer.queue_redraw()
	_refresh_in -= dt
	var animated := has_browsing_panel() or g.dialogue or g.revival.waiting or g.director.scene != g.director.Scene.NONE
	if _refresh_in > dt * 0.5 and not animated: return
	_refresh_in = REFRESH_SECONDS
	var outfit := g.progress.collection.visible_item("collection_outfit")
	CharacterPreview.outfit(g.hero, outfit.icon if outfit else "")
	lessons.announce()
	queue_redraw()

func request_walk(point: Vector2) -> void:
	atlas.hide()
	walk_requested.emit(point)

func reveal_combat_prompt() -> void:
	atlas.hide()
	if bag.open: bag.toggle()

func has_browsing_panel() -> bool:
	return options.open or handbook.open or activities.open or dungeons.visible or bag.open or g.shop_open or lessons.open or forge.open

func size_ui() -> Vector2:
	return get_viewport_rect().size/scale

func text(s: String,p: Vector2,sz:=19,color:=Color("fff9e9"),outline:=4,layer: CanvasItem = self) -> void:
	p.x -= font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x*0.5
	p = crisp(p)
	if outline: layer.draw_string_outline(font,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,outline,Color(Look.INK, color.a))
	layer.draw_string(font,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,color)

# Letters start on a whole screen pixel, otherwise their edges blur.
func crisp(p: Vector2) -> Vector2:
	return (p * scale).round() / scale

static func grouped(value: int) -> String:
	var digits := str(value)
	for i in range(digits.length() - 3, 0, -3): digits = digits.insert(i, ".")
	return digits

static func health_label(current: int, maximum: int) -> String:
	return "%s / %s" % [grouped(current), grouped(maximum)]

# Text placed in the world is drawn at the zoom of the camera.
func world_text(layer: CanvasItem, at: Vector2, s: String, sz: int, color: Color) -> void:
	var zoom := get_viewport().canvas_transform.get_scale().x
	layer.draw_string_outline(font, at, s, HORIZONTAL_ALIGNMENT_CENTER, 290, sz, 8, Look.INK, 3, 0, 0, zoom)
	layer.draw_string(font, at, s, HORIZONTAL_ALIGNMENT_CENTER, 290, sz, color, 3, 0, 0, zoom)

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
	if id >= SKILL_CENTERS.size() + 2:
		Look.ring(layer, center, r + 6)
		if is_domain_skill(id - 2):
			draw_seal(center, r, layer)
		else:
			ClassIcons.draw_advanced(g.class_id, layer, id - 2, center, r)
		return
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
	if id != 1 and ClassIcons.SHEETS.has(g.class_id):
		texture = ClassIcons.SHEETS[g.class_id]
		origin = ClassIcons.center(id - 1 if id >= 2 else 0)
		extent = ClassIcons.RADIUS
	elif id >= 2 and g.megumi:
		texture = g.megumi.ICONS
		origin = g.megumi.CENTERS[id - 2] / texture.get_size()
		extent = Vector2.ONE * 245 / texture.get_size()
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

const PORTRAIT: Array[Vector2] = [Vector2(16,12), Vector2(104,12), Vector2(115,77), Vector2(105,88), Vector2(28,88)]
const LIFE_BAR := Rect2(98, 14, 252, 23)
const ENERGY_BAR := Rect2(98, 40, 252, 23)
const NAME_BAR := Rect2(98, 66, 258, 22)

func _draw_vitals() -> void:
	Look.bar(_vitals, LIFE_BAR, float(g.life)/g.max_life, Look.HP)
	Look.bar(_vitals, ENERGY_BAR, g.energy/g.progress.max_energy, Look.CE)
	Look.bar(_vitals, NAME_BAR, 1.0, Look.GREEN)
	text(health_label(g.life, g.max_life), Vector2(227, 32), 18, Color.WHITE, 5, _vitals)
	text("%d/%d" % [g.energy,g.progress.max_energy], Vector2(227, 58), 18, Color.WHITE, 5, _vitals)
	var room := 214.0 / font.get_string_size(_identity, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
	text(_identity, Vector2(229, 83), mini(17, floori(17 * room)), Color.WHITE, 5, _vitals)
	var shape := PackedVector2Array(PORTRAIT)
	var colors := PackedColorArray()
	var uv := PackedVector2Array()
	var face: Texture2D = g.megumi.Motion.HEAD if g.megumi else ATLAS
	# The portrait fills one square cell of the atlas. Megumi's head has a sheet of its own and is shown whole.
	var cell := face.get_width() * (1.0 if g.megumi else 0.25)
	var span := 84.0 if g.megumi else 100.0
	if ClassIcons.SHEETS.has(g.class_id):
		face = ClassIcons.SHEETS[g.class_id]
		cell = face.get_width() / ClassIcons.GRID.x
		span = 108.0
	for point in shape:
		colors.append(Color("7a1f3d").lerp(Color("2a1030"), (point.y - 12) / 76.0))
		uv.append((Vector2.ONE * cell * 0.5 + (point - Vector2(64, 51)) * cell / span) / face.get_size())
	_vitals.draw_polygon(shape, colors)
	_vitals.draw_polygon(shape, PackedColorArray([Color.WHITE]), uv, face)
	Look.outline(_vitals, shape, Look.INK, 9.0)
	Look.outline(_vitals, shape, Look.CREAM, 5.5)
	Look.outline(_vitals, shape, Look.LIGHT, 1.5)
	Look.coin(self, _vitals, Vector2(25, 88), 17, str(g.level))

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
	draw_texture_rect(EXP_FRAME, frame, false)
	var track := Rect2(frame.position + EXP_TRACK.position, EXP_TRACK.size)
	var width := track.size.x * ratio
	if width > 0:
		var fill := Rect2(track.position, Vector2(width, track.size.y))
		draw_texture_rect_region(EXP_FILL, fill, Rect2(Vector2.ZERO, fill.size * 2))
	var note := "Cấp tối đa  ·  %d" % g.level if g.progress.at_level_cap else "EXP " + exp_percent(ratio)
	text(note, track.get_center() + Vector2(0, 5.5), 15, Color.WHITE, 5)

# The local game has no server. Only display the RTT of an active client connection.
func _server_ping_ms() -> int:
	var peer := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if peer == null or peer.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED or multiplayer.is_server():
		return -1
	var server := peer.get_peer(MultiplayerPeer.TARGET_PEER_SERVER)
	if server == null: return -1
	return roundi(server.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME))

func performance_rect() -> Rect2:
	return Rect2(12, size_ui().y - 40, 206, 31)

func _draw_performance() -> void:
	var now := Time.get_ticks_msec()
	if now >= _next_sample_ms:
		_next_sample_ms = now + 1000
		_fps = roundi(Engine.get_frames_per_second())
		_ping_ms = _server_ping_ms()
	var box := performance_rect()
	var at := box.position
	paper(box, Color("160e10d9"), 6, Color("966335cd"))
	draw_line(at + Vector2(114, 6), at + Vector2(114, 25), Color("b98751aa"))
	text("PING", at + Vector2(28, 21), 15, GOLD, 2)
	var latency := "%d ms" % _ping_ms if _ping_ms >= 0 else "—"
	var ping_color := IVORY if _ping_ms < 0 else _quality_color(_ping_ms <= 80, _ping_ms <= 150)
	text(latency, at + Vector2(80, 21), 16, ping_color, 2)
	text("FPS", at + Vector2(141, 21), 15, GOLD, 2)
	var fps_color := IVORY if _fps <= 0 else _quality_color(_fps >= 55, _fps >= 30)
	text(str(_fps) if _fps > 0 else "—", at + Vector2(180, 22), 18, fps_color, 2)

static func _quality_color(good: bool, fair: bool) -> Color:
	if good: return Color("85efab")
	return Color("ffd36c") if fair else Color("ff8575")

func bubble_position() -> Vector2:
	return g.GOJO-Vector2(0,g.GOJO_SIZE.y+116)

func show_bubble() -> bool:
	var x: float = (get_viewport().canvas_transform*g.GOJO).x/scale.x
	return x>245 and x<size_ui().x-365

func npc_name_position(resident: CampusGame.ZoneNpc) -> Vector2:
	var height := -resident.sprite.offset.y * resident.sprite.scale.y
	var above := resident.feet - Vector2(0, height + 17)
	if not visible or g.dialogue or resident.id == g.Npc.TEACHER:
		return above
	var camera := get_viewport().canvas_transform
	# Next to the edge of the screen the name slides inward, as long as its owner is in view.
	var zoom := camera.get_scale().x
	var half := font.get_string_size(resident.title, HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x * 0.5 + 18
	var left := -camera.origin.x / zoom
	var right := left + get_viewport_rect().size.x / zoom
	if above.x > left and above.x < right: above.x = clampf(above.x, left + half, right - half)
	var label := camera * Rect2(above - Vector2(145, 65), Vector2(290, 76))
	var bounds := Rect2(label.position / scale, label.size / scale)
	if shortcuts.covers(self, bounds) or bounds.intersects(minimap_frame()):
		return Vector2(above.x, resident.feet.y + 92)
	return above

func service_label(resident: CampusGame.ZoneNpc) -> String:
	if resident.id == g.Npc.COORDINATOR:
		var domain := g.progress.domain
		if domain.shards == domain.PRICE and domain.exchange_blocked(g.progress).is_empty():
			return "Đổi Lãnh địa"
		if g.level >= domain.MIN_LEVEL: return "Phó bản · Giải đấu"
	if resident.area == g.KAWASAKI and resident.id == g.Npc.NITTA:
		var q := g.progress.quests
		if q.ready(q.HUNT): return "Nhận thưởng"
		if q.accepted(q.HUNT) and not q.paid(q.HUNT): return resident.role + " · " + q.tally(q.HUNT)
	return resident.role

func draw_names(layer: Node2D) -> void:
	var player: Vector2 = g.hero.position-Vector2(0,209)
	var entities := []
	for id in g.npcs:
		if id == g.Npc.TEACHER and not show_bubble(): continue
		var resident := g.npcs[id]
		var name_at := npc_name_position(resident)
		if absf(player.y - name_at.y) < 56:
			var shift := maxf(0, 260 - absf(player.x - name_at.x)) * 0.5
			if player.x < name_at.x: shift = -shift
			player.x += shift
			name_at.x -= shift
		entities.append([name_at, resident.title])
		if not resident.role.is_empty():
			var tag := name_at - Vector2(145, 37)
			world_text(layer, tag, service_label(resident), 24, Color("ffd75e"))
	if not g.hero.vanished() and not g.revival.waiting:
		entities.append([player,g.player_name])
		var collection := g.progress.collection
		var title := collection.visible_item("collection_title")
		if title:
			var at := player - Vector2(145, 37)
			world_text(layer, at, title.name, 24, Color("ffd75e"))
	for entry in entities:
		var p: Vector2 = entry[0]-Vector2(145,0)
		world_text(layer, p, entry[1], 32, Color.WHITE)
	if g.map_index!=0 or g.dialogue or not show_bubble(): return
	var at: Vector2 = bubble_position()
	var box := StyleBoxFlat.new()
	box.bg_color = Color("fff5dcf5")
	box.border_color = COPPER
	box.set_border_width_all(2)
	box.set_corner_radius_all(16)
	layer.draw_style_box(box,Rect2(at-Vector2(155,48),Vector2(310,96)))
	layer.draw_colored_polygon([at+Vector2(-12,46),at+Vector2(12,46),at+Vector2(0,61)],box.bg_color)
	var lines := ["Vào sân", "luyện tập nào!"]
	if g.training == 3:
		var s = g.progress.story
		lines = ["Nhiệm vụ mới",s.current.title]
		if s.step == s.Step.REPORT: lines = ["Vất vả rồi!", "Đến nhận thưởng nhé."]
		elif s.step == s.Step.COMPLETE: lines = ["Hoàn thành", "mọi nhiệm vụ!"]
		if s.current.giver_area != 0 and s.step != s.Step.COMPLETE:
			lines = ["Đến gặp liên lạc", g.zones[s.current.giver_area].title]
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

const MINI_SIZE := Vector2(232, 141)
const MINI_TOP := 74.0
const MINI_FOOTER := 32.0

# Terrain and markers share the inner rectangle.
func minimap() -> Rect2:
	return Rect2(Vector2(size_ui().x - MINI_SIZE.x - 14, MINI_TOP), MINI_SIZE)

func minimap_frame() -> Rect2:
	var m := minimap()
	return m.grow_individual(4, 4, 4, MINI_FOOTER - (m.size.y if collapsed else 0.0))

func minimap_world_bounds() -> Rect2:
	if not is_visible_in_tree(): return Rect2()
	var to_world := get_viewport().canvas_transform.affine_inverse() * get_global_transform_with_canvas()
	return to_world * minimap_frame().grow(6.0)

func minimap_toggle() -> Rect2:
	var frame := minimap_frame()
	return Rect2(frame.end.x - 32, frame.position.y + 5, 27, 26)

func area_badge() -> Rect2:
	var frame := minimap_frame()
	return Rect2(frame.position.x + 4, frame.end.y - 31, 62, 27)

func place_tab() -> Rect2:
	var badge := area_badge()
	var right := minimap_toggle().position.x if collapsed else minimap_frame().end.x
	return Rect2(badge.end.x + 4, badge.position.y, right - 4 - badge.end.x - 4, badge.size.y)

func farm_hint() -> Rect2:
	var box := minimap_frame()
	return Rect2(Vector2(box.position.x, box.end.y + 5), Vector2(box.size.x, 35))

func draw_minimap() -> void:
	var m := minimap()
	var mouse := get_local_mouse_position()
	paper(minimap_frame(), Look.CREAM, 6, Look.INK)
	if not collapsed:
		g.draw_ground(self, m)
		draw_rect(m, Color("12172b1c"))
		draw_rect(m.grow(0.5), Look.INK, false, 1.5)
		atlas.local_marks(self, m, true)
		text("X %d  Y %d" % [g.hero.position.x, g.hero.position.y], Vector2(m.end.x - 50, m.end.y - 7), 14, Color.WHITE, 5)
	var badge := area_badge()
	Look.tab(self, badge, badge.has_point(mouse))
	var badge_title := "Boss" if g.zone.is_side_area else "Khu %d" % (g.map_index + 1)
	if g.dungeons.hunt: badge_title = "Thi"
	elif g.dungeons.active: badge_title = "Giải" if g.dungeons.tournament else "PB"
	text(badge_title, badge.get_center() + Vector2(0, 6), 17, Look.INK, 0)
	var place := place_tab()
	Look.tab(self, place, place.has_point(mouse))
	Look.glyph(self, Look.Glyph.PIN, place.position + Vector2(14, 13), 19)
	var room := place.size.x - 30
	if not collapsed:
		room -= 24
		Look.key(self, self, Vector2(place.end.x - 14, place.get_center().y), "M")
	var title: String = g.zone.title
	if g.map_index == g.Story.JOGO and g.trial.domain >= 1: title = "Cái Quan Thiết Vi Sơn"
	shop.centered(title, Rect2(place.position + Vector2(24, 0), Vector2(room, place.size.y)), 17, Look.INK)
	var toggle := minimap_toggle()
	Look.tab(self, toggle, toggle.has_point(mouse))
	Look.arrow(self, toggle.get_center(), 11, not collapsed)
	if atlas.regions.needs_hint(g):
		var hint := farm_hint()
		paper(hint, Color("531d14ed"), 8, GOLD)
		shop.centered("Không có EXP  ·  Gợi ý bãi săn", hint, 17, GOLD)

const BUTTON_RADIUS := 29.0
const AUTO_SIZE := Vector2.ONE * BUTTON_RADIUS * 2

func target_center() -> Vector2:
	return auto_center() + Vector2(74, 0)

func over_target(p: Vector2) -> bool:
	return p.distance_to(target_center()) <= BUTTON_RADIUS + 2

func draw_target_button() -> void:
	var at := target_center()
	Look.disc(skill_art, at, BUTTON_RADIUS, target_hover or target_locked)
	Look.glyph(skill_art, Look.Glyph.CYCLE, at, 44)
	if target_locked:
		skill_art.draw_circle(at, 5.5, Look.INK, true, -1, true)
		skill_art.draw_circle(at, 4, Color("ff5946"), true, -1, true)
	Look.key(self, skill_art, at + Vector2(20, -22), "Tab")

func auto_center() -> Vector2:
	return size_ui() - Vector2(135, 435)

func has_domain() -> bool:
	return g.megumi != null and learned_skill(SkillBar.DOMAIN_SLOT)

func show_domain_info() -> void:
	if not lessons.open: lessons.toggle()
	lessons.selected = SkillBar.DOMAIN_SLOT

func domain_origin() -> String:
	match g.class_id:
		CampusGame.Classes.YUJI: return "tên do game đặt"
		CampusGame.Classes.PANDA, CampusGame.Classes.NOBARA: return "thiết kế riêng của game"
	return ""

func domain_caption() -> String:
	var title := g.progress.domain.title(g.progress)
	var origin := domain_origin()
	return title if origin.is_empty() else "%s (%s)" % [title, origin]

# Megumi's hands are at the center of the last frame of his existing sheet.
func draw_seal(at: Vector2, radius: float, layer: CanvasItem = self) -> void:
	var sheet: Texture2D = SkillBar.Farm.ICONS if g.megumi else DOMAIN_ICONS[g.class_id]
	var points := PackedVector2Array()
	var uv := PackedVector2Array()
	for i in 40:
		var v := Vector2.from_angle(TAU * i / 40)
		points.append(at + v * radius)
		uv.append((Vector2(1264, 766) + v * 74) / sheet.get_size() if g.megumi else (Vector2.ONE + v) * 0.5)
	layer.draw_polygon(points, PackedColorArray([Color.WHITE]), uv, sheet)
	layer.draw_arc(at, radius, 0, TAU, 40, Color("7bfadd"), 2, true)

func _effect_seconds(state: SkillBar.State) -> float:
	if state.id == "black_flash": return g.combat.black_flash_crit_left
	return state.active_left

func _draw_skill_cooldown(state: SkillBar.State, at: Vector2, radius: float) -> void:
	if state.id == SkillBar.DOMAIN_ID and state.is_sealing:
		draw_circle(at, radius, Color("10242bd9"))
		text("Kết ấn", at + Vector2(0, 6), 16, JADE, 3)
		return
	if state.cooldown_left <= 0.0: return
	# The recovery clock is reserved as soon as the aura starts charging.
	if state.id == g.combat.boost_skill and (g.hero.action == g.hero.BOOST or (g.arts and g.arts.action == g.arts.BOOST)):
		return
	draw_circle(at, radius - 2, Color("10091ab0"))
	var left := ceili(state.cooldown_left)
	text("%d s" % left if state.id == "domain" else str(left), at + Vector2(0, 6), 18, IVORY, 3)

func _draw_skill_tip(state: SkillBar.State) -> void:
	var title := state.title
	if state.id == SkillBar.DOMAIN_ID: title = "Lãnh địa  ·  " + domain_caption()
	var rank := g.progress.lessons.level_for(state.id)
	if rank > 0: title += "  ·  Cấp %d" % rank
	if state.energy_cost > 0: title += "  ·  %d CE" % state.energy_cost
	var tip := Rect2(auto_center() - Vector2(482, 25), Vector2(440, 25))
	shop.centered(title, tip, 18, IVORY)
	tip.position.y += 23
	var left := _effect_seconds(state)
	if left > 0.0:
		shop.centered("Đang duy trì  ·  %d giây" % ceili(left), tip, 17, JADE)
	elif not state.blocked_reason.is_empty():
		shop.centered(state.blocked_reason, tip, 17, GOLD)

func over_auto(p: Vector2) -> bool:
	return p.distance_to(auto_center()) <= BUTTON_RADIUS + 2

func draw_auto() -> void:
	var center := auto_center()
	var active: bool = g.auto_enabled
	var hover := over_auto(get_local_mouse_position())
	if active:
		draw_circle(center, BUTTON_RADIUS + 5, Color("8dffbc90"), true, -1, true)
		Look.ring(self, center, BUTTON_RADIUS, Color("0c6b45"))
	else:
		Look.disc(self, center, BUTTON_RADIUS, hover)
	Look.glyph(self, Look.Glyph.FIST, center - Vector2(0, 6), 36)
	text("AUTO", center + Vector2(0, 21), 16, Look.LIGHT, 6)
	Look.key(self, self, center + Vector2(21, -21), "Q")
	if hover:
		var note := "Q  ·  Tắt tự đánh" if active else "Q  ·  Bật tự đánh"
		if active and g.auto_target<0:
			note = ("Chờ quái hồi sinh" if g.map_index!=0 else "Chờ người rơm hồi phục") + "  ·  Q để tắt"
		text(note, center - Vector2(30, 44), 18)

func buff_rect(index := 0) -> Rect2:
	return Rect2(122 + 48 * index, NAME_BAR.end.y + 9, 44, 62)

func _draw_buff_tip(title: String, detail: String, origin := "") -> void:
	var y := buff_rect().end.y + 19.0 if g.dungeons.active else buff_rect().position.y
	var tip := Rect2(NAME_BAR.end.x + 16, y, 224, 62 if origin.is_empty() else 82)
	paper(tip, Color("321c26f5"), 8)
	text(title, tip.position + Vector2(tip.size.x / 2, 24), 18, GOLD, 0)
	if not origin.is_empty(): text(origin, tip.get_center() + Vector2(0, 5), 16, IVORY, 0)
	text(detail, tip.end - Vector2(tip.size.x / 2, 13), 17, IVORY, 0)

func _draw_item_buff(mouse: Vector2) -> int:
	var tools := g.progress.tools
	var timer := tools.countdown()
	if timer.is_empty(): return 0
	var box := buff_rect()
	var at := box.get_center() - Vector2(0, 9)
	paper(Rect2(at - Vector2.ONE * 20, Vector2.ONE * 40), Look.DISC, 5, Look.CREAM)
	shop.Art.item(self, tools.active, at, 36)
	text(timer, at + Vector2(0, 34), 17, Color.WHITE, 5)
	if not g.dialogue and not atlas.visible and box.has_point(mouse):
		_draw_buff_tip(tools.CATALOG[tools.active].name, tools.effect(tools.active))
	return 1

func _draw_skill_buff(index: int, id: int, title: String, left: float, mouse: Vector2, domain := false, cooling := false) -> void:
	var box := buff_rect(index)
	var at := box.get_center() - Vector2(0, 9)
	if domain:
		draw_seal(at, 18)
		if cooling: draw_circle(at, 17, Color("10091a88"))
	else:
		icon(id + 2, at, 14)
	text("%d s" % ceili(left), at + Vector2(0, 34), 17, GOLD if cooling else JADE, 5)
	if not g.dialogue and not atlas.visible and box.has_point(mouse):
		var status := "Đang hồi" if cooling else "Đang duy trì"
		_draw_buff_tip(title, "%s  ·  %d giây" % [status, ceili(left)], domain_origin() if domain else "")

func click(p: Vector2) -> bool:
	if forge.open:
		forge.click(p)
		return true
	if lessons.open:
		lessons.click(p)
		return true
	if g.dungeons.active and dungeons.exit_button(self).has_point(p):
		dungeons.request_exit(g)
		return true
	if not g.dialogue and not g.shop_open and shortcuts.click(self, p):
		return true
	if g.dialogue:
		if p.distance_to(close_at())<34: g.dialogue = false
		elif station.covers(g): station.click(self, p)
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
	if atlas.regions.needs_hint(g) and farm_hint().has_point(p):
		atlas.regions.suggest(atlas)
		return true
	if minimap_frame().has_point(p):
		if minimap_toggle().has_point(p): collapsed = not collapsed
		else: atlas.open_map(false)
		return true
	if quest_panel.click(self,p): return true
	for i in Bindings.SKILL_SLOTS + 1:
		if over_skill(i,p):
			g.use_bound_skill(i)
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
	var at := target_frame().position
	var bar := Rect2(at + Vector2(50, 8), Vector2(282, 25))
	Look.strip(self, Rect2(at + Vector2(44, 37), Vector2(292, 28)), Color("1c0d0ac8"), 0, 110)
	Look.bar(self, bar, float(enemy.hp) / enemy.max_hp, Look.BOSS if enemy.boss else Look.HP)
	if g.map_index == g.Story.JOGO and enemy.boss:
		var mark := bar.position + Vector2(bar.size.x * g.trial.DOMAIN_AT, 0)
		draw_line(mark, mark + Vector2(0, bar.size.y), Look.LIGHT, 2)
	text(health_label(enemy.hp, enemy.max_hp), bar.get_center() + Vector2(8, 7), 18, Color.WHITE, 5)
	text(enemy.title, at + Vector2(178, 58), 19, Color("ffd75e") if enemy.boss else Color.WHITE, 5)
	var center := at + Vector2(36, 38)
	Look.ring(self, center, 34, Color("5d1826") if enemy.boss else Color("5b4330"))
	var size := enemy.portrait.get_size()
	size *= 50.0 / maxf(size.x, size.y)
	draw_texture_rect(enemy.portrait, Rect2(center - size * 0.5, size), false)
	Look.coin(self, self, at + Vector2(9, 64), 14, str(enemy.level))

func draw_trial(mid: float, has_frame: bool) -> void:
	var trial = g.trial
	var top := 122 if has_frame else 30
	if not trial.casts.is_empty():
		var cast = trial.casts[0]
		text(trial.CASTS[cast.name],Vector2(mid,top),20,IVORY,6)
		draw_rect(Rect2(mid-110,top+8,220,4),INK)
		draw_rect(Rect2(mid-110,top+8,220*minf(1,cast.age/cast.wind),4),GOLD)

func draw_nearby_npc(mid: float) -> void:
	for id in g.npcs:
		var teacher := id == g.Npc.TEACHER
		var near := g.near_teacher() if teacher else g.in_npc_range(id)
		if not (g.approaching and g.npc_target == id) and not near: continue
		var resident := g.npcs[id]
		if teacher and not g.gojo_gone:
			var at := target_frame().position
			var bar := Rect2(at + Vector2(50, 8), Vector2(282, 25))
			Look.strip(self, Rect2(at + Vector2(44, 37), Vector2(292, 28)), Color("1c0d0ac8"), 0, 110)
			Look.bar(self, bar, 1.0, Look.GREEN)
			text("100/100", bar.get_center() + Vector2(8, 7), 18, Color.WHITE, 5)
			text(resident.title, at + Vector2(178, 58), 19, Color.WHITE, 5)
			icon(1, at + Vector2(36, 38), 29)
			Look.coin(self, self, at + Vector2(9, 64), 14, "100")
			return
		Look.strip(self, Rect2(mid - 210, 22, 420, 36), Color("1c0d0ac8"), 90, 90, Color("e6b25c"))
		text(resident.title + "   ·   " + service_label(resident), Vector2(mid, 47), 20, Color("ffd75e"), 5)
		return

func draw_skill_art() -> void:
	var hub := skill_center(0)
	for i in range(1, Bindings.SKILL_SLOTS):
		if i == INNER_SLOTS: continue
		var radius := ARC_RADIUS if i < INNER_SLOTS else OUTER_RADIUS
		var start := (skill_center(i) - hub).angle()
		var step := deg_to_rad(ARC_STEP if i < INNER_SLOTS else OUTER_STEP)
		skill_art.draw_arc(hub, radius, start - step, start, 18, INK, 5, true)
		skill_art.draw_arc(hub, radius, start - step, start, 18, GOLD, 2, true)
		var joint := hub + Vector2.from_angle(start - step * 0.5) * radius
		skill_art.draw_circle(joint, 6, INK)
		skill_art.draw_circle(joint, 3.5, GOLD)
	for i in Bindings.SKILL_SLOTS + 1:
		var id := bound_skill(i)
		if id == SkillBar.DOMAIN_SLOT and _shared_id == SkillBar.DOMAIN_ID:
			Look.ring(skill_art, skill_center(i), skill_radius(i) + 6)
			draw_seal(skill_center(i), skill_radius(i), skill_art)
		else:
			icon(id + 2, skill_center(i), skill_radius(i), false, skill_art)
		var rect := key_rect(i)
		paper(rect,Color("321820"),10,GOLD,skill_art)
		var key: String = "Space" if i == 0 else g.bindings.label(i - 1)
		text(key,rect.get_center()+Vector2(0,6),16,GOLD,0,skill_art)
	if target_visible:
		draw_target_button()
		shortcuts.draw_icons(self, _shortcut_hover)

func _draw() -> void:
	var sz := size_ui()
	var has_story_scene := g.director.scene != g.director.Scene.NONE
	var has_panel := has_browsing_panel()
	skill_art.visible = not (g.revival.waiting or has_panel)
	_vitals.visible = skill_art.visible
	_growth_layer.visible = skill_art.visible
	if g.revival.waiting:
		revival_panel.draw(self)
		return
	if has_story_scene and (has_panel or g.dialogue):
		g.director.draw(self)
		return
	if options.open:
		options.draw(self)
		return
	if handbook.open:
		handbook.draw()
		return
	if activities.open:
		activities.draw()
		return
	var show_target := not g.dialogue
	var over := show_target and over_target(get_local_mouse_position())
	var locked := g.selected_target >= 0
	var shortcut := shortcuts.hovered(self, get_local_mouse_position()) if show_target else -1
	var shared_id := g.skills.state(SkillBar.DOMAIN_SLOT).id
	if _shared_id != shared_id or skill_layout != sz or target_hover != over or target_locked != locked or target_visible != show_target or shortcut != _shortcut_hover:
		_shared_id = shared_id
		_shortcut_hover = shortcut
		target_hover = over
		target_locked = locked
		target_visible = show_target
		skill_layout = sz
		skill_art.queue_redraw()
	if dungeons.visible:
		dungeons.draw(self)
		return
	if binding_panel.open:
		binding_panel.draw()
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
	var identity := "%s  ·  %s" % [g.player_name, g.progress.gear.CLASSES[g.progress.gear.class_id]]
	var vitals := [g.life, g.max_life, int(g.energy * 4), g.progress.max_energy, g.level, identity, scale]
	if vitals != _last_vitals:
		_last_vitals = vitals
		_identity = identity
		_vitals.queue_redraw()
	preload("res://world/map/region_art.gd").draw_objectives(self)
	draw_exp_bar()
	_draw_performance()
	if g.save_failed:
		text("Chưa lưu được tiến độ",Vector2(mid,145),19,SCARLET)
	quest_panel.draw(self)
	var enemy := framed_target()
	if enemy: draw_enemy(enemy)
	if g.dungeons.active:
		dungeons.draw_run(self)
	elif g.map_index == g.Story.JOGO and not g.director.passing:
		draw_trial(mid, enemy != null)
	elif enemy == null and not g.npcs.is_empty():
		draw_nearby_npc(mid)
	draw_minimap()
	draw_auto()
	var mouse := get_local_mouse_position()
	var effect_count := _draw_item_buff(mouse)
	var hover: SkillBar.State
	for slot in Bindings.SKILL_SLOTS + 1:
		var id := bound_skill(slot)
		var state := g.skills.state(id)
		var p := skill_center(slot)
		var r := skill_radius(slot)
		if over_skill(slot, mouse): hover = state
		# The Lãnh địa timer follows its seal even when the last skill has the key.
		if id == SkillBar.DOMAIN_SLOT and state.id != SkillBar.DOMAIN_ID and not state.is_sealing:
			var other := state.domain_left if state.domain_left > 0.0 else state.domain_cooldown
			if other > 0.0:
				_draw_skill_buff(effect_count, id, g.progress.domain.title(g.progress), other, mouse, true, state.domain_left <= 0.0)
				effect_count += 1
		if not state.is_learned:
			draw_locked_skill(state, p, r)
			continue
		var left := _effect_seconds(state)
		if left > 0.0:
			_draw_skill_buff(effect_count, id, state.title, left, mouse, state.id == SkillBar.DOMAIN_ID)
			effect_count += 1
		else:
			_draw_skill_cooldown(state, p, r)
	if hover and not g.dialogue: _draw_skill_tip(hover)
	if not g.dialogue:
		if target_hover:
			text("Đổi mục tiêu", target_center() - Vector2(12, 44), 18)
		shortcuts.draw_counts(self, _shortcut_hover)
		if has_story_scene:
			g.director.draw(self)
		else:
			shop.draw_notification()
		return
	draw_rect(Rect2(Vector2.ZERO,sz),Color("0f081ab0"))
	var start := Vector2(mid-502,sz.y-223)
	paper(Rect2(start,Vector2(766,173)),Color("24140ff2"),8,Look.TAN)
	if station.covers(g):
		station.draw(self, start)
	elif g.speaker == g.Npc.VENDOR:
		draw_vendor_choices(start)
	else:
		draw_teacher_choices(start)
	Look.cross(self, close_at(), get_local_mouse_position().distance_to(close_at()) < 34)
	if shop.remaining > 0:
		text(shop.message,Vector2(mid,sz.y-272),18,GOLD)

# Golden name plate on the top edge of the dialogue box.
func dialog_title(title: String, start: Vector2) -> void:
	var width := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
	var plate := Look.slant(Rect2(start + Vector2(0, -2), Vector2(width + 176, 40)), -26)
	plate = PackedVector2Array([plate[0], plate[1] - Vector2(26, 0), plate[2] - Vector2(26, 0), plate[3]])
	draw_polygon(plate, PackedColorArray([Color("ffe08c"), Color("ffe08c"), Color("d9942f"), Color("d9942f")]))
	Look.outline(self, plate, Look.INK, 3.0)
	text(title, start + Vector2(118 + width * 0.5, 27), 24, Color.WHITE, 6)

func draw_vendor_choices(start: Vector2) -> void:
	dialog_title(g.npcs[g.Npc.VENDOR].title, start)
	shop.draw_maki(start+Vector2(9,82),182.0)
	text("Cần tiếp tế hay muốn đổi ấn chú cụ?",start+Vector2(393,95),23)
	text("Đứng gần điểm tiếp tế và mở Túi đồ để bán vật phẩm.",start+Vector2(393,134),20,IVORY)
	for i in shop.available_services():
		shop.button(service_button(i),shop.SERVICE_LABELS[i],i == shop.Service.BUY)

func draw_teacher_choices(start: Vector2) -> void:
	var teacher := g.npcs[g.Npc.TEACHER]
	dialog_title(teacher.title, start)
	if not g.gojo_gone:
		icon(1,start+Vector2(9,89),91)
	else:
		var art := teacher.sprite.texture
		var size := art.get_size() * (114.0 / art.get_height())
		draw_texture_rect(art, Rect2(start + Vector2(76, 109) - size * 0.5, size), false)
	var label := "Bắt đầu tập   ›" if g.training == 0 else "Tiếp tục tập   ›"
	if g.training == 3:
		var s = g.progress.story
		var lines: PackedStringArray = s.teacher_lines()
		label = s.action() + "   ›"
		shop.centered(lines[0], Rect2(start + Vector2(130,68),Vector2(594,40)),22, Color.WHITE)
		shop.centered(lines[1], Rect2(start + Vector2(130,107),Vector2(594,40)),20,IVORY)
		if g.progress.forest_complete:
			var q = g.progress.quests
			var caption := "Phụ  ·  Nhận việc ở đền"
			if q.ready(q.MAIN): caption = "Phụ  ·  Nhận thưởng"
			elif q.accepted(q.MAIN): caption = "Phụ  ·  Đến Đền hoang"
			shop.button(shrine_button(),caption)
	else:
		var id: StringName = g.progress.tutorial.skills[maxi(g.training - 1, 0)]
		var slot := g.combat.profile.skill_slots.find(id)
		var title := skill_caption(slot)
		var instruction := "Học %s [%s] rồi dùng lên người rơm." % [title, g.bindings.skill_label(slot)]
		text("Tốt lắm! Tiếp tục nào." if g.training == 2 else "Luyện tập với dãy người rơm dưới sân nhé.",start+Vector2(393,95),23)
		text(instruction,start+Vector2(393,134),21,IVORY)
	var btn := choice()
	shop.button(lessons.entry(),"Học kỹ năng")
	shop.button(btn,label,true)
