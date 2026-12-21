extends Node2D

const ATLAS := preload("res://world/campus_icons.png")
const INK := Color("4b2824")
const COPPER := Color("835037")
const GOLD := Color("edbf70")
const IVORY := Color("fff3ce")
const SCARLET := Color("ff263c")
const SKILLS := ["Đấm","Ảnh Trảm","Kính Đình Quyền","Hắc Thiểm","Chú lực"]
const FIST := preload("res://world/basic_fist.png")
const KEYS := ["Space","1","2","3","4"]
const ATTACK_INSET := Vector2(138,138)
const ARC_RADIUS := 162.0
const ARC_START := -67.5
const ARC_STEP := 45.0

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

@onready var g = get_parent().get_parent()
var atlas := preload("res://world/campus_map.gd").new()
var collapsed := false
var expanded := false
var font := FontVariation.new()

func _ready() -> void:
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var palette := ShaderMaterial.new()
	palette.shader = preload("res://world/skill_palette.gdshader")
	material = palette
	var base := SystemFont.new()
	base.font_names = PackedStringArray(["Tahoma","Segoe UI","Arial","DejaVu Sans"])
	base.font_weight = 700
	font.base_font = base
	font.variation_transform = Transform2D(Vector2(0.87,0),Vector2(0,1),Vector2.ZERO)
	font.spacing_glyph = -1
	add_child(atlas)

func size_ui() -> Vector2:
	return get_viewport_rect().size/scale

func text(s: String,p: Vector2,sz:=19,color:=Color("fff9e9"),outline:=4) -> void:
	p.x -= font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x*0.5
	if outline: draw_string_outline(font,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,outline,INK)
	draw_string(font,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,color)

func paper(rect: Rect2,fill: Color,radius:=8,edge:=GOLD) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(2)
	style.set_corner_radius_all(radius)
	style.shadow_size = 3
	style.shadow_color = Color("180e18aa")
	draw_style_box(style,rect)

func icon(id: int,center: Vector2,r: float) -> void:
	if id!=0:
		draw_circle(center,r+7,INK)
		draw_circle(center,r+5,GOLD)
		draw_circle(center,r+2,COPPER)
	var pts := PackedVector2Array()
	var uv := PackedVector2Array()
	var sides := 4 if id==0 else 48
	if id==0:
		for i in 3:
			var d := r+12-i*4
			draw_colored_polygon([center+Vector2.LEFT*d,center+Vector2.UP*d,center+Vector2.RIGHT*d,center+Vector2.DOWN*d],[INK,GOLD,COPPER][i])
	for i in sides:
		var v := Vector2.from_angle(i*TAU/sides)
		pts.append(center+v*r)
		uv.append((Vector2(id%4,floori(id/4.0))+Vector2(0.5,0.5)+v*0.48)/Vector2(4,2))
	if id in [4,5,6]:
		for j in uv.size(): uv[j].x += 2.0
	if id==2:
		draw_circle(center,r,Color("331e23"))
		draw_texture_rect(FIST,Rect2(center-Vector2(48,51),Vector2(98,98)),false)
	elif id==3:
		draw_circle(center,r,Color("12030b"))
		for angle in [-0.72,0.72]:
			var axis := Vector2.from_angle(angle)*34
			var side := axis.orthogonal()
			draw_colored_polygon([center-axis,center-side*0.25,center+axis,center+side*0.11],SCARLET)
			draw_line(center-axis*0.78,center+axis*0.88,Color("ffb298"),2,true)
			draw_line(center-axis*0.65-side*0.25,center+axis*0.36-side*0.35,SCARLET,2,true)
		draw_circle(center,4,IVORY)
	else:
		draw_polygon(pts,PackedColorArray([Color.WHITE]),uv,ATLAS)
	if id==0:
		for side in [-1,1]:
			var tip := center+Vector2(42*side,-21)
			draw_circle(tip,6,INK)
			draw_circle(tip,4,GOLD)
		pts.append(pts[0])
		draw_polyline(pts,IVORY,2,true)
		return
	draw_arc(center,r,0,TAU,48,INK,2,true)
	draw_arc(center,r+4,PI,1.72*PI,32,IVORY,2,true)

func gauge(p: Vector2,w: float,c: Color,amount: float,caption: String) -> void:
	for i in 4:
		var a := p+Vector2(0,2*i)
		var end := w-2*i if i<3 else (w-6)*amount
		var h := 32-i*4
		var col: Color = [INK,GOLD,Color("422b2b"),c][i]
		if end>0:
			draw_colored_polygon([a,a+Vector2(end,0),a+Vector2(maxf(0,end-13),h),a+Vector2(0,h)],col)
	for j in range(52,int((w-6)*amount)-16,10):
		draw_arc(p+Vector2(j,16),12,-0.93,0.93,8,Color("ffffff40"),1.5,true)
	draw_line(p+Vector2(0,8),p+Vector2((w-10)*amount,8),Color("ffffff65"),3)
	text(caption,p+Vector2(w*0.53,22),17)

