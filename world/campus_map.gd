extends Node2D

const WORLD := preload("res://world/tokyo_atlas.png")
const NAMES := ["Cao chuyên Tokyo","Rừng trúc"]
const LANDMARKS := [Vector2(0.25,0.65),Vector2(0.8,0.46)]
const INK := Color("391b22")
const WINE := Color("67162b")
const GOLD := Color("e1b26b")
const PAPER := Color("ffedc2")
const BLUE := Color("55d5ff")
const GREEN := Color("9aef50")
const AREA := Rect2(38,123,895,461)
const CLOSE := Vector2(1170,30)
const TABS := [Rect2(949,124,207,51),Rect2(949,183,207,51)]
const LINKS := [Rect2(950,437,205,48),Rect2(950,495,205,48)]
@onready var hud = get_parent()
@onready var g = hud.g
var world := false
var zoom := 1.0
var pan := Vector2.ZERO
var pressed := Vector2.INF
var dragging := false
var art := Control.new()

func _ready() -> void:
	hide()
	add_child(art)
	art.position = AREA.position
	art.size = AREA.size
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.clip_contents = true
	art.draw.connect(draw_map)

func open_map(global_view:=false) -> void:
	g.stop_auto()
	world = global_view
	zoom = 1
	pan = Vector2.ZERO
	pressed = Vector2.INF
	show()
	refresh()

func refresh() -> void:
	position = (hud.size_ui()-Vector2(1194,650))*0.5
	queue_redraw()
	art.queue_redraw()

func _process(_dt: float) -> void:
	if visible and position!=(hud.size_ui()-Vector2(1194,650))*0.5: refresh()

func walk(place: Vector2) -> void:
	g.stop_auto()
	hide()
	g.approaching = false
	g.destination = g.constrain(place)

func go_to(index: int) -> void:
	if world:
		if index==g.map_index: open_map(false)
		else: walk(g.GATES[g.map_index])
	elif index==1: walk(g.GATES[g.map_index])
	elif g.map_index==1:
		var nearest: int = g.nearest_target()
		if nearest>=0: walk(g.targets[nearest].position-Vector2(130,0))
	else:
		hide()
		if g.near_teacher(): g.talk()
		else:
			g.approaching = true
			g.destination = g.GOJO+Vector2(-155 if g.hero.position.x<g.GOJO.x else 155,48)

func magnify(change: float, anchor: Vector2) -> void:
	var previous := zoom
	zoom = clampf(zoom+change,1,2.5)
	pan = (anchor-(anchor-pan)*zoom/previous).clamp(AREA.size*(1-zoom),Vector2.ZERO)
	refresh()

func handle(e: InputEvent) -> bool:
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode==KEY_M and not g.dialogue:
			if visible: hide()
			else: open_map()
			return true
		if visible and e.keycode==KEY_ESCAPE:
			hide()
			return true
	if not visible: return false
	if e is InputEventMouseMotion and pressed.is_finite():
		var pt: Vector2 = e.position/hud.scale-position
		if pt.distance_to(pressed)>4: dragging = true
		if dragging:
			pan = (pan+e.relative/hud.scale).clamp(AREA.size*(1-zoom),Vector2.ZERO)
			refresh()
	if e is InputEventMouseButton:
		var p: Vector2 = e.position/hud.scale-position
		if e.button_index==MOUSE_BUTTON_LEFT:
			if e.pressed:
				if p.distance_to(CLOSE)<33: hide()
				elif AREA.has_point(p):
					pressed = p
					dragging = false
				elif Rect2(38,594,42,40).has_point(p): magnify(-0.25,AREA.size/2)
				elif Rect2(151,594,42,40).has_point(p): magnify(0.25,AREA.size/2)
				else:
					for i in 2:
						if TABS[i].has_point(p): open_map(i==1)
						elif LINKS[i].has_point(p): go_to(i)
			elif pressed.is_finite():
				if not dragging and AREA.has_point(p): select_point(p-AREA.position)
				pressed = Vector2.INF
		elif e.pressed and AREA.has_point(p) and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			magnify(0.25 if e.button_index==MOUSE_BUTTON_WHEEL_UP else -0.25,p-AREA.position)
	return true

