class_name CampusGame
extends Node2D

const NPC_ROW_Y := 527.0
const GOJO := Vector2(1560, NPC_ROW_Y)
const MAKI := Vector2(2110, NPC_ROW_Y)
const IJICHI := Vector2(2660, NPC_ROW_Y)
const SHRINE_GATE := Vector2(680, 880)
# Interaction and nameplate bounds are independent of source texture padding.
const GOJO_SIZE := Vector2(192,205)
const MAKI_SIZE := Vector2(214,198)
const NPC_POSITIONS: Array[Vector2] = [GOJO, MAKI, IJICHI]
const NPC_ART := preload("res://characters/campus_npcs.tres")
enum Npc { TEACHER, VENDOR, COORDINATOR }
const SPAWN := Vector2(1080,720)
const PROJECT := Vector2(1,0.7071)
# Shared world coordinates for every zone, including the HUD and atlas.
# New backgrounds use the 3520:2136 aspect ratio. Keep the walkable band clear.
const MAP_SIZE := Vector2(3520,2136)
const VIEW_HEIGHT := 1344.0
const YARD := Rect2(196,465,3128,1221)
const HOUSE_SCALE := 0.62
const SHRINE := 2
const Zones := preload("res://world/zones/catalog.gd")
const Story := preload("res://world/main_story.gd")
const Trial := preload("res://world/jogo/trial.gd")
const TrialFX := preload("res://world/jogo/trial_fx.gd")
var trial := Trial.new()
var trial_layers := [TrialFX.new(-2), TrialFX.new(2)]
@onready var ground_grade: ShaderMaterial = $Ground.material
var director := preload("res://world/story_director.gd").new()
const Combat := preload("res://world/campus_combat.gd")
const Progress := preload("res://world/hunt_progress.gd")
const COMBAT_PROFILE := Progress.CLASS_PROFILE
const EnemyField := preload("res://world/enemy_field.gd")
const Encounters := preload("res://world/campus_encounters.gd")
const HuntSave := preload("res://world/hunt_save.gd")
const Economy := preload("res://world/hunt_economy.gd")
const Movement := preload("res://world/campus_movement.gd")
const AutoCombat := preload("res://world/campus_auto_combat.gd")
var max_life := 100
var hurt := 0.0
var safe_time := 0.0
var hit_pause := 0.0
var combat := Combat.new(COMBAT_PROFILE)
var energy_cloak := preload("res://characters/yuji/energy_cloak.gd").new()
var zones := Zones.load_zones()
var encounters := Encounters.new(zones)
var movement := Movement.new(PROJECT, YARD, NPC_POSITIONS)
var save: HuntSave
var economy := Economy.new()
var loot := preload("res://world/ground_loot.gd").new(PROJECT)
var revival := preload("res://world/campus_revival.gd").new()
var shop_open := false
var speaker := Npc.TEACHER
var npc_target := Npc.TEACHER
var heading_to_shop: bool:
	get: return approaching and npc_target == Npc.VENDOR
var progress: Progress:
	get: return save.progress
var tutorial: Progress.Tutorial:
	get: return progress.tutorial
var save_failed := false
var save_retry := 0.0
var exp_save_in := 0.0
var auto_combat := AutoCombat.new(COMBAT_PROFILE, PROJECT)
var training_post_position: Vector2
var targets: Array = []
var map_index := 0
var transition := preload("res://world/zone_transition.gd").new()
var zone: Zones.Zone:
	get: return zones[map_index]
var gate_title: String:
	get: return zones[zone.destination].title
var flash := 0.0
var queued_skill := 0
var energy := 100.0
var level: int:
	get: return progress.level
var life := 100
var save_path := "user://hunt.cfg"
var player_name := "Yuji Itadori"
var settings := preload("res://world/game_settings.gd").new()

# Scene properties used by the HUD, map and existing smoke tests.
var auto_target: int:
	get: return auto_combat.target
var selected_target: int:
	get: return auto_combat.focus.index
var auto_enabled: bool:
	get: return auto_combat.enabled
var direction: Vector2:
	get: return movement.direction
	set(value): movement.direction = value
var dialogue: bool:
	get: return tutorial.dialogue
	set(value): tutorial.dialogue = value
var approaching: bool:
	get: return tutorial.approaching
	set(value):
		tutorial.approaching = value
var training: int:
	get: return tutorial.progress
	set(value): tutorial.progress = value
var destination: Vector2:
	get: return movement.destination
	set(value): movement.destination = value

const Hero := preload("res://characters/yuji/yuji.gd")
@onready var hero: Hero = $Pixels/Yuji
@onready var hud: CampusHUD = $Interface/HUD

var vendor_portrait: Texture2D:
	get: return $Maki.texture

func reset_hero_tint() -> void:
	$Sprite.modulate = Color.WHITE

func refresh_overlay() -> void:
	$Overlay.queue_redraw()

func walk_to(point: Vector2) -> void:
	stop_auto()
	approaching = false
	destination = constrain(point)

