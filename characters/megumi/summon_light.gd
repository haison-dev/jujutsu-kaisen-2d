extends Node2D

# All clocks and anchors here come from the visible spirits. A recalled spirit leaves no glow.
const Surge := preload("res://characters/megumi/surge.gd")
const Shadow := preload("res://characters/megumi/shadow_fx.gd")
const Summon := preload("res://characters/megumi/summon_motion.gd")
var game: CampusGame
var seal := Surge.new()
var dogs := [Surge.new(), Surge.new()]

func attach(stage: CampusGame) -> void:
	game = stage
	z_index = -1
	game.megumi.add_child(self)
	for glow in [seal, dogs[0], dogs[1]]:
		add_child(glow)
	dogs[0].colors(Color("251651"), Color("3addff"))
	dogs[1].colors(Color("277bd8"), Color("ecffff"))
	hide()

func _process(_dt: float) -> void:
	var farm := game.megumi
	var summon := farm.summons
	var forming := farm.action == 1
	visible = forming or farm.pack_active
	if not visible: return
	if forming:
		var time := farm.cast_age
		var duration := farm.time_of(farm.action)
		var fade := smoothstep(0.0, 0.10, time) * (1.0 - smoothstep(duration - 0.10, duration, time))
		var size := Vector2(0.82, 1.05)
		seal.pulse(farm.player, time, size, fade * (0.72 if farm.flames.visible else 0.9))
	else:
		seal.hide()
	_dog(dogs[0], summon)
	_dog(dogs[1], farm.white_motion)
	queue_redraw()

func _dog(flare: Surge, spirit: Summon) -> void:
	if spirit.dog_frame < 0:
		flare.hide()
		return
	var pounce := 1.0 - smoothstep(0.0, 0.33, spirit.bite_age)
	var appear := 1.0 - smoothstep(0.13, 0.62, spirit.dog_age)
	var step := smoothstep(0.08, 0.18, spirit.dog_age)
	var shine := maxf(pounce, appear * 0.67) * step
	flare.pulse(spirit.visible_dog(), spirit.dog_age, Vector2(0.67, 0.63), shine)

func _draw() -> void:
	var farm := game.megumi
	var summon := farm.summons
	if seal.visible:
		var time := farm.cast_age
		var spread := 1.0 - smoothstep(0.0, 0.31, time)
		for side in [-1, 1]:
			var at := farm.player + Vector2(side * (165 + 46 * spread), -235)
			var foot := farm.player + Vector2(side * 79, -12)
			var curl := 81 * sin(time * 19 + side)
			seal.ribbon(self, foot, foot + Vector2(145 * side, -136), at + Vector2(curl, 0), at, 10, seal.self_modulate.a)