func select_point(p: Vector2) -> void:
	if world:
		for i in 2:
			var pin: Vector2 = pan+LANDMARKS[i]*AREA.size*zoom
			if Rect2(pin-Vector2(95,93),Vector2(190,155)).has_point(p): go_to(i)
	else:
		var uv := (p-pan)/(AREA.size*zoom)
		for pos in g.live_targets().values():
			if ((uv-pos/g.MAP_SIZE)*AREA.size*zoom).length()<25:
				walk(pos-Vector2(130,0))
				return
		var actor: Vector2 = g.GOJO
		for i in 2:
			if i==0 and g.map_index==1: continue
			var at: Vector2 = [actor,g.GATES[g.map_index]][i]
			if ((uv-at/g.MAP_SIZE)*AREA.size*zoom).length()<25:
				go_to(i)
				return
		walk(uv*g.MAP_SIZE)

func label(node: CanvasItem,s: String,p: Vector2,sz: int,c: Color,outline:=0) -> void:
	var start := p+Vector2(-300,sz*0.34)
	if outline: node.draw_string_outline(hud.font,start,s,HORIZONTAL_ALIGNMENT_CENTER,600,sz,outline,INK)
	node.draw_string(hud.font,start,s,HORIZONTAL_ALIGNMENT_CENTER,600,sz,c)

func panel(r: Rect2,c: Color,edge:=GOLD,radius:=7) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = c
	box.border_color = edge
	box.set_border_width_all(2)
	box.set_corner_radius_all(radius)
	draw_style_box(box,r)

func mark(node: CanvasItem,p: Vector2,kind: int,r: float) -> void:
	if kind==2:
		for i in 4: node.draw_circle(p,r*(1.2-i*0.24),[INK,GOLD,PAPER,Color("b37819")][i])
		return
	for i in 3:
		var x := Vector2(r*(1-i*0.16),0)
		var y := Vector2(0,x.x*1.42)
		node.draw_colored_polygon([p-y,p+x,p+y,p-x],[INK,Color.WHITE,[BLUE,GREEN,PAPER,Color("ff3932"),Color("ff40ae"),Color("ffa13b")][kind]][i])

func local_marks(node: CanvasItem,r: Rect2,mini: bool) -> void:
	var points := [g.hero.position,g.GOJO,g.GATES[g.map_index]]
	for id in g.live_targets():
		var actor = g.targets[id]
		var at: Vector2 = r.position+actor.position/g.MAP_SIZE*r.size
		var kind := 5 if g.map_index==0 else (4 if actor.boss else 3)
		mark(node,at,kind,(8 if actor.boss else 4) if mini else (15 if actor.boss else 9))
		if not mini and actor.boss: label(node,"Quỷ Sừng Đỏ",at-Vector2(0,33),18,Color.WHITE,5)
	for i in [2,1,0]:
		if i==1 and g.map_index==1: continue
		var p: Vector2 = r.position+points[i]/g.MAP_SIZE*r.size
		mark(node,p,i,6 if mini else 13)
		if not mini:
			var title: String = ["Yuji", "Gojo Satoru" if g.map_index==0 else "Cọc tập",g.DESTINATIONS[g.map_index]][i]
			label(node,title,p+Vector2(0,32 if i==0 else -33),18,Color.WHITE,5)

func draw_map() -> void:
	var r := Rect2(pan,AREA.size*zoom)
	if world: art.draw_texture_rect(WORLD,r,false)
	else: g.draw_ground(art,r)
	if not world:
		local_marks(art,r,false)
		return
	var a: Vector2 = pan+LANDMARKS[0]*r.size
	var b: Vector2 = pan+LANDMARKS[1]*r.size
	for j in 35:
		var t := j/34.0
		var p := a.lerp(b,t)+Vector2(0,sin(t*TAU)*24*zoom)
		art.draw_circle(p,5,Color("664693"))
		art.draw_circle(p,3,Color("d8faff"))
	for i in 2:
		var pos: Vector2 = [a,b][i]
		mark(art,pos,2,14)
		var plate := Rect2(pos+Vector2(-87,21),Vector2(174,35))
		art.draw_rect(plate.grow(2),INK)
		art.draw_rect(plate,GOLD)
		art.draw_rect(plate.grow(-3),WINE if i==g.map_index else PAPER)
		label(art,NAMES[i],plate.get_center(),18,PAPER if i==g.map_index else INK)
		if i==g.map_index:
			mark(art,pos-Vector2(0,40),0,14)
			label(art,"Bạn ở đây",pos-Vector2(0,77),18,Color.WHITE,5)