func talk(vendor := false) -> void:
	open_npc(Npc.VENDOR if vendor else Npc.TEACHER)

func open_npc(npc: Npc) -> void:
	stop_auto(true)
	approaching = false
	destination = Vector2.INF
	queued_skill = 0
	speaker = npc
	dialogue = npc != Npc.COORDINATOR
	if npc == Npc.COORDINATOR: hud.dungeons.open(level)
	movement.face_npc(hero, NPC_POSITIONS[npc])
	hero.action = -1
	hero.pose(0,0,false)
	refresh_overlay()

func approach_npc(vendor: bool) -> void:
	approach(Npc.VENDOR if vendor else Npc.TEACHER)

func approach(npc: Npc) -> void:
	if map_index != 0: return
	stop_auto(true)
	if in_npc_range(npc):
		open_npc(npc)
		return
	npc_target = npc
	approaching = true
	var at := NPC_POSITIONS[npc]
	destination = at + Vector2(-155 if hero.position.x < at.x else 155, 65)

func request_shrine() -> void:
	if map_index != 0: return
	dialogue = false
	walk_to(SHRINE_GATE)
	if zone_locked(SHRINE):
		hud.shop.notify_player("Gặp Gojo nhận nhiệm vụ Đền hoang." if progress.forest_complete else "Hoàn thành Rừng trúc rồi gặp Gojo.")

func interact_quest(vendor: bool) -> void:
	if not near_npc(vendor) or not (shop_open if vendor else dialogue): return
	var quests := progress.quests
	var quest := quests.SIDE if vendor else quests.MAIN
	if progress.interact_quest(quest, save.checkpoint) != OK:
		hud.shop.notify_player("Chưa lưu được nhiệm vụ. Hãy thử lại.")
		return
	life += progress.max_life - max_life
	max_life = progress.max_life
	hud.expanded = true
	dialogue = false
	shop_open = false
	hud.shop.notify_player(("Đã nhận  ·  " + quest.reward()) if quests.paid(quest) else "Đã nhận nhiệm vụ  ·  " + quest.title)

func choose_shrine() -> void:
	if dialogue and near_teacher() and progress.forest_complete:
		var quests := progress.quests
		if not quests.accepted(quests.MAIN) or quests.ready(quests.MAIN):
			interact_quest(false)
		else:
			request_shrine()

func choose_training() -> void:
	if training == Progress.Tutorial.Progress.COMPLETE:
		director.depart(self)
		return
	tutorial.accept_training()
	checkpoint()
	# Approach from above so the adjacent dummy cannot steal the tutorial blink.
	var approach_y := 0.0 if training == Progress.Tutorial.Progress.PRACTICE_FLASH else 245.0
	destination = training_post_position - Vector2(hero.STRIKE_GAP, approach_y)
	hud.expanded = true
var clock := 0.0

func checkpoint() -> void:
	exp_save_in = 0.0
	life += progress.max_life - max_life
	max_life = progress.max_life
	save_failed = save.checkpoint() != OK
	save_retry = 5.0

func drop_loot(at: Vector2, boss: bool, lethal: bool) -> void:
	if map_index in [0, Story.JOGO]: return
	loot.drop(constrain(at), economy.roll_loot(progress.gear, loot.reserved, boss, lethal))

func reward_damage(damage: int, critical: bool, target: Encounters.Target) -> void:
	settings.play_impact(target is Encounters.TrainingPost, critical or hero.action in [2, 4, 5])
	hud.growth.on_hit(target.position, target.boss, damage, critical)
	if target.level == 0 or not progress.record_damage(target, damage): return
	if progress.max_life != max_life:
		checkpoint()
	elif exp_save_in <= 0:
		exp_save_in = 1.0

func _exit_tree() -> void:
	if exp_save_in > 0: checkpoint()

func reward_kill(boss: bool) -> void:
	if map_index == 0: return
	if map_index == Story.JOGO:
		trial.on_defeat(self)
		return
	if map_index == SHRINE:
		progress.quests.record_kill(boss)
	director.on_defeat(self,boss)
	checkpoint()

func allocate_potential(points: Dictionary) -> Error:
	if not hud.bag.open or hud.bag.view != hud.bag.View.CHARACTER:
		return ERR_UNAVAILABLE
	var result := progress.allocate(points, save.checkpoint)
	if result == OK:
		max_life = progress.max_life
	return result

func remaining_spawns() -> int:
	return targets.size() - encounters.defeated.size()

func toggle_gear(id: String) -> bool:
	if not hud.bag.open or not progress.gear.toggle(id, level, save.checkpoint):
		return false
	max_life = progress.max_life
	life = mini(life, max_life)
	energy = minf(energy, progress.max_energy)
	return true

func buy(id: String) -> void:
	if shop_open and not hud.shop.exchanging and near_vendor():
		hud.shop.notify_player(economy.trade(save, id, true))

