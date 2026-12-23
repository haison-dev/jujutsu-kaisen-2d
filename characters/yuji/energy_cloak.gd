extends ShaderMaterial

const Hero := preload("res://characters/yuji/yuji.gd")

func _init() -> void:
	shader = preload("res://characters/yuji/energy_rim.gdshader")

func sync(hero: Hero, actor: Sprite2D) -> void:
	if hero.buff <= 0 or hero.vanished() or (hero.respawn and hero.respawn.visible):
		if actor.material == self:
			actor.material = null
		return
	if actor.material != self: actor.material = self
	# Derive animation time from the buff so the aura pauses with combat.
	var age: float = hero.buff_seconds - hero.buff
	set_shader_parameter("seconds", age)
	set_shader_parameter("burst", 1.0 - smoothstep(0.18, 0.76, age))
	var punching: bool = hero.rig != null and hero.action >= 0 and hero.action < hero.COMBO_LENGTH
	set_shader_parameter("punching", punching)
	if not punching: return
	# Coordinates relative to the centre of the Pixels viewport, including facing.
	var hand := 1 if hero.action == 1 else 0
	var origin := actor.global_position
	var fist: Bone2D = hero.rig.arms[hand].end
	var guard: Bone2D = hero.rig.arms[1-hand].end
	var tip := fist.to_global(Vector2(9,0))
	var elbow: Bone2D = hero.rig.arms[hand].lower
	var axis := (tip - elbow.global_position).normalized()
	var phase: float = hero.elapsed / hero.TIMES[hero.action]
	set_shader_parameter("knuckles", tip - origin)
	set_shader_parameter("guard_hand", guard.to_global(Vector2(9,0)) - origin)
	set_shader_parameter("axis", axis)
	set_shader_parameter("drive", smoothstep(.12,.4,phase) * (1.0-smoothstep(.49,.87,phase)))
	set_shader_parameter("contact", 1.0-smoothstep(.4,.68,phase) if hero.connected else 0.0)
