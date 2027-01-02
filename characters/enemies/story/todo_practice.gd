extends Node2D

# The yard drives the same attack clocks, hit checks and visuals as a live encounter.
const SCHOOL := preload("res://world/zones/campus/background.png")
const FONT := preload("res://world/ui/art/FiraSansCondensed-Bold.ttf")
const FLOOR_SCALE := Vector2(1, 0.7071)
const START := Vector2(990, 670)
const TARGET := Vector2(1270, 670)
const IDS := [&"todo", &"sukuna", &"toji", &"hanami", &"mahito"]
const NAMES := ["Aoi Todo", "Sukuna", "Toji", "Hanami", "Mahito"]
const GOLD := Color("ffda89")
# Resolve the scripted atlas before loading inherited enemy scripts.
const PoseAtlas := preload("res://characters/enemies/forest/forest_pose_atlas.tres")
const Field := preload("res://world/encounters/enemy_field.gd")
const Spawn := preload("res://world/encounters/encounter_spawn.gd")

class Fighter extends "res://characters/enemies/story/duel_boss.gd":
	func _draw() -> void:
		draw_contact(95, layers.position)

	func busy() -> bool:
		return _is_in_combo() or charging > 0 or recovery > 0 or boss_domain.running

var actor: Fighter
var post := preload("res://world/zones/campus/training_post.gd").new()
var fx := preload("res://characters/enemies/enemy_fx.gd").new()
var target := Field.Hero.new()
var hud := Node2D.new()
var selected := 0
var hits := 0
var hint := ""
var hint_left := 0.0

func _ready() -> void:
	var ground := Sprite2D.new()
	ground.texture = SCHOOL
	ground.centered = false
	ground.scale = Vector2(2710, 1645) / SCHOOL.get_size()
	ground.position = Vector2(-380, -208)
	ground.z_index = -3
	add_child(ground)
	post.position = TARGET
	post.damaged.connect(fx.on_damage.bind(post))
	add_child(post)
	add_child(fx)
	# EnemyField only queries position and combat state. The post is the visible target.
	target.hide()
	target.position = TARGET
	add_child(target)
	hud.z_index = 20
	hud.draw.connect(_draw_hud)
	add_child(hud)
	select_fighter(0)
	get_viewport().size_changed.connect(_fit)
	_fit()

func _fit() -> void:
	position = (get_viewport_rect().size - Vector2(1920, 1080)) * 0.5

func _bounds(at: Vector2) -> Vector2:
	return at.clamp(Vector2(135, 430), Vector2(1785, 985))

func select_fighter(index: int) -> void:
	if actor:
		actor.hide()
		actor.queue_free()
	selected = index
	var spawn := Spawn.new()
	spawn.skin = IDS[index]
	spawn.skin_title = NAMES[index]
	actor = Fighter.new()
	actor.field = Field.new(target, FLOOR_SCALE, FONT, _bounds)
	actor.setup(START, Spawn.Kind.FOREST_BOSS)
	actor.customize(spawn, 1000, 1.0)
	add_child(actor)
	get_window().title = "Jujutsu Kaisen • %s • Sân tập" % NAMES[index]
	_reset()