func sell_from_bag(id: String) -> String:
	if not hud.bag.open or shop_open or hud.bag.selected != id:
		return ""
	if not near_vendor():
		return "Đến gần Maki để bán vật phẩm."
	return economy.trade(save, id, false)

func exchange(id: String) -> void:
	if shop_open and near_vendor():
		hud.shop.notify_player(economy.exchange(save, id))

func enhance_gear(id: String) -> String:
	if not hud.bag.open:
		return ""
	var result := economy.enhance(save, id, randi_range(1, 100))
	max_life = progress.max_life
	return result

func use_potion(id: String) -> void:
	if dialogue or shop_open or hud.atlas.visible or id not in Economy.POTIONS: return
	var health := id == Economy.HP
	var missing: float = max_life - life if health else progress.max_energy - energy
	var amount := economy.consume(save, id, missing)
	if amount < 0:
		hud.shop.notify_player(Economy.SAVE_ERROR)
	elif amount > 0:
		if health: life += int(amount)
		else: energy += amount
		hud.shop.notify_player("+%d HP" % amount if health else "+%.1f CE" % amount)
	elif economy.cooldown > 0:
		hud.shop.notify_player("Thuốc đang hồi.")
	elif missing <= 0:
		hud.shop.notify_player("HP đã đầy." if health else "CE đã đầy.")
	else:
		hud.shop.notify_player("Hết thuốc. Gặp Maki để mua thêm.")

func auto_potion() -> void:
	if not auto_enabled or economy.cooldown > 0 or life <= 0: return
	var options := settings.values
	if life < max_life and life * 100 <= max_life * options.hp and progress.inventory.get(Economy.HP, 0) > 0:
		use_potion(Economy.HP)
	elif options.ce > 0 and energy < progress.max_energy and energy * 100 <= progress.max_energy * options.ce and progress.inventory.get(Economy.CE, 0) > 0:
		use_potion(Economy.CE)

func _enter_tree() -> void:
	# Bind before child _ready callbacks initialize HUD panels.
	var interface: CampusHUD = $Interface/HUD
	interface.g = self

func _ready() -> void:
	var growth_error := Progress.GROWTH.validation_error()
	if not growth_error.is_empty():
		push_error(growth_error)
		get_tree().quit(1)
		return
	save = HuntSave.new(save_path)
	if not save.progress.quests.valid() or not save.progress.story.valid():
		push_error("Invalid quest definitions.")
		get_tree().quit(1)
		return
	save_failed = save.load_error != OK
	if Progress.CHARACTER_ID not in COMBAT_PROFILE.compatible_characters or COMBAT_PROFILE.class_id.is_empty():
		push_error("Incompatible class profile for Yuji.")
		get_tree().quit(1)
		return
	var animation_error: String = hero.animation_validation_error()
	if animation_error.is_empty():
		animation_error = NPC_ART.validation_error(NPC_POSITIONS.size())
	if not animation_error.is_empty():
		push_error("Invalid character art: " + animation_error)
		get_tree().quit(1)
		return
	var profile_error := combat.profile.validation_error()
	if not profile_error.is_empty():
		push_error("Invalid campus combat profile: " + profile_error)
		get_tree().quit(1)
		return
	var encounter_error := Zones.validation_error(YARD, zones)
	if encounter_error.is_empty():
		encounter_error = encounters.validation_error()
	if not encounter_error.is_empty():
		push_error("Invalid campus encounters: " + encounter_error)
		get_tree().quit(1)
		return
	var tutorial_post = zones[0].encounter.find_spawn(&"tutorial_post")
	if tutorial_post == null or tutorial_post.kind != Encounters.Spawn.Kind.TRAINING_POST:
		push_error("The training encounter requires a training post with ID tutorial_post.")
		get_tree().quit(1)
		return
	training_post_position = tutorial_post.position
	hero.buff_seconds = combat.profile.cooldowns[4]
	$Interface.add_child(transition)
	add_child(settings)
	settings.setup(save_path, MAP_SIZE / PROJECT)
	auto_combat.options = settings.values
	auto_combat.rotation = combat.profile.rotation_slots()
	get_viewport().size_changed.connect(layout)
	$Sprite.texture = $Pixels.get_texture()
	get_window().title = "Jujutsu Kaisen • " + player_name
	$ShrinePortal.position = SHRINE_GATE
	for portal: Node2D in [$Portal, $ShrinePortal]:
		var base := Node2D.new()
		base.show_behind_parent = true
		base.draw.connect(draw_portal_base.bind(base, portal == $ShrinePortal))
		portal.add_child(base)
		portal.draw.connect(draw_portal.bind(portal))
	add_child(loot)
	encounters.loot_roll.connect(drop_loot)
	encounters.enemy_defeated.connect(reward_kill)
	hud.walk_requested.connect(walk_to)
	progress.experience_gained.connect(hud.growth.on_gain)
	for layer in trial_layers: add_child(layer)
	var field := EnemyField.new(hero, PROJECT, hud.font, constrain)
	encounters.populate(self, field, progress.story, trial)
	$Ground.draw.connect(func(): draw_ground($Ground,Rect2(Vector2.ZERO,MAP_SIZE)))
	place_npc($Gojo, $TeacherShadow, Npc.TEACHER)
	place_npc($Maki, $VendorShadow, Npc.VENDOR)
	place_npc($Coordinator, $CoordinatorShadow, Npc.COORDINATOR)
	load_ground()
	$Overlay.draw.connect(draw_teacher)
	max_life = progress.max_life
	life = max_life
	energy = progress.max_energy
	hud.expanded = training > 0
	hero.position = SPAWN
	move_player(0)
	layout()

