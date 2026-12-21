extends Node2D

var max_hp := 200
var hp := max_hp
var flash := 0.0
var echo_timer := 0.0
var echo_damage := 0
var selected := false
var boss := false

func reset() -> void:
	hp = max_hp
	flash = 0
	echo_timer = 0
	selected = false
	queue_redraw()

func take_hit(damage: int) -> void:
	hp = maxi(0,hp-damage)
	flash = 0.10
	queue_redraw()

func tick(dt: float,player_y: float) -> void:
	z_index = 1 if player_y<position.y else -1
	if flash>0:
		flash = maxf(0,flash-dt)
		queue_redraw()
	if echo_timer>0:
		echo_timer -= dt
		if echo_timer<=0 and hp>0: take_hit(echo_damage)
