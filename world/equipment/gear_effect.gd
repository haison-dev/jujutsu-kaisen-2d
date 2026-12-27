extends RefCounted

const COLORS := [Color("36fa42"), Color("259dff"), Color("ffda16"), Color("ff8518"), Color("ff0935")]
const HALO_SIDE := 108
static var halos: Dictionary[int, Texture2D] = {}

static func band(level: int) -> int:
	if level < 1: return -1
	if level <= 3: return 0
	if level <= 7: return 1
	if level <= 11: return 2
	if level <= 14: return 3
	return 4

# A single soft ring per color, shared by inventory, details and worn equipment.
# Distance to a rounded square keeps the center transparent on every slot size.
static func halo_image(rank: int) -> Image:
	var image := Image.create(HALO_SIDE, HALO_SIDE, false, Image.FORMAT_RGBA8)
	var tint: Color = COLORS[rank]
	for y in HALO_SIDE:
		for x in HALO_SIDE:
			var q := (Vector2(x, y) - Vector2.ONE * 53.5).abs() - Vector2.ONE * 30
			var dist := absf(q.max(Vector2.ZERO).length() + minf(maxf(q.x, q.y), 0) - 6.0)
			var spread := exp(-dist * dist / (57.0 + rank * 13))
			var core := exp(-dist * dist / 2.4)
			var alpha := minf(1.0, (0.62 + rank * 0.075) * spread + 0.42 * exp(-dist / 2.7))
			image.set_pixel(x, y, Color(tint.lightened(core * 0.46), alpha))
	return image

static func draw(hud: CampusHUD, box: Rect2, level: int, seconds: float, show_level := true) -> void:
	var rank := band(level)
	if rank < 0:
		return
	var tint: Color = COLORS[rank]
	var phase := seconds * (1.8 + rank * 0.2) + box.position.x * 0.03
	if not halos.has(rank):
		halos[rank] = ImageTexture.create_from_image(halo_image(rank))
	var glow := box.grow(box.size.x * 16.0 / 76.0)
	hud.draw_texture_rect_region(halos[rank], glow, Rect2(0, 0, HALO_SIDE, HALO_SIDE))
	var edges := box.grow(-2)
	var corners := [edges.position, Vector2(edges.end.x, edges.position.y),
		edges.end, Vector2(edges.position.x, edges.end.y)]
	for i in 4:
		var a: Vector2 = corners[i]
		var b: Vector2 = corners[(i + 1) % 4]
		var normal := (b - a).normalized().orthogonal()
		var arc := PackedVector2Array()
		for j in 16:
			var t := (j + 1.0) / 17
			var pulse := sin(t * TAU * 2.0 - phase * 2 + i) + 0.55 * sin(j * 2.2 + phase * 3)
			arc.append(a.lerp(b, t) + normal * pulse * (1.0 + rank * 0.3))
		hud.draw_polyline(arc, tint.lightened(0.48), 1.3, true)
		var corner := a.lerp(box.get_center(), 0.075)
		star(hud, corner, 4.5 + rank * 0.8 + sin(phase * 2 + i * PI), tint)
	for i in range(2 + rank):
		var step := fposmod(seconds * (0.38 + rank * 0.05) + 4.0 * i / (2 + rank), 4.0)
		var edge := floori(step)
		var point: Vector2 = corners[edge].lerp(corners[(edge + 1) % 4], step - edge)
		var radius := 2.0 + (3.0 + rank * 0.45) * pow(0.5 + 0.5 * sin(phase * 2 + i * 3), 2)
		star(hud, point, radius, tint)
	if not show_level: return
	var badge := Rect2(box.position - Vector2(2, 2), Vector2(36 if level >= 10 else 29, 22))
	hud.paper(badge, Color("28151e"), 5, tint)
	hud.shop.centered("+%d" % level, badge, 15, tint.lightened(0.34))

static func star(hud: CanvasItem, point: Vector2, radius: float, tint: Color) -> void:
	var x := Vector2(radius * 0.84, 0)
	var y := Vector2(0, radius)
	var d := Vector2.ONE * radius * 0.22
	hud.draw_colored_polygon(PackedVector2Array([point - y, point + Vector2(d.x,-d.y),
		point + x, point + d, point + y, point + Vector2(-d.x,d.y), point - x, point - d]), tint.lightened(0.75))