func place_npc(sprite: Sprite2D, shadow: Node2D, index: Npc) -> void:
	var at := NPC_POSITIONS[index]
	shadow.position = at
	shadow.draw.connect(func(): shadow.draw_circle(Vector2.ZERO,73,Color("100c2e75")))
	var frame := AtlasTexture.new()
	frame.atlas = NPC_ART.texture
	frame.region = NPC_ART.frame_rects[index]
	frame.filter_clip = true
	sprite.texture = frame
	sprite.scale = Vector2.ONE * NPC_ART.frame_scale(index)
	sprite.position = at
	sprite.offset = frame.region.position - NPC_ART.foot_anchors[index]

func update_impact() -> void:
	var fx := $Impact as ColorRect
	fx.hide()
	var age: float
	var at: Vector2
	var extent: Vector2
	var power: float
	match hero.action:
		3:
			age = (hero.elapsed-hero.VANISH-0.17)/0.34
			at = hero.position-Vector2(0,88)
			if not hero.cut_ids.is_empty(): at += hero.cut_offsets[0]
			extent = Vector2(790,455)
			power = 9
		4:
			age = (hero.elapsed-hero.impact_time()-hero.ECHO_DELAY)/0.176
			at = hero.position+Vector2(142*movement.facing,-113)
			extent = Vector2(490,370)
			power = 10
		5:
			if not hero.connected: return
			age = (hero.elapsed-hero.impact_time()+hero.freeze_fx)/0.38
			at = hero.position+hero.CONTACT*hero.scale
			extent = Vector2(770,645)
			power = 19
		_: return
	if age<0 or age>=1: return
	fx.size = extent
	fx.position = at-extent*0.5
	fx.material.set_shader_parameter("phase",age)
	fx.material.set_shader_parameter("power",power)
	fx.show()

func layout() -> void:
	var center: Vector2 = hero.position-Vector2(0,96)
	$Pixels.render_target_update_mode = SubViewport.UPDATE_ONCE
	$Pixels.canvas_transform = Transform2D(0,Vector2($Pixels.size)*0.5-center)
	$Sprite.position = center
	$Sprite.region_enabled = hero.action < 0 and hero.buff <= 0 and not revival.waiting
	energy_cloak.sync(hero, $Sprite)
	# The spirit and grave must remain readable even inside a pack of curses.
	$Sprite.z_index = 3 if hero.respawn and hero.respawn.visible else 0
	update_impact()
	var screen := get_viewport_rect().size
	hud.scale = Vector2.ONE*minf(screen.x/1440.0,screen.y/810.0)
	var ratio := maxf(screen.y/VIEW_HEIGHT,screen.x/MAP_SIZE.x)
	var camera: Vector2 = (hero.camera_focus()*ratio-screen*Vector2(0.5,0.57)).clamp(Vector2.ZERO,MAP_SIZE*ratio-screen)
	if map_index == Story.JOGO and trial.shake>0:
		camera = (camera+Vector2(sin(139*trial.time),cos(124*trial.time))*trial.shake*42).clamp(Vector2.ZERO,MAP_SIZE*ratio-screen)
	get_viewport().canvas_transform = Transform2D(0,Vector2.ONE*ratio,0,-camera.round()+Vector2(7*sin(hit_pause*165),4*sin(hit_pause*246))*smoothstep(0,0.062,hit_pause))

func constrain(p: Vector2) -> Vector2:
	return movement.constrain(zone.constrain(p))

# Use the same layout for the scene, minimap and area map.
func draw_ground(layer: CanvasItem, rect: Rect2) -> void:
	var tex: Texture2D = zone.background
	if map_index == Story.JOGO:
		TrialFX.background(layer,tex,rect,trial.domain)
		return
	if map_index!=0:
		layer.draw_texture_rect(tex,rect,false)
		return
	var size := tex.get_size()
	var deck := 326.0
	var top := rect.size.y*deck/size.y*HOUSE_SCALE
	var width := rect.size.x*HOUSE_SCALE
	var margin := (rect.size.x-width)*0.5
	var column := 55.0
	var inset := column*width/size.x
	var wing := margin/width*size.x
	var origin := rect.position
	# Continue the side bays to the edges at the same scale as the central hall.
	layer.draw_texture_rect_region(tex,Rect2(origin,Vector2(-margin-inset,top)),Rect2(column,0,wing,deck))
	layer.draw_texture_rect_region(tex,Rect2(origin+Vector2(margin+inset,0),Vector2(width-inset,top)),Rect2(column,0,size.x-column,deck))
	layer.draw_texture_rect_region(tex,Rect2(origin+Vector2(margin+width,0),Vector2(-margin,top)),Rect2(size.x-wing,0,wing,deck))
	var bank := 700.0
	var shore := rect.size.y*bank/size.y
	layer.draw_texture_rect_region(tex,Rect2(origin+Vector2(0,top),Vector2(rect.size.x,shore-top)),Rect2(0,deck,size.x,bank-deck))
	layer.draw_texture_rect_region(tex,Rect2(origin+Vector2(0,shore),Vector2(rect.size.x,rect.size.y-shore)),Rect2(0,bank,size.x,size.y-bank))

