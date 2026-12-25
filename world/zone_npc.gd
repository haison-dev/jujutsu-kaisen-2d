extends RefCounted

const Sheet := preload("res://characters/sprite_atlas.gd")

var area: int
var id: int
var title: String
var role: String
var feet: Vector2
var hitbox: Rect2
var sprite: Sprite2D
var shadow: Node2D
var turns := true
var faces_left := true

func _init(zone: int, key: int, full_name: String, service: String, at: Vector2, size: Vector2) -> void:
	area = zone
	id = key
	title = full_name
	role = service
	feet = at
	hitbox = Rect2(at - Vector2(size.x * 0.5, size.y - 16), size)

func bind(body: Sprite2D, shade: Node2D, sheet: Sheet, index: int) -> void:
	sprite = body
	shadow = shade
	shadow.position = feet
	shadow.scale = Vector2(1, 0.18)
	shadow.z_index = -1
	shadow.draw.connect(_draw_shadow)
	var frame := AtlasTexture.new()
	frame.atlas = sheet.texture
	frame.region = sheet.frame_rects[index]
	frame.filter_clip = true
	sprite.centered = false
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.texture = frame
	sprite.scale = Vector2.ONE * sheet.frame_scale(index)
	sprite.position = feet
	sprite.offset = frame.region.position - sheet.foot_anchors[index]

func _draw_shadow() -> void:
	shadow.draw_circle(Vector2.ZERO, 73, Color("100c2e75"))

func face_player(player: Vector2) -> void:
	sprite.z_index = 1 if player.y < feet.y else -1
	if not turns: return
	sprite.flip_h = player.x > feet.x if faces_left else player.x < feet.x
