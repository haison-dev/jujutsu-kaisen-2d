extends "res://world/combat_target.gd"

func _draw() -> void:
	if hp<=0:
		draw_rect(Rect2(-18,-23,36,23),Color("533429"))
		draw_rect(Rect2(-17,-25,34,6),Color("dbad6a"))
		return
	draw_set_transform(Vector2.ZERO,0,Vector2(1,0.24))
	draw_circle(Vector2.ZERO,63,Color("15133065"))
	draw_set_transform(Vector2(3*signf(flash),0))
	draw_rect(Rect2(-17,-165,34,165),Color("40242a"))
	draw_rect(Rect2(-12,-161,17,156),Color("96603b"))
	draw_rect(Rect2(-32,-144,64,102),Color("422434"))
	for i in 12:
		draw_rect(Rect2(-27,-140+i*8,54,7),Color("c48949"))
		draw_rect(Rect2(-23,-140+i*8,31,5),Color("ecc677"))
	for y in [-133,-60]:
		draw_rect(Rect2(-31,y,62,11),Color("832b36"))
	for i in 4:
		draw_circle(Vector2(0,-96),24-i*6,Color("ffedbb") if i%2==0 else Color("bd3034"))
	if flash>0: draw_rect(Rect2(-32,-144,64,102),Color(1,1,1,flash*6))

	draw_set_transform(Vector2.ZERO)
	if selected or hp<max_hp:
		draw_rect(Rect2(-66,-193,132,15),Color("28141b"))
		draw_rect(Rect2(-63,-190,126.0*hp/max_hp,9),Color("ef4745"))
	if selected:
		draw_colored_polygon([Vector2(-16,-224),Vector2(16,-224),Vector2(0,-201)],Color("42151c"))
		draw_colored_polygon([Vector2(-11,-221),Vector2(11,-221),Vector2(0,-206)],Color("ffdf79"))