func load_ground() -> void:
	hud.growth.clear_hits()
	loot.clear()
	$Ground.queue_redraw()
	$Ground.material = null if map_index == Story.JOGO else ground_grade
	ground_grade.set_shader_parameter("school",map_index==0)
	for layer in trial_layers: layer.visible = map_index == Story.JOGO
	if map_index != Story.JOGO: trial.reset()
	$Portal.position = zone.gate
	$ShrinePortal.visible = map_index == 0
	$Coordinator.visible = map_index == 0
	$CoordinatorShadow.visible = $Coordinator.visible
	$Gojo.visible = map_index==0
	$Maki.visible = map_index==0
	$VendorShadow.visible = $Maki.visible
	stop_auto(true)
	targets = encounters.activate(map_index)
	director.enter(self)
	if map_index == Story.JOGO:
		for layer in trial_layers:
			layer.bind(trial, hero, targets)
			layer.queue_redraw()
	hero.reaction.clear()
	hero.stop_respawn()
	hurt = 0
	safe_time = revival.PROTECTION
	life = max_life
	reset_hero_tint()
	hit_pause = 0
	$TeacherShadow.visible = $Gojo.visible

func zone_locked(area: int) -> bool:
	if area == SHRINE: return not progress.quests.accepted(progress.quests.MAIN)
	return progress.story.has_area(area) and not progress.story.unlocked(area)

func transfer(to := -1) -> void:
	if to == -1: to = zone.destination
	if to < 0 or to >= zones.size() or to == map_index: return
	if zone_locked(to): return
	if to == Story.JOGO and progress.story.step == Story.Step.REPORT: return
	shop_open = false
	approaching = false
	var from_shrine := map_index == SHRINE and to == 0
	hud.dungeons.visible = false
	map_index = to
	load_ground()
	movement.arrive(hero, SHRINE_GATE if from_shrine else zone.gate, map_index == 0 and not from_shrine)
	queued_skill = 0
	dialogue = false
	hero.action = -1
	hero.combo = 0
	hero.pose(0,0,false)
	flash = 0.0 if transition.visible else 0.28
	$Overlay.queue_redraw()

func in_npc_range(npc: Npc) -> bool:
	return map_index == 0 and ((hero.position - NPC_POSITIONS[npc]) / PROJECT).length() < 235

func near_teacher() -> bool:
	return in_npc_range(Npc.TEACHER)

func near_vendor() -> bool:
	return in_npc_range(Npc.VENDOR)

func near_npc(vendor: bool) -> bool:
	return near_vendor() if vendor else near_teacher()


func input_axis() -> Vector2:
	return movement.input_axis()


