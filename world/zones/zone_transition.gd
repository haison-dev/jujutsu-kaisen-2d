extends Node2D

const Zone := preload("res://world/zones/zone.gd")
const COVER := 0.14
const TRANSFER := 0.30
const REVEAL := 0.52
const END := 0.72
const GOLD := Color("ffda8c")

var target: Zone
var font: Font
var elapsed := 0.0

func _init() -> void:
	hide()

func begin(zone: Zone, title_font: Font) -> void:
	target = zone
	font = title_font
	elapsed = 0.0
	modulate.a = 0.0
	show()

func advance(dt: float) -> bool:
	var previous := elapsed
	elapsed += dt
	modulate.a = smoothstep(0, COVER, elapsed) - smoothstep(REVEAL, END, elapsed)
	if elapsed >= END:
		hide()
	queue_redraw()
	return previous < TRANSFER and elapsed >= TRANSFER

func _draw() -> void:
	var screen := get_viewport_rect().size
	var center := screen * 0.5
	var size := target.background.get_size()
	size *= maxf(screen.x / size.x, screen.y / size.y)
	draw_rect(Rect2(Vector2.ZERO, screen), Color("140d19"))
	draw_texture_rect(target.background, Rect2(center - size * 0.5, size), false, Color("78607080"))
	draw_set_transform(center, 0, Vector2.ONE * minf(screen.x / 1440.0, screen.y / 810.0))
	var seal := Vector2(0, -70)
	draw_circle(seal, 34, Color("641d24"))
	draw_arc(seal, 32, 0, TAU, 64, GOLD, 2, true)
	for i in 3:
		var angle := elapsed * 5 + i * TAU / 3
		draw_arc(seal, 40, angle, angle + 1.7, 32, GOLD, 3, true)
		draw_circle(seal + Vector2.from_angle(angle) * 40, 3, GOLD)
	draw_polyline([seal + Vector2(-21,-15), seal + Vector2(-14,-12), seal + Vector2(14,-12), seal + Vector2(21,-15)], GOLD, 4, true)
	draw_line(seal + Vector2(-18,-4), seal + Vector2(18,-4), GOLD, 3, true)
	for side in [-1, 1]:
		draw_line(seal + Vector2(11 * side,-12), seal + Vector2(13 * side,16), GOLD, 4, true)
	draw_string(font, Vector2(-480, 28), target.title, HORIZONTAL_ALIGNMENT_CENTER, 960, 46, Color("fff1cf"))
	for side in [-1, 1]:
		draw_line(Vector2(98 * side, 70), Vector2(222 * side, 70), GOLD, 1.5, true)
		draw_circle(Vector2(98 * side, 70), 3, GOLD)
	draw_string(font, Vector2(-96,77), "Đang chuyển khu", HORIZONTAL_ALIGNMENT_CENTER, 192, 19, GOLD)