func _draw() -> void:
	draw_rect(Rect2(-position,hud.size_ui()),Color("100914ad"))
	panel(Rect2(-5,5,1204,648),INK,INK,22)
	panel(Rect2(0,9,1194,634),Color("bd854c"),GOLD,19)
	panel(Rect2(11,21,1172,611),Color("edcb91"),INK,15)
	panel(Rect2(-8,2,1210,54),Color("251b26"),GOLD,22)
	draw_line(Vector2(40,31),Vector2(1150,31),GOLD,2)
	for x in [65,400,795,1100]:
		for i in 4:
			var v := Vector2.from_angle(i*PI/2+PI/4)*7
			draw_circle(Vector2(x,31)+v,5,GOLD)
			draw_circle(Vector2(x,31)+v,3,WINE)
		draw_circle(Vector2(x,31),4,PAPER)
	panel(Rect2(445,-5,304,71),WINE,GOLD,22)
	label(self,"BẢN ĐỒ",Vector2(597,31),28,PAPER)
	draw_circle(CLOSE,24,WINE)
	for side in [-1,1]:
		var d := Vector2(12,side*12)
		draw_line(CLOSE-d,CLOSE+d,PAPER,5,true)
	panel(Rect2(32,73,340,40),WINE,GOLD,18)
	label(self,"Bản đồ thế giới" if world else "%s   •   Khu %d" % [NAMES[g.map_index],g.map_index+1],Vector2(202,93),20,PAPER)
	label(self,"Chọn khu để xem hoặc đi đến cổng" if world else "Nhấn vào sân để di chuyển",Vector2(750,93),17,INK)
	panel(AREA.grow(4),INK,GOLD)
	panel(Rect2(949,251,207,319),PAPER,INK)
	label(self,"KÝ HIỆU",Vector2(1053,278),17,WINE)
	draw_line(Vector2(969,299),Vector2(1136,299),GOLD,2)
	var actor := "Gojo Satoru" if g.map_index==0 else "quái gần nhất"
	for i in (3 if world else 4):
		var y := 320+i*30
		if world and i==1:
			for j in 3: draw_circle(Vector2(968+j*9,y),3,Color("664693"))
		else:
			var symbol: int = i if world else ([0,1,5,2] if g.map_index==0 else [0,3,4,2])[i]
			mark(self,Vector2(978,y),symbol,9)
		var item: String = ["Vị trí hiện tại","Đường đi","Khu vực"][i] if world else (["Bản thân","NPC","Cọc tập","Cổng"] if g.map_index==0 else ["Bản thân","Nguyền hồn","Boss","Cổng"])[i]
		label(self,item,Vector2(1065,y),18,INK)
	for i in 2:
		var active := i==int(world)
		panel(TABS[i],WINE if active else Color("fae3b5"),INK,12)
		label(self,["Map hiện tại","Map thế giới"][i],TABS[i].get_center(),20,PAPER if active else INK)
		panel(LINKS[i].grow(-4),INK,GOLD,10)
		label(self,NAMES[i] if world else ["Tìm "+actor,"Đến cổng"][i],LINKS[i].get_center(),17,PAPER)
	for i in 2:
		var center := Vector2(59+i*113,612)
		draw_circle(center,17,INK)
		label(self,["−","+"][i],center,21,PAPER)
	label(self,"%d%%" % roundi(zoom*100),Vector2(115,612),17,INK)
	label(self,"Cuộn để thu phóng   •   Kéo để xem   •   M / Esc đóng",Vector2(605,612),17,INK)