func _unhandled_input(e: InputEvent) -> void:
	if transition.visible: return
	if hud.options.open:
		hud.options.handle(hud, e)
		return
	if hud.dungeons.visible:
		if e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE: hud.dungeons.visible = false
		elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			hud.dungeons.click(hud, e.position / hud.scale)
		return
	if director.scene != director.Scene.NONE:
		if e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_ENTER,KEY_SPACE,KEY_ESCAPE]:
			director.proceed()
		elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and director.button(hud).has_point(e.position/hud.scale):
			director.proceed()
		return
	if revival.waiting:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			hud.revival_panel.click(hud, e.position / hud.scale)
		return
	if shop_open:
		if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_ESCAPE:
			hud.shop.toggle()
		elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			hud.shop.click(e.position / hud.scale)
		return
	if hud.bag.open:
		if e is InputEventMouseMotion:
			hud.bag.hover(e.position / hud.scale)
		elif e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			if hud.bag.view == hud.bag.View.CHARACTER:
				hud.bag.character.scroll(self, hud.bag.origin(), e.position / hud.scale, 1 if e.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1)
		elif e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_I, KEY_ESCAPE]:
			hud.bag.toggle()
		elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			hud.bag.click(e.position / hud.scale)
		return
	if hud.atlas.handle(e): return
	if e is InputEventMouseButton and e.pressed and not dialogue and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		hud.quest_panel.scroll(hud, e.position / hud.scale, 1 if e.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1)
		return
	if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
		if hud.click(e.position/hud.scale): return
	if dialogue:
		if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_ESCAPE:
			if hud.lessons.open: hud.lessons.toggle()
			else: dialogue = false
			$Overlay.queue_redraw()
		return
	if e is InputEventKey and e.pressed and not e.echo:
		var k: Key = e.keycode
		if k==KEY_I: hud.bag.toggle()
		elif k==KEY_H: use_potion(Economy.HP)
		elif k==KEY_C: use_potion(Economy.CE)
		elif k==KEY_Q: toggle_auto()
		elif k==KEY_TAB: cycle_target()
		elif k==KEY_ESCAPE and (auto_enabled or selected_target >= 0): stop_auto(true)
		elif k==KEY_ESCAPE and approaching:
			approaching = false
			destination = Vector2.INF
		elif k==KEY_ESCAPE: get_tree().quit()
		elif k==KEY_F11:
			var options := settings.values.duplicate()
			options.screen = 2 if options.screen == 0 else 0
			if not settings.save(options): hud.shop.notify_player("Không lưu được cài đặt.")
		elif k==KEY_SPACE: cast(0)
		elif k in [KEY_1,KEY_2,KEY_3,KEY_4]: cast(k-KEY_1+1)
	if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
		stop_auto()
		approaching = false
		var target: Vector2 = get_viewport().canvas_transform.affine_inverse()*e.position
		if map_index == 0 and Rect2(IJICHI - Vector2(87,244), Vector2(174,265)).has_point(target):
			approach(Npc.COORDINATOR)
		elif map_index == 0 and Rect2(SHRINE_GATE - Vector2(144,202), Vector2(288,266)).has_point(target):
			request_shrine()
		elif Rect2($Portal.position-Vector2(144,202),Vector2(288,266)).has_point(target):
			destination = $Portal.position
			dialogue = false
		elif map_index==0 and Rect2(MAKI-Vector2(MAKI_SIZE.x/2,MAKI_SIZE.y+55),MAKI_SIZE+Vector2(0,70)).has_point(target):
			approach_npc(true)
		elif map_index==0 and (Rect2(GOJO-Vector2(GOJO_SIZE.x/2,GOJO_SIZE.y+49),GOJO_SIZE+Vector2(0,65)).has_point(target) or hud.show_bubble() and Rect2(hud.bubble_position()-Vector2(178,69),Vector2(340,132)).has_point(target)):
			approach_npc(false)
		else:
			dialogue = false
			destination = constrain(target)

func cast(slot: int, automatic:=false) -> void:
	if revival.waiting or hero.cooldown(slot) > 0 or (slot == 4 and hero.action == 6): return
	if not automatic: stop_auto()
	approaching = false
	if hero.action>=0:
		if slot>0: queued_skill = slot
		return
	dialogue = false
	destination = Vector2.INF
	var axis := input_axis()
	if auto_combat.focus.manual and slot != 4 and targets[selected_target].hp > 0:
		var dx: float = targets[selected_target].position.x - hero.position.x
		if not is_zero_approx(dx): direction = Vector2(signf(dx), 0)
	elif axis!=Vector2.ZERO: direction = axis
	var cost := combat.profile.energy_cost(slot)
	if energy<cost:
		return
	energy -= cost
	if slot in [1, 2, 3]:
		hero.cooldowns[slot] = combat.profile.cooldowns[slot]
	hero.cast(slot)
	if slot != 4: settings.play_effect(preload("res://world/audio/swing.wav"))

func live_targets() -> Dictionary:
	var result := {}
	for i in targets.size():
		if targets[i].hp>0: result[i] = targets[i].position
	return result

func nearest_target() -> int:
	return auto_combat.nearest_target(targets, hero.position, encounters.defeated if auto_enabled else {})

func cycle_target() -> void:
	var view := get_viewport().canvas_transform.affine_inverse() * get_viewport_rect()
	var next := auto_combat.focus.next_visible(targets, hero.position, view)
	if next < 0:
		hud.shop.notify_player("Không có mục tiêu trong tầm nhìn.")
		return
	if auto_enabled:
		destination = Vector2.INF
	auto_combat.select_target(next, targets, true)
	hud.queue_redraw()

func stop_auto(clear_lock := false) -> void:
	if auto_combat.stop(targets, clear_lock):
		destination = Vector2.INF

func toggle_auto() -> void:
	if auto_enabled:
		stop_auto(true)
		return
	queued_skill = 0
	approaching = false
	destination = Vector2.INF
	auto_combat.start(targets, hero.position, encounters.defeated)

func check_hit() -> void:
	var action := combat.resolve_hit(hero, targets, hero.position, movement.facing, progress.combat_bonus("attack"), progress.lessons)
	if progress.record_hit(map_index==0, action):
		checkpoint()
	if action==5:
		hit_pause = 0.09

