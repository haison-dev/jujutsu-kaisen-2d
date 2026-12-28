extends Node2D

const Art := preload("res://characters/yuji/spirit_art.gd")
const Rig := preload("res://characters/yuji/figure.gd")
const Fighter := preload("res://characters/figure/fighter.gd")
const DURATION := 1.55
const HOVER_AT := DURATION * 0.56

var age := 0.0
var waiting := false
var float_time := 0.0
var stone: Sprite2D
var spirit := Node2D.new()
var head: Sprite2D
var robe: Sprite2D
var flames: Array[Sprite2D] = []
var _uses_yuji := true
var _stand_neck := Vector2.ZERO

func _init(fighter: Fighter = null) -> void:
	name = "RespawnEffect"
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	stone = _piece(self, Art.texture(Art.STONE), 2.5)
	stone.offset.y = -stone.texture.get_height() * 0.5
	add_child(spirit)
	robe = _piece(spirit, Art.texture(Art.SPIRIT), 2.85)
	robe.offset.y = robe.texture.get_height() * 0.5 - 2.0
	# The translucent spirit is an effect, independent of the figure.
	head = Sprite2D.new()
	var who := fighter.moves.who if fighter else "yuji"
	var data := Rig.Stand.of(who)
	var atlas := Rig.Stand.parts
	var unit := Rig.UNIT * (Rig.Stand.PANDA_SCALE if who == "panda" else 1.0)
	var part := StringName(data.art.head)
	if fighter:
		_uses_yuji = false
		_stand_neck = Rig.Pieces.head_at(data, Rig.Stand.pose(who, 0.0)) * unit
	head.texture = atlas.texture
	head.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	head.region_enabled = true
	head.region_rect = atlas.region(part)
	head.centered = false
	head.offset = (Vector2(atlas.boxes[part].position) - data.chin) * atlas.zoom
	head.scale = Vector2.ONE * unit * data.head_size / atlas.zoom
	head.name = "Head"
	head.self_modulate = Color(0.88, 1.0, 1.0, 0.94)
	spirit.add_child(head)
	var flame := Art.texture(Art.FLAME)
	for i in 2:
		flames.append(_piece(self, flame, 2.0))
	hide()

func _piece(parent: Node2D, art: Texture2D, zoom: float) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = art
	sprite.scale = Vector2.ONE * zoom
	parent.add_child(sprite)
	return sprite

func start(rig: Rig, await_choice := false) -> void:
	age = 0.0
	float_time = 0.0
	waiting = await_choice
	show()
	advance(rig, 0.0)

func finish(rig: Rig) -> void:
	waiting = false
	hide()
	rig.visible = _uses_yuji

func return_to_body() -> void:
	waiting = false
	age = HOVER_AT

func advance(rig: Rig, dt: float) -> void:
	age += dt
	float_time += dt
	if waiting:
		age = minf(age, HOVER_AT)
	if age >= DURATION:
		finish(rig)
		return
	var t := age / DURATION
	var lift := smoothstep(0.04, 0.49, t)
	var return_to_body := smoothstep(0.68, 0.84, t)
	var disperse := smoothstep(0.84, 1.0, t)
	var wave := float_time * TAU * 1.6 / DURATION
	var neck := rig.to_local(rig.neck()) if _uses_yuji else _stand_neck
	var drift := Vector2(9.0 * sin(wave), -61.0 - 94.0 * lift + 5.0 * sin(wave * 1.5))
	spirit.position = drift.lerp(neck, return_to_body)
	spirit.scale = Vector2.ONE * lerpf(0.56, 1.0, lift)
	spirit.modulate.a = smoothstep(0.04, 0.26, t)
	robe.skew = 0.16 * sin(wave + 0.5)
	robe.modulate.a = 0.88
	head.rotation = lerpf(0.09 * sin(wave), rig.pose.head if _uses_yuji else 0.0, return_to_body)
	stone.modulate.a = 1.0 - smoothstep(0.68, 0.84, t)
	for i in flames.size():
		var phase := wave + PI * i
		var side := 1.0 if i == 0 else -1.0
		flames[i].position = Vector2(side * (48 + 5 * sin(phase) + 32 * disperse),
			-65 - 50 * lift + 8 * cos(phase) - 42 * disperse)
		flames[i].modulate.a = spirit.modulate.a * (0.75 + 0.2 * cos(phase)) * (1.0 - disperse)
		flames[i].scale.y = 2.0 + 0.32 * sin(3 * phase)
	# Swap at the same neck pivot. Fading individual limbs exposes the joint seams.
	spirit.visible = t < 0.84
	rig.visible = not spirit.visible and _uses_yuji