func bubble_position() -> Vector2:
	return g.GOJO-Vector2(0,g.GOJO_SIZE.y+116)

func show_bubble() -> bool:
	var x: float = (get_viewport().canvas_transform*g.GOJO).x/scale.x
	return x>245 and x<size_ui().x-365

func draw_names(layer: Node2D) -> void:
	var player: Vector2 = g.hero.position-Vector2(0,209)
	var teacher: Vector2 = g.GOJO-Vector2(0,g.GOJO_SIZE.y+17)
	var show_teacher: bool = g.map_index==0 and show_bubble()
	if show_teacher and absf(player.y-teacher.y)<44:
		var gap := maxf(0,203-absf(player.x-teacher.x))
		var shift := gap*0.5*(1 if player.x>=teacher.x else -1)
		player.x += shift
		teacher.x -= shift
	var entities := []
	if not g.hero.vanished(): entities.append([player,"Yuji Itadori"])
	if show_teacher: entities.append([teacher,"Gojo Satoru"])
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
	layer.draw_string(font,at+Vector2(-150,-5),"Yuji, sẵn sàng",HORIZONTAL_ALIGNMENT_CENTER,300,26,INK)
	layer.draw_string(font,at+Vector2(-150,28),"tập luyện chưa?",HORIZONTAL_ALIGNMENT_CENTER,300,26,INK)
	layer.draw_circle(at+Vector2(-145,-40),29,INK)
	layer.draw_string(font,at+Vector2(-173,-26),"?",HORIZONTAL_ALIGNMENT_CENTER,56,40,GOLD)

func choice() -> Rect2:
	var sz := size_ui()
	return Rect2(sz.x/2+295,sz.y-109,281,58)

func close_at() -> Vector2:
	return Vector2(size_ui().x/2+242,size_ui().y-221)

func minimap() -> Rect2:
	return Rect2(size_ui().x-256,49,231,94)

const AUTO_RADIUS := 23.0

func auto_center() -> Vector2:
	return skill_center(1)-Vector2(0,84)

func over_auto(p: Vector2) -> bool:
	return p.distance_to(auto_center())<=AUTO_RADIUS+3

func draw_auto() -> void:
	var center := auto_center()
	var active: bool = g.auto_enabled
	var hover := over_auto(get_local_mouse_position())
	var rim := Color("8dffbc") if active else GOLD
	draw_circle(center,AUTO_RADIUS+3,INK,true,-1,true)
	draw_circle(center,AUTO_RADIUS,Color("106448") if active else Color("392027"),true,-1,true)
	draw_arc(center,AUTO_RADIUS,0,TAU,48,IVORY if hover else rim,2.5,true)
	if active:
		for side in 2:
			var angle: float = g.clock*2.5+side*PI
			draw_arc(center,AUTO_RADIUS-5,angle,angle+1.6,16,rim,2,true)
	text("Q",center+Vector2(0,7),22,IVORY if active else GOLD,2)
	if hover:
		var note := "Tự đánh: Bật" if active else "Tự đánh: Tắt"
		if active and g.auto_target<0:
			note = "Chờ quái hồi sinh" if g.map_index==1 else "Chờ trụ hồi phục"
		text(note,center-Vector2(42,36),17)

func click(p: Vector2) -> bool:
	if g.dialogue:
		if p.distance_to(close_at())<34: g.dialogue = false
		elif choice().has_point(p): g.choose_training()
		g.get_node("Overlay").queue_redraw()
		return true
	if over_auto(p):
		g.toggle_auto()
		return true
	var m := minimap()
	if m.grow_individual(3,34,3,23 if not collapsed else -m.size.y).has_point(p):
		if p.x<m.position.x+35 and p.y<m.position.y: collapsed = not collapsed
		elif p.y<m.position.y or p.y>m.end.y: atlas.open_map()
		else: atlas.walk((p-m.position)/m.size*g.MAP_SIZE)
		return true
	if p.distance_to(Vector2(58,182))<40:
		expanded = not expanded
		return true
	for i in 5:
		if over_skill(i,p):
			g.cast(i)
			return true
	return false