func update_targets(dt: float) -> void:
	hurt = maxf(0,hurt-dt)
	safe_time = maxf(0,safe_time-dt)
	var view := (get_viewport().canvas_transform.affine_inverse() * get_viewport_rect()).grow(420)
	for actor in targets:
		actor.tick(dt,hero.position.y)
		if map_index in [0, Story.JOGO]: continue
		var curse: Encounters.Curse = actor
		var inflicted := 0
		if safe_time > 0:
			# Distant patrols continue while the player enters or revives.
			if ((actor.position - hero.position) / PROJECT).length() > 495.0:
				curse.patrol(dt)
			else:
				curse.moving = false
		else:
			inflicted = curse.pursue(dt)
		curse.animate(dt, curse.boss or view.has_point(curse.position))
		if receive_damage(inflicted, curse.position, curse.boss): return
	if map_index == Story.JOGO:
		var previous := trial.domain
		var damage := trial.advance(dt,self)
		if trial.domain != previous: $Ground.queue_redraw()
		for layer in trial_layers: layer.queue_redraw()
		if receive_damage(damage,trial.origin,trial.phase==Trial.Phase.BOSS): return
	$Sprite.modulate = Color(1.5,0.55,0.55) if hurt>0.40 else Color.WHITE
	if map_index!=0 and hurt<=0 and hero.action<0 and int(clock*2)!=int((clock+dt)*2):
		life = mini(max_life,life+1)
	if selected_target >= 0 and (targets[selected_target].hp <= 0 or not auto_combat.contains(targets[selected_target].position)):
		if auto_enabled: destination = Vector2.INF
		auto_combat.select_target(nearest_target() if auto_enabled else -1, targets)
	var respawned := encounters.tick_respawn(dt, auto_target>=0 or hero.action>=0)
	if (respawned and map_index == 0) or (auto_enabled and auto_target < 0 and (respawned or settings.values.radius > 0)):
		auto_combat.select_target(nearest_target() if auto_enabled else -1, targets)

func receive_damage(damage: int, at: Vector2, boss: bool) -> bool:
	if damage<=0 or hurt>0 or hero.vanished(): return false
	life = maxi(0,life-maxi(1, damage-progress.combat_bonus("defense")))
	hurt = 0.55
	if life==0:
		revival.begin(self)
		return true
	hero.reaction.hit(at.x - hero.position.x, boss)
	return false

func _physics_process(dt: float) -> void:
	if exp_save_in > 0:
		exp_save_in -= dt
		if exp_save_in <= 0: checkpoint()
	if transition.visible:
		if transition.advance(dt):
			transfer(transition.target.area)
			layout()
			hud.queue_redraw()
			$Portal.queue_redraw()
			$ShrinePortal.queue_redraw()
		return
	hud.queue_redraw()
	if hud.options.open: return
	hud.growth.tick(dt)
	if revival.waiting:
		if hero.respawn:
			hero.respawn.advance(hero.rig, dt)
		layout()
		return
	if hud.bag.open:
		hud.bag.tick(dt)
		return
	hud.shop.tick(dt)
	if hud.atlas.visible:
		layout()
		return
	if hud.dungeons.visible or dialogue or shop_open or director.scene != director.Scene.NONE: return
	economy.cooldown = maxf(0, economy.cooldown - dt)
	if hit_pause>0:
		hero.freeze_fx += minf(dt,hit_pause)
		hero.queue_redraw()
		hit_pause = maxf(0,hit_pause-dt)
		layout()
		return
	loot.tick(dt)
	update_targets(dt)
	if revival.waiting:
		layout()
		$Overlay.queue_redraw()
		return
	auto_potion()
	energy = minf(progress.max_energy,energy+dt*10)
	clock += dt
	flash = maxf(0,flash-dt)
	move_player(dt)
	check_hit()
	if map_index != 0:
		var picked_up: bool = not hero.vanished() and loot.collect(hero.position, progress, hud.shop.notify_player, auto_combat)
		var cleared := map_index == 1 and progress.try_clear_forest(remaining_spawns())
		if cleared: hud.expanded = true
		if picked_up or cleared: checkpoint()
	if save_failed and save.load_error == OK:
		save_retry -= dt
		if save_retry <= 0:
			checkpoint()
	if approaching and not destination.is_finite():
		if in_npc_range(npc_target):
			open_npc(npc_target)
		else:
			approaching = false
	if ((hero.position-$Portal.position)/PROJECT).length()<91:
		transition.begin(zones[zone.destination], hud.font)
	elif map_index == 0 and not zone_locked(SHRINE) and ((hero.position - SHRINE_GATE) / PROJECT).length() < 91:
		transition.begin(zones[SHRINE], hud.font)
	$Portal.queue_redraw()
	if map_index == 0:
		$ShrinePortal.queue_redraw()
		$Coordinator.z_index = 1 if hero.position.y < IJICHI.y else -1
		$Coordinator.flip_h = hero.position.x > IJICHI.x
	layout()
	if dialogue and not near_npc(speaker == Npc.VENDOR): dialogue = false
	$Gojo.flip_h = hero.position.x<GOJO.x
	$Gojo.z_index = 1 if hero.position.y<GOJO.y else -1
	$Maki.flip_h = hero.position.x>MAKI.x
	$Maki.z_index = 1 if hero.position.y<MAKI.y else -1
	$Overlay.queue_redraw()

