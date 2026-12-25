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