func _draw() -> void:
	var sz := size_ui()
	var mid := sz.x/2
	gauge(Vector2(69,41),255,Color("c0e335"),float(g.life)/g.max_life,"%d / %d" % [g.life,g.max_life])
	gauge(Vector2(69,71),239,Color("28dbdc"),g.energy/100,"%d / 100" % g.energy)
	icon(0,Vector2(68,67),48)
	text("Lv.%d" % g.level,Vector2(68,133),19,GOLD)
	text("Yuji Itadori",Vector2(195,32),20,IVORY)
	icon(7,Vector2(58,182),26)
	if expanded:
		paper(Rect2(99,147,345,102),Color("40242aed"))
		text("Bài tập của Gojo",Vector2(271,181),20,GOLD)
		var goals := ["Gặp thầy ở Cao chuyên Tokyo","Dùng Ảnh Trảm [1] tới cọc","Đánh trúng cọc [3]","Đã hoàn thành bài tập"]
		var objective: String = goals[g.training]
		if g.map_index==1:
			objective = "Nguyền hồn còn lại: %d" % g.live_targets().size()
		text(objective,Vector2(271,222),19)
	if g.approaching or g.dialogue or g.near_teacher():
		gauge(Vector2(mid-82,44),224,Color("98c64a"),1,"100 / 100")
		icon(1,Vector2(mid-94,61),35)
		text("Lv.100",Vector2(mid-94,110),16,GOLD)
		text("Gojo Satoru",Vector2(mid+31,96),19,IVORY)
	var m := minimap()
	var bar := Rect2(m.position-Vector2(2,33),Vector2(m.size.x+4,35))
	if not collapsed:
		paper(m.grow_individual(3,5,3,18),INK,7)
		g.draw_ground(self,m)
		atlas.local_marks(self,m,true)
		paper(Rect2(m.position.x-8,m.end.y-11,83,31),Color("611827"),10)
		text("Khu %d" % (g.map_index+1),m.position+Vector2(32,111),16)
		text("X: %d  Y: %d" % [g.hero.position.x,g.hero.position.y],m.position+Vector2(151,110),16)
	paper(bar,Color("482023"),9)
	text(atlas.NAMES[g.map_index],bar.get_center()+Vector2(0,6),17)
	text("M",bar.end-Vector2(19,11),15,GOLD)
	for i in 2:
		var v := Vector2(0,6 if collapsed else -6)
		var a := bar.position+Vector2(19,14+i*7)
		draw_polyline([a-Vector2(9,0),a+v,a+Vector2(9,0)],GOLD,4,true)
	draw_auto()
	var mouse := get_local_mouse_position()
	var hover := -1
	# Link the four equal sectors behind the medallions.
	var hub := skill_center(0)
	for i in range(1,4):
		var a := deg_to_rad(ARC_START-i*ARC_STEP)
		var b := a+deg_to_rad(ARC_STEP)
		draw_arc(hub,ARC_RADIUS,a,b,18,INK,5,true)
		draw_arc(hub,ARC_RADIUS,a,b,18,GOLD,2,true)
		var joint := hub+Vector2.from_angle((a+b)*0.5)*ARC_RADIUS
		draw_circle(joint,6,INK)
		draw_circle(joint,3.5,GOLD)
	for i in 5:
		var p := skill_center(i)
		var r := skill_radius(i)
		icon(i+2,p,r)
		if over_skill(i,mouse): hover = i
		if i>0 and g.hero.arts.action==i+2:
			var remaining: float = 1.0-g.hero.arts.elapsed/g.hero.arts.TIMES[i+2]
			draw_arc(p,r+9,-PI/2,TAU*remaining-PI/2,48,IVORY,4,true)
		elif i==4 and g.hero.buff>0:
			draw_arc(p,r+9,-PI/2,TAU*g.hero.buff/60-PI/2,48,SCARLET,4,true)
		var rect := key_rect(i)
		paper(rect,Color("321820"),10)
		text(KEYS[i],rect.get_center()+Vector2(0,6),16,GOLD,0)
	if hover>=0 and not g.dialogue:
		var tip := hub-Vector2(135,ARC_RADIUS+72)
		tip.x = minf(tip.x,sz.x-96)
		text(SKILLS[hover],tip,18)
	if not g.dialogue: return
	draw_rect(Rect2(Vector2.ZERO,sz),Color("0f081ab0"))
	var start := Vector2(mid-502,sz.y-223)
	paper(Rect2(start,Vector2(766,173)),Color("663928f5"),10)
	paper(Rect2(start,Vector2(766,47)),Color("482223"),7)
	text("Gojo Satoru",start+Vector2(177,32),24,GOLD)
	icon(1,start+Vector2(9,89),91)
	text("Có nguyền hồn xuất hiện ở Rừng trúc." if g.training==3 else "Yuji, luyện tập với sáu cọc trên sân nhé.",start+Vector2(393,95),23)
	text("Hạ Quỷ Sừng Đỏ và bảo vệ lối vào rừng." if g.training==3 else "Dùng Ảnh Trảm tới cọc rồi tung Hắc Thiểm.",start+Vector2(393,134),21,IVORY)
	var cross := close_at()
	draw_circle(cross,25,INK)
	draw_arc(cross,24,0,TAU,40,GOLD,2)
	for sign_x in [-1,1]:
		var v := Vector2(sign_x*11,11)
		draw_line(cross-v,cross+v,GOLD,5,true)
	var btn := choice()
	paper(btn,Color("a56837"),10,IVORY)
	paper(btn.grow(-5),Color("825030"),7)
	text("Đến Rừng trúc   ›" if g.training==3 else "Bắt đầu tập   ›",btn.get_center()+Vector2(0,8),22,IVORY)