func move_player(dt: float) -> void:
	var old: Vector2 = hero.position
	var axis := input_axis()
	if axis!=Vector2.ZERO or Input.is_key_pressed(KEY_SPACE): stop_auto()
	if hero.action<0:
		if axis!=Vector2.ZERO:
			approaching = false
			direction = axis
			destination = Vector2.INF
		if queued_skill>0:
			cast(queued_skill)
			queued_skill = 0
		elif Input.is_key_pressed(KEY_SPACE): cast(0)
		elif auto_enabled:
			var pickup := loot.nearest(hero.position, progress, auto_combat)
			auto_combat.advance(hero, movement, targets, energy, cast, pickup)
	movement.advance(dt, hero, old, axis, map_index==0, live_targets, selected_target, progress.speed_bonus)
	if auto_enabled: hero.position = auto_combat.limit_position(hero.position)
	if zone.walk_y != Vector2.ZERO: hero.position = constrain(hero.position)

func draw_portal_base(portal: Node2D, shrine: bool) -> void:
	var gold := Color("8addee") if shrine else Color("ffd76c")
	var cream := Color("fff9ce")
	# A low stepped brass disc, viewed at the same tilt as the yard.
	portal.draw_set_transform(Vector2(0,9),0,Vector2(1,0.31))
	portal.draw_circle(Vector2.ZERO,115,Color("502d1750"))
	for i in 12:
		portal.draw_circle(Vector2.ZERO,155-6*i,Color(gold,0.045))
	portal.draw_arc(Vector2.ZERO,122,0,TAU,72,Color(cream,0.75),3,true)
	for i in 13:
		portal.draw_set_transform(Vector2(0,8-i*1.45),0,Vector2(1,0.31))
		var rim := Color("85501c").lerp(gold,i/12.0)
		portal.draw_circle(Vector2.ZERO,98-i*0.56,rim)
		portal.draw_arc(Vector2.ZERO,98-i*0.56,0.65,1.85,36,Color("ffe89f"),3,true)
	portal.draw_circle(Vector2.ZERO,85,Color("d39121"))
	for r in [44,66,78,90]:
		portal.draw_arc(Vector2.ZERO,r,0,TAU,72,cream,3,true)

func draw_portal(portal: Node2D) -> void:
	var view := get_viewport().canvas_transform.affine_inverse() * get_viewport_rect()
	if not view.grow(270).has_point(portal.position): return
	var shrine := portal == $ShrinePortal
	var locked := shrine and zone_locked(SHRINE)
	var pulse := 0.5+0.5*sin(clock*3.5)
	portal.modulate = Color("9694a8") if locked else Color.WHITE
	var cream := Color("fff9ce")
	portal.draw_set_transform(Vector2(0, -9.4), 0, Vector2(1, 0.31))
	for j in 8:
		var a := j*TAU/8+clock*0.5
		var v := Vector2.from_angle(a)
		portal.draw_circle(v*54,5,cream)
		portal.draw_arc(v*20,18,0,TAU,24,cream,3,true)
	# Layer translucent columns and tiny sparks over the metal.
	portal.draw_set_transform(Vector2(0,-58),0,Vector2(0.55,1.35))
	for i in 18:
		portal.draw_circle(Vector2.ZERO,144-i*6,Color(cream,0.032+pulse*0.018))
	portal.draw_set_transform(Vector2.ZERO)
	for j in 58:
		var t := fmod(clock*(0.37+0.06*(j%5))+j*0.618,1.0)
		var p := Vector2((79-55*t)*sin(j*13.2+clock),-7-207*t+13*cos(j*9.1))
		var light := Color(cream,(1-t)*0.95)
		portal.draw_circle(p,1+j%3,light)
		if j%5==0:
			portal.draw_line(p-Vector2(6,0),p+Vector2(6,0),light,2)
			portal.draw_line(p-Vector2(0,9),p+Vector2(0,9),light,2)
	var title := zones[SHRINE].title if shrine else gate_title
	if locked: title += " · Khóa"
	var anchor := Vector2(-175,-145)
	var label_pos: Vector2 = (get_viewport().canvas_transform*(portal.position+Vector2(0,anchor.y)))/hud.scale
	if label_pos.y<154 and label_pos.x<425:
		anchor.y = 95
	portal.draw_string_outline(hud.font,anchor,title,HORIZONTAL_ALIGNMENT_CENTER,350,38,9,Color("512925"))
	portal.draw_string(hud.font,anchor,title,HORIZONTAL_ALIGNMENT_CENTER,350,38,Color("fff8ed"))

func draw_teacher() -> void:
	if flash>0: $Overlay.draw_rect(Rect2(Vector2.ZERO,MAP_SIZE),Color(0.76,0.98,1,flash*2))
	hud.draw_names($Overlay)
