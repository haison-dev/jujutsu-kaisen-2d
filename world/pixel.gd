extends "res://world/courtyard.gd"

# Keep the pixel grid attached to the feet, even during camera zooms.
const DENSITY := 0.75

func _ready() -> void:
	super()
	$Sprite.texture = $Pixels.get_texture()
	$Sprite.scale = Vector2.ONE / DENSITY
	facing = 1.0
	sync_sprite()

func layout() -> void:
	super()
	var size := get_viewport_rect().size
	area = Rect2(size * Vector2(0.08, 0.49), size * Vector2(0.84, 0.44))
	hero.position = size * Vector2(0.5, 0.68)

func _physics_process(dt: float) -> void:
	super(dt)
	sync_sprite()

func sync_sprite() -> void:
	var center: Vector2 = hero.position - Vector2(0, 96)
	var origin := Vector2($Pixels.size) * 0.5 - center * DENSITY
	$Pixels.canvas_transform = Transform2D(0, Vector2.ONE * DENSITY, 0, origin)
	$Sprite.position = center