func _draw_hud() -> void:
	var accent: Color = Fighter.BossFX.COLORS[IDS[selected]][0]
	hud.draw_rect(Rect2(0, 0, 1920, 92), Color("161323f5"))
	hud.draw_rect(Rect2(0, 90, 1920, 3), accent)
	hud.draw_string(FONT, Vector2(38, 41), NAMES[selected], HORIZONTAL_ALIGNMENT_LEFT, 280, 33, GOLD)
	hud.draw_string(FONT, Vector2(38, 73), "Tab   Đổi boss    %d / 5" % (selected + 1), HORIZONTAL_ALIGNMENT_LEFT, 280, 22)
	var controls := "WASD   Chạy      Space   Đấm      K   Đá      E   Dịch chuyển đấm      F   Chiêu riêng      Q   Lĩnh vực      R   Đặt lại      Esc   Thoát"
	hud.draw_string(FONT, Vector2(280, 56), controls, HORIZONTAL_ALIGNMENT_CENTER, 1380, 26)
	hud.draw_string(FONT, Vector2(1665, 56), "%d đòn trúng" % hits, HORIZONTAL_ALIGNMENT_RIGHT, 210, 28, GOLD)
	var caption := hint
	if actor.boss_domain.running: caption = Fighter.BossFX.DOMAIN_TITLES[IDS[selected]]
	elif actor.charging > 0 or actor.recovery > 0: caption = Fighter.Signature.NAMES[IDS[selected]]
	if not caption.is_empty():
		var width := FONT.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x + 70
		hud.draw_rect(Rect2(960 - width * 0.5, 111, width, 60), Color("161323e8"))
		hud.draw_string(FONT, Vector2(960 - width * 0.5, 152), caption, HORIZONTAL_ALIGNMENT_CENTER, width, 32, accent)

func _reset() -> void:
	actor.facing = -1
	actor.reset()
	hits = 0
	hint = ""
	hint_left = 0
	post.reset()
	post.position = TARGET
	fx.clear_hits()
	hud.queue_redraw()

func _unhandled_key_input(event: InputEvent) -> void:
	if not event.pressed or event.echo: return
	match event.keycode:
		KEY_ESCAPE: get_tree().quit()
		KEY_R: _reset()
		KEY_TAB: select_fighter((selected + 1) % IDS.size())
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5: select_fighter(event.keycode - KEY_1)
		KEY_K, KEY_E, KEY_SPACE, KEY_F, KEY_Q: attack(event.keycode)

func attack(key: Key) -> void:
	if actor.busy(): return
	var gap := (TARGET - actor.position) / FLOOR_SCALE
	actor.moving = false
	actor.facing = 1 if gap.x < 0 else -1
	hint = ""
	match key:
		KEY_Q: actor.boss_domain.open(actor.position, TARGET)
		KEY_F:
			if gap.length() <= actor.cast_reach():
				actor.begin_cast(TARGET)
			else:
				hint = "Ngoài tầm chiêu  ·  Nhấn E để áp sát"
				hint_left = 1.5
		KEY_E: actor._begin_blink(TARGET)
		KEY_SPACE, KEY_K:
			actor.is_kicking = key == KEY_K
			actor.windup = Fighter.KICK_WINDUP if actor.is_kicking else Fighter.PUNCH_WINDUP
	hud.queue_redraw()

func _physics_process(dt: float) -> void:
	if hint_left > 0.0:
		hint_left = maxf(0.0, hint_left - dt)
		if hint_left == 0:
			hint = ""
			hud.queue_redraw()
	fx.tick(dt)
	if Input.is_key_pressed(KEY_SPACE): attack(KEY_SPACE)
	if actor.busy():
		var punch := actor.attack_time > 0 and not actor.is_kicking and not actor.is_blinking
		var damage := actor.pursue(dt)
		# Manual punches leave the kick on its own key.
		if punch and actor.is_kicking: actor._end_combo()
		if damage > 0:
			post.take_hit(damage, actor.is_blinking or actor.boss_domain.running)
			hits += 1
			hud.queue_redraw()
		if not actor.busy(): hud.queue_redraw()
	else:
		_run(dt)
	post.tick(dt, actor.position.y)
	actor.animate(dt)

func _run(dt: float) -> void:
	var x := int(Input.is_physical_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - int(Input.is_physical_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
	var y := int(Input.is_physical_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) - int(Input.is_physical_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))
	if x: actor.facing = -x
	var step := Vector2(x, y).normalized() * FLOOR_SCALE * Fighter.DUEL_SPEED * dt
	var next := Fighter.Ground.stop_before(actor.position, _bounds(actor.position + step), TARGET, FLOOR_SCALE, Fighter.Ground.POST)
	actor.moving = actor.position != next
	actor.position = next
