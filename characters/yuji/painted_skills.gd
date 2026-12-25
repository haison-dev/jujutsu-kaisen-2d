extends "res://characters/yuji/yuji.gd"

# Campus presentation only. The actor owns movement, hit windows and damage.
@export var foreground: Node2D

func _ready() -> void:
	super._ready()
	if foreground:
		foreground.hide()
		foreground.draw.connect(_draw_contact)
		visibility_changed.connect(foreground.hide)

func _draw() -> void:
	super._draw()
	if not foreground: return
	foreground.visible = action in [3, 4, 5] and not (respawn and respawn.visible)
	if foreground.visible:
		# Both viewports use the same world coordinates. Mirror around the actor only once.
		foreground.transform = transform
		foreground.queue_redraw()

func _draw_contact() -> void:
	if action == 3:
		var age := elapsed - CUT_IMPACT
		if age < 0.0:
			SkillFX.wrap_fist(foreground, fist_position(), elapsed / CUT_IMPACT)
		elif connected and age < RUSH_BURST:
			SkillFX.contact(foreground, RUSH_CONTACT, age / RUSH_BURST)
	elif action == 4 and connected:
		var age := elapsed - impact_time()
		if age < ECHO_DELAY:
			SkillFX.wrap_fist(foreground, Vector2(125, -113), age / ECHO_DELAY)
		else:
			var duration: float = TIMES[action] - impact_time() - ECHO_DELAY
			SkillFX.contact(foreground, Vector2(125, -113), (age - ECHO_DELAY) / duration)
	elif action == 5 and connected:
		SkillFX.flash_core(foreground, CONTACT, _flash_phase(elapsed - impact_time()))

func wind_up(t: float, black: bool, fist := Vector2(41, -111)) -> void:
	if black:
		SkillFX.compression(self, fist, t)
	else:
		SkillFX.echo(self, fist, t)

func draw_double_hit(age: float) -> void:
	if not connected: return
	var point := Vector2(125, -113)
	if age < ECHO_DELAY:
		var phase := age / ECHO_DELAY
		var strength := 1.0 - phase
		glow(point, Vector2(98, 79), Color("ff642a", strength))
		sparks(point, phase, 120, Color("ff8040"), 18, 0.34)
		glint(point, 82 * strength)
		SkillFX.echo(self, point, phase)
	else:
		var remaining: float = TIMES[action] - impact_time() - ECHO_DELAY
		SkillFX.release_echo(self, point, (age - ECHO_DELAY) / remaining)

func _flash_phase(age: float) -> float:
	return (age + freeze_fx) / (TIMES[action] - impact_time() + freeze_fx)

func draw_black_flash(age: float) -> void:
	SkillFX.shock(self, CONTACT, _flash_phase(age))

func aura(time: float) -> void:
	SkillFX.ignition(self, buff_seconds - buff)
	glow(Vector2(0, -96), Vector2(130, 157), Color(SkillFX.BLUE, 0.38 + 0.08 * sin(time * 5.4)))
	glow(Vector2(0, -7), Vector2(112, 21), Color(SkillFX.ICE, 0.43))
	for i in 10:
		var u := fposmod(time * (0.85 + 0.16 * sin(i * 4.7)) + i * 0.618, 1.0)
		var side := 1 if i % 2 == 0 else -1
		var from := Vector2(side * (69 + 31 * u + 17 * sin(i + u * 6)), -u * 223)
		queue_streak(from, from + Vector2(side * 5, -14), 3.2, Color(SkillFX.ICE, sin(PI * u)))
	draw_streaks()
