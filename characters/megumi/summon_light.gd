extends Node2D

# All clocks and anchors here come from the visible spirits. A recalled spirit leaves no glow.
const Surge := preload("res://characters/megumi/surge.gd")
const Shadow := preload("res://characters/megumi/shadow_fx.gd")
const Summon := preload("res://characters/megumi/summon_motion.gd")
var game: CampusGame
var seal := Surge.new()
var dogs := [Surge.new(), Surge.new()]
var toad := Surge.new()
var lightning := Surge.new()
var wheel := Surge.new()
var ink := Shadow.new()

func attach(stage: CampusGame) -> void:
	game = stage
	z_index = -1
	game.megumi.add_child(self)
	for glow in [seal, dogs[0], dogs[1], toad, lightning, wheel]:
		add_child(glow)
	dogs[0].colors(Color("251651"), Color("3addff"))
	dogs[1].colors(Color("277bd8"), Color("ecffff"))
	toad.colors(Color("124865"), Color("77ffdb"))
	lightning.colors(Color("4920a9"), Color("d4aaff"))
	wheel.colors(Color("d36921"), Color("ffe89f"))
	wheel.z_index = -1
	hide()

func _process(_dt: float) -> void:
	var farm := game.megumi
	var summon := farm.summons
	var forming := farm.action in [1, 2, 3, farm.RITUAL, farm.DOMAIN]
	visible = forming or farm.pack_active or summon.toad_age >= 0 or farm.nue.visible or farm.mahoraga.visible
	if not visible: return
	if forming:
		var time := farm.domain_seal * farm.DOMAIN_SEAL if farm.action == farm.DOMAIN else farm.cast_age
		var duration := farm.DOMAIN_SEAL if farm.action == farm.DOMAIN else farm.time_of(farm.action)
		var fade := smoothstep(0.0, 0.10, time) * (1.0 - smoothstep(duration - 0.10, duration, time))
		var size := Vector2(1.18, 1.32) if farm.action == farm.DOMAIN else Vector2(0.82, 1.05)
		seal.pulse(farm.player, time, size, fade * (0.72 if farm.flames.visible else 0.9))
	else:
		seal.hide()
	_dog(dogs[0], summon)
	_dog(dogs[1], farm.white_motion)
	var age := summon.toad_age
	if age >= 0.0:
		var at := summon.visible_toad()
		at.y = summon.center.y
		toad.pulse(at, age, Vector2(0.93, 1.13), smoothstep(0.08, 0.17, age) * (1.0 - smoothstep(0.48, 0.82, age)))
	else:
		toad.hide()
	var nue := farm.nue
	if nue.visible:
		var at := nue.visible_bird() + Vector2(0, 100)
		var heat := smoothstep(0.12, 0.22, nue.age) * (1.0 - smoothstep(nue.IMPACT, nue.DURATION, nue.age))
		lightning.pulse(at, nue.age, Vector2(1.24, 0.98), heat)
	else:
		lightning.hide()
	var giant := farm.mahoraga
	if giant.visible:
		var rise := smoothstep(0.15, 0.32, giant.age_seconds)
		var shine := (0.39 + 0.41 * giant.slash) * rise * giant.modulate.a
		wheel.pulse(giant.to_global(giant.body_offset()), giant.age_seconds, Vector2(1.08, 1.4), shine)
	else:
		wheel.hide()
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
		var opening := farm.domain_seal
		var time := opening * farm.DOMAIN_SEAL if farm.action == farm.DOMAIN else farm.cast_age
		var spread := 1.0 - smoothstep(0.0, 0.31, time)
		for side in [-1, 1]:
			var at := farm.player + Vector2(side * (165 + 46 * spread), -235)
			var foot := farm.player + Vector2(side * 79, -12)
			var curl := 81 * sin(time * 19 + side)
			seal.ribbon(self, foot, foot + Vector2(145 * side, -136), at + Vector2(curl, 0), at, 10 + 4 * opening, seal.self_modulate.a)
		if opening > 0.0:
			seal.ring(self, farm.player, game.PROJECT * (72 + 180 * opening), -time * 3.6, 0.9, 13)
	if toad.visible:
		var age := summon.toad_age
		var span := smoothstep(0.0, 0.48, age)
		toad.ring(self, summon.center, game.PROJECT * summon.toad_radius * span, -age * 2.1, toad.self_modulate.a, 8)
		for post in summon.starts:
			if post.hp > 0 and age >= summon.WINDUP:
				var feet: Vector2 = post.position
				ink.sweep(self, feet + Vector2(-55, -6), feet + Vector2(50, -95), 56, 12, Color(Surge.CREST, toad.self_modulate.a))
	var nue := farm.nue
	if lightning.visible and nue.age >= nue.IMPACT:
		var t := (nue.age - nue.IMPACT) / (nue.DURATION - nue.IMPACT)
		for i in 6:
			var stop := nue.target + Vector2.from_angle(i * TAU / 6.0) * game.PROJECT * farm.lightning_radius * sqrt(t)
			ink.lightning(self, nue.target, stop, i * 3.1 + t * 22, 1.0 - t)
	var giant := farm.mahoraga
	if wheel.visible and giant.slash > 0:
		var at := giant.position + Vector2(0, -262)
		for i in 8:
			var ray := Vector2.from_angle(giant.wheel_angle + i * TAU / 8)
			ink.sweep(self, at + ray * 98, at + ray * 224, 43, 14, Color(farm.GOLD, giant.slash))
