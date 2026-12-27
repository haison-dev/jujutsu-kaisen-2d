extends RefCounted

const Sheet := preload("res://characters/sprite_atlas.gd")
const SHADOW_RADIUS := 73.0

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
	sprite.centered = false
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sprite.position = feet
	_show_frame(sheet, index)

func _show_frame(sheet: Sheet, index: int) -> void:
	var frame := AtlasTexture.new()
	frame.atlas = sheet.texture
	frame.region = sheet.frame_rects[index]
	frame.filter_clip = true
	sprite.texture = frame
	sprite.scale = Vector2.ONE * sheet.frame_scale(index)
	sprite.offset = frame.region.position - sheet.foot_anchors[index]

# The person is gone for good. An object with the same key takes over the spot.
func leave_behind(object: String, service: String, sheet: Sheet, index: int) -> void:
	title = object
	role = service
	turns = false
	sprite.flip_h = false
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_show_frame(sheet, index)
	var width := sheet.frame_rects[index].size.x * sprite.scale.x
	shadow.scale = Vector2(1, 0.18) * minf(1.0, width / (SHADOW_RADIUS * 2.0))

func _draw_shadow() -> void:
	shadow.draw_circle(Vector2.ZERO, SHADOW_RADIUS, Color("100c2e75"))

func face_player(player: Vector2) -> void:
	sprite.z_index = 1 if player.y < feet.y else -1
	if not turns: return
	sprite.flip_h = player.x > feet.x if faces_left else player.x < feet.x
