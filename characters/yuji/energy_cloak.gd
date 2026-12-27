extends ShaderMaterial

const Hero := preload("res://characters/yuji/yuji.gd")

func _init() -> void:
	shader = preload("res://characters/yuji/energy_rim.gdshader")

func sync(hero: Hero, actor: Sprite2D) -> void:
	var hidden := hero.vanished() or (hero.respawn != null and hero.respawn.visible)
	hero.flames.sync(hero.buff_seconds - hero.buff, 0.0 if hidden else hero.buff, self)
	if not hero.flames.visible:
		if actor.material == self:
			actor.material = null
		return
	if actor.material != self: actor.material = self
	var punching: bool = hero.rig != null and hero.action >= 0 and hero.action < hero.COMBO_LENGTH
	set_shader_parameter("punching", punching)
	if not punching: return
	# Coordinates relative to the centre of the Pixels viewport, including facing.
	var origin := actor.global_position
	var art := hero.rig
	var tip := art.mark(0)
	var axis := (tip - art.mark(2)).normalized()
	var phase: float = hero.elapsed / hero.TIMES[hero.action]
	set_shader_parameter("knuckles", tip - origin)
	set_shader_parameter("guard_hand", art.mark(1) - origin)
	set_shader_parameter("axis", axis)
	set_shader_parameter("drive", smoothstep(.12,.4,phase) * (1.0-smoothstep(.49,.87,phase)))
	set_shader_parameter("contact", 1.0-smoothstep(.4,.68,phase) if hero.connected else 0.0)
