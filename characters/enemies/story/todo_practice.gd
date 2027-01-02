extends Node2D

# Standalone practice scene. Never load an account or create a character slot.
const Rig := preload("res://characters/enemies/story/layers/motion.gd")
const SCHOOL := preload("res://world/zones/campus/background.png")
const FONT := preload("res://world/ui/art/FiraSansCondensed-Bold.ttf")
const FLOOR_SCALE := Vector2(1, 0.7071)
const START := Vector2(780, 670)
const TARGET := Vector2(1270, 670)
enum Move { RUN, PUNCH, KICK, BLINK }
var actor := Node2D.new()
var rig := Rig.new(&"todo", preload("res://characters/enemies/skins/todo.tres").scale)
var post := preload("res://world/zones/campus/training_post.gd").new()
var fx := preload("res://characters/enemies/enemy_fx.gd").new()
var side := 1
var move := Move.RUN
var age := 0.0
var hits := 0

func _ready() -> void:
	get_window().title = "Jujutsu Kaisen • Aoi Todo • Sân tập"
	var ground := Sprite2D.new()
	ground.texture = SCHOOL
	ground.centered = false
	ground.scale = Vector2(2710, 1645) / SCHOOL.get_size()
	ground.position = Vector2(-380, -208)
	ground.z_index = -3
	add_child(ground)
	add_child(actor)
	actor.draw.connect(_shadow)
	actor.add_child(rig)
	post.position = TARGET
	post.damaged.connect(fx.on_damage.bind(post))
	add_child(post)
	add_child(fx)
	_reset()
	get_viewport().size_changed.connect(_fit)
	_fit()

func _fit() -> void:
	position = (get_viewport_rect().size - Vector2(1920, 1080)) * 0.5

func _shadow() -> void:
	actor.draw_set_transform(Vector2.ZERO, 0, Vector2(1, 0.19))
	actor.draw_circle(Vector2.ZERO, 87, Color("23142275"))

func _draw() -> void:
	draw_rect(Rect2(0, 0, 1920, 84), Color("161323ef"))
	draw_string(FONT, Vector2(42, 54), "AOI TODO    ·    Sân tập", HORIZONTAL_ALIGNMENT_LEFT, 360, 32, Color("ffda89"))
	draw_string(FONT, Vector2(370, 53), "WASD / ↑↓←→   Chạy        Space   Đấm        K   Đá        E   Dịch chuyển đấm        R   Đặt lại        Esc   Thoát", HORIZONTAL_ALIGNMENT_CENTER, 1290, 26)
	draw_string(FONT, Vector2(1665, 53), "%d đòn trúng" % hits, HORIZONTAL_ALIGNMENT_RIGHT, 210, 28, Color("ffda89"))

func _reset() -> void:
	actor.position = START
	side = 1
	move = Move.RUN
	hits = 0
	rig.reset(START, -side)
	fx.clear_hits()
	queue_redraw()

func _unhandled_key_input(event: InputEvent) -> void:
	if not event.pressed or event.echo: return
	match event.keycode:
		KEY_ESCAPE: get_tree().quit()
		KEY_R: _reset()
		KEY_K: _start(Move.KICK)
		KEY_E: _start(Move.BLINK)
		KEY_SPACE: _start(Move.PUNCH)

func _start(action: Move) -> void:
	if move != Move.RUN: return
	move = action
	age = 0.0
	if action == Move.BLINK or actor.position.distance_to(TARGET) <= 220:
		side = 1 if actor.position.x < TARGET.x else -1

func _physics_process(dt: float) -> void:
	post.tick(dt, actor.position.y)
	fx.tick(dt)
	rig.time += dt
	if Input.is_key_pressed(KEY_SPACE): _start(Move.PUNCH)
	if move == Move.RUN:
		var x := int(Input.is_physical_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - int(Input.is_physical_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
		var y := int(Input.is_physical_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) - int(Input.is_physical_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))
		if x: side = x
		var step := Vector2(x, y).normalized() * FLOOR_SCALE * 450.0 * dt
		actor.position = (actor.position + step).clamp(Vector2(135, 430), Vector2(1785, 985))
		rig.gait.advance(dt, actor.position, FLOOR_SCALE, side, rig.size, rig.profile)
		rig.sample(side, -1.0, false, 0.0)
		return
	var kick := move == Move.KICK
	var blink := move == Move.BLINK
	var delay := 0.32 if blink else 0.0
	var impact := delay + (0.35 if kick else 0.18)
	var previous := age
	age += dt
	if blink and previous < delay and age >= delay:
		actor.position = TARGET - Vector2(side * 115, 0)
		rig.reset(actor.position, -side)
	if previous < impact and age >= impact:
		var offset := TARGET - actor.position
		if absf(offset.y) <= 78 and offset.x * side >= 0 and absf(offset.x) <= rig.contact_reach(kick) + 35:
			post.take_hit(150 if kick else 100, blink)
			hits += 1
			queue_redraw()
	var phase := clampf((age - delay) / (impact - delay), 0.0, 1.0) + clampf((age - impact) / 0.21, 0.0, 1.0)
	rig.gait.advance(dt, actor.position, FLOOR_SCALE, side, rig.size, rig.profile)
	rig.sample(side, phase, false, 0.0, kick)
	rig._fight(phase, kick, (age / delay if age < delay else 1.0 + phase) if blink else -1.0, false)
	if phase >= 2.0: move = Move.RUN
