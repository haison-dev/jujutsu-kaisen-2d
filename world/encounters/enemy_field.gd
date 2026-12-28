extends RefCounted

const Hero := preload("res://characters/yuji/yuji.gd")

var hero: Hero
var projection: Vector2
var font: Font
var minimap_bounds: Callable
var _constrain: Callable

func _init(player: Hero, scale: Vector2, label_font: Font, bounds: Callable) -> void:
	hero = player
	projection = scale
	font = label_font
	_constrain = bounds

func constrain(point: Vector2) -> Vector2:
	return _constrain.call(point)
