extends Sprite2D

# Whole poses share one ground anchor. The opposite foot lands half a cycle later.
func _init() -> void:
	name = "RunCycle"
	texture = preload("res://characters/yuji/run_strip.png")
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	hframes = 8
	centered = false
	position = Vector2(-128,-216)
	hide()

func sample(phase: float) -> void:
	frame = floori(phase * hframes) % hframes
	show()
