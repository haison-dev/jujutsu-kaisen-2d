extends "res://world/zones/sewer/stationary.gd"

# A chapter objective that stands still: a tentacle, a poison thread, a crack in a domain.
signal broken
const RADIUS := 76.0
const CORE := Color("2c1b46")
const FLAME := Color("6a4fa8")

func setup(point: Vector2, species: int) -> void:
	max_hp = 400
	super(point, species)

# Level stays at zero, so damage gives no EXP or loot.
func take_hit(damage: int, critical := false) -> void:
	var actual := mini(damage, hp)
	if actual <= 0: return
	hp -= actual
	damaged.emit(actual, critical)
	flash = 0.10
	queue_redraw()
	if hp == 0: broken.emit()

func animate(dt: float, on_screen := true) -> void:
	clock += dt
	super(dt, on_screen)

func _draw() -> void:
	if hp <= 0: return
	draw_contact(RADIUS)
	if skin:
		draw_atlas(skin, 0, Color(1.6, 0.6, 0.45) if flash > 0 else Color.WHITE)
	else:
		_draw_energy()
	draw_name(field.font, -196.0, title)
	draw_meter(RADIUS, -196.0, float(hp) / max_hp, Color("ff6847"))
	if selected: draw_target_arrow(-237.0)

# A knot of cursed energy with slow flames rising from it.
func _draw_energy() -> void:
	var lit := FLAME.lightened(0.5) if flash > 0 else FLAME
	for i in 7:
		var rise := fmod(clock * 0.55 + i * 0.143, 1.0)
		var at := Vector2(sin(i * 2.4 + clock) * 38.0 * (1.0 - rise), -34.0 - rise * 118.0)
		draw_circle(at, 30.0 * (1.0 - rise) + 6.0, Color(lit, 0.42 * (1.0 - rise)))
	for i in 4:
		draw_circle(Vector2(0, -52), 52.0 - i * 9.0, Color(CORE.lerp(lit, i * 0.22), 0.55))
