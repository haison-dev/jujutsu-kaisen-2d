class_name CampusGame
extends Node2D

const NPC_ROW_Y := 527.0
const GOJO := Vector2(1560, NPC_ROW_Y)
const MAKI := Vector2(2110, NPC_ROW_Y)
const IJICHI := Vector2(2660, NPC_ROW_Y)
# Interaction and nameplate bounds are independent of source texture padding.
const GOJO_SIZE := Vector2(192,205)
const MAKI_SIZE := Vector2(214,198)
const NPC_POSITIONS: Array[Vector2] = [GOJO, MAKI, IJICHI]
const NPC_ART := preload("res://characters/npcs/campus_npcs.tres")
const STAFF := preload("res://characters/npcs/staff.tres")
const FIELD_STAFF := preload("res://characters/npcs/field_staff.tres")
const HavenStaff := preload("res://characters/npcs/haven_staff.gd")
const SHOKO := Vector2(630, 540)
const YAGA := Vector2(1080, NPC_ROW_Y)
const ZoneNpc := preload("res://characters/npcs/zone_npc.gd")
enum Npc { TEACHER, VENDOR, COORDINATOR, NITTA, MEI_MEI, NANAMI, ENVOY, DOCTOR, PRINCIPAL,
	HUNT_INSTRUCTOR, GUILD_INSTRUCTOR, DUEL_INSTRUCTOR, MEDIC, TUTOR }
const INSTRUCTORS: Array[Npc] = [Npc.HUNT_INSTRUCTOR, Npc.GUILD_INSTRUCTOR, Npc.DUEL_INSTRUCTOR]
const EVENTS := ["Thi diệt quái", "Chiến bang hội", "Chiến cá nhân"]
var residents: Array[ZoneNpc] = []
var npcs: Dictionary[int, ZoneNpc] = {}
const SPAWN := Vector2(1080,720)
const PROJECT := Vector2(1,0.7071)
# Smallest zone size, which also sets the camera zoom. Use map_size and yard for the current zone.
# New backgrounds use the 3520:2136 aspect ratio. Keep the walkable band clear.
const MAP_SIZE := Zones.Zone.BASE_SIZE
const VIEW_HEIGHT := 1344.0
const FIGHTER_VIEW := Vector2(1280, 720) # World units around the fighter, wide enough for every skill.
const YARD := Zones.Zone.BASE_YARD
const CampusGround := preload("res://world/zones/campus/ground.gd")
const FOREST := 1
const SHRINE := 2
const DETENTION_WING := 6
const KAWASAKI := 7
const INSTRUCTOR_AREA := KAWASAKI
const FOREST_BOSS := 8
var portals: Array[Node2D] = []
var route_target := -1
var _route_instructor := -1
var route_replay := false
const Zones := preload("res://world/zones/catalog.gd")
const Story := preload("res://world/story/main_story.gd")
const Trial := preload("res://world/zones/jogo/trial.gd")
const TrialFX := preload("res://world/zones/jogo/trial_fx.gd")
var trial := Trial.new()
var trial_layers := [TrialFX.new(-2), TrialFX.new(2)]
var hit_fx := preload("res://characters/enemies/enemy_fx.gd").new()
var splash_fx := preload("res://characters/figure/splash_fx.gd").new()
@onready var ground_grade: ShaderMaterial = $Ground.material
var director := preload("res://world/story/story_director.gd").new()
var guide := preload("res://world/story/region_guide.gd").new()
var dungeons := preload("res://world/dungeons/dungeons.gd").new()
const Combat := preload("res://world/combat/campus_combat.gd")
const SkillBar := preload("res://world/combat/skill_bar.gd")
const Progress := preload("res://world/progression/hunt_progress.gd")
const Classes := Progress.Classes
const EnemyField := preload("res://world/encounters/enemy_field.gd")
const Encounters := preload("res://world/encounters/campus_encounters.gd")
const HuntSave := preload("res://world/accounts/hunt_save.gd")
const Economy := preload("res://world/equipment/hunt_economy.gd")
const Movement := preload("res://world/movement/campus_movement.gd")
const AutoCombat := preload("res://world/combat/campus_auto_combat.gd")
const Strike := preload("res://world/combat/campus_strike.gd")
var max_life := 100
var hurt := 0.0
# Seconds since the last blow, given or taken.
var _calm := 0.0
var safe_time := 0.0
var hit_pause := 0.0
var combat: Combat
var skills := SkillBar.new(self)
var energy_cloak := preload("res://characters/yuji/energy_cloak.gd").new()
var zones := Zones.load_zones()
var encounters := Encounters.new(zones)
var movement := Movement.new(PROJECT, YARD, [])
var save: HuntSave
var economy := Economy.new()
var loot := preload("res://world/equipment/ground_loot.gd").new(PROJECT)
var revival := preload("res://world/combat/campus_revival.gd").new()
var shop_open := false
var speaker := Npc.TEACHER
# From S18 on the instructor can share Nanami's notes but cannot offer his missions.
var nanami_gone: bool:
	get: return progress.story.accepted("s18")
# Sealed at the end of S13.
var gojo_gone: bool:
	get: return progress.story.fought("s13")
# Hurt in S16.
var maki_gone: bool:
	get: return progress.story.fought("s16")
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
var _batch_hit := false
var reflecting := false
var _pending_ticks := 0
static var _disc := _make_disc()
var _checkpoint_after_hit := false
const ForestFarm := preload("res://characters/megumi/forest_farm.gd")
# Always present for a Megumi character and null for the other classes.
var megumi: ForestFarm
const DomainFX := preload("res://characters/megumi/domain_fx.gd")
var domain_fx: DomainFX
const ClassArts := preload("res://world/combat/class_arts.gd")
const ClassStrike := preload("res://world/combat/class_strike.gd")
# The moves of Nobara or Panda, and null for Yuji and Megumi.
var arts: ClassArts
# An attack or a skill is under way, whatever the class.
var acting: bool:
	get: return hero.action >= 0 or (megumi and megumi.action >= 0) or (arts and arts.action >= 0) or skills.class_domain.is_sealing
# Megumi's cooldowns outlive the scene of one zone.
var spirit_delays: Array[float] = []
var spirit_buff := 0.0
var hound_rest: Array[float] = [0.0,0.0]
var auto_combat: AutoCombat
var strike: Strike
# The class of this character. Set it before the scene enters the tree.
var class_id := Classes.YUJI:
	set(value):
		class_id = value
		_use_profile(Classes.profile(value))
var training_post_position: Vector2
var targets: Array = []
var map_index := 0
var is_farm_zone: bool:
	get: return in_forest_hunt or map_index == DETENTION_WING or (map_index > FOREST_BOSS and not director.event and not dungeons.active)
# The forest and its boss area share the first forest quest.
var in_forest_hunt: bool:
	get: return map_index == FOREST or map_index == FOREST_BOSS
var transition := preload("res://world/zones/zone_transition.gd").new()
var zone: Zones.Zone:
	get: return zones[map_index]
var map_size: Vector2:
	get: return zone.map_size
var yard: Rect2:
	get: return zone.yard
var flash := 0.0
var queued_skill := 0
var energy := 100.0
var level: int:
	get: return progress.level
var life := 100
var save_path := "user://hunt.cfg"
var player_name := "Yuji Itadori"
var settings := preload("res://world/settings/game_settings.gd").new()
var bindings := preload("res://world/settings/campus_bindings.gd").new()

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

func _init() -> void:
	_use_profile(Classes.profile(class_id))

func _use_profile(profile: Combat.Profile) -> void:
	combat = Combat.new(profile)
	combat.splash.connect(splash_fx.burst.bind(profile.class_id, PROJECT))
	auto_combat = AutoCombat.new(profile, PROJECT)
	if arts: arts.free()
	arts = ClassArts.create(profile.class_id)
	if arts:
		arts.stage = self
		add_child(arts)
	strike = ClassStrike.new(profile, PROJECT, arts.reach) if arts else Strike.new(profile, PROJECT)

func cancel_route() -> void:
	if route_target < 0: return
	route_target = -1
	_route_instructor = -1
	route_replay = false
	destination = Vector2.INF

func walk_to_zone(goal: int, replay := false) -> void:
	if dungeons.active: return
	var exit := Zones.next_gate(zones, map_index, goal)
	if not exit or zone_locked(goal) or zone_locked(exit.destination): return
	dialogue = false
	strike.clear()
	walk_to(exit.at)
	route_target = goal
	route_replay = replay

func onward_area() -> int:
	var next := 0
	for exit in zone.gates:
		if not zones[exit.destination].is_side_area: next = exit.destination
	return home_area() if zone_locked(next) else next

# The safe zone of this region. Defeat sends the player back here.
func home_area() -> int:
	if dungeons.active: return dungeons.origin
	var here := zones[zone.destination] if zone.is_side_area else zone
	var home := 0
	for stop in zones:
		if stop.is_haven and stop.menu_row <= here.menu_row and stop.menu_row > zones[home].menu_row and not zone_locked(stop.area): home = stop.area
	return home

# The hunt offered or counted in this zone, or null.
func local_hunt() -> Progress.Quest:
	return progress.quests.hunt_for(map_index)

# Where that hunt sends the player. Later farms of the region count too.
func local_hunt_area() -> int:
	var hunt := local_hunt()
	if not hunt: return -1
	if map_index in hunt.areas: return map_index
	var best := hunt.areas[0]
	for area in hunt.areas:
		if not zone_locked(area): best = area
	return best

func request_gate(exit: Zones.Zone.Gate) -> void:
	if dungeons.active: return
	if zone_locked(exit.destination):
		walk_to(exit.at)
		hud.shop.notify_player(hud.atlas.route_requirement(exit.destination) + " trước.")
	else:
		walk_to_zone(exit.destination)

func walk_to(point: Vector2) -> void:
	stop_auto()
	approaching = false
	destination = constrain(point)

func talk(vendor := false) -> void:
	open_npc(Npc.VENDOR if vendor else Npc.TEACHER)

func open_npc(npc: Npc) -> void:
	if not in_npc_range(npc): return
	stop_auto(true)
	approaching = false
	destination = Vector2.INF
	queued_skill = 0
	strike.clear()
	speaker = npc
	hud.station.open(self)
	dialogue = npc != Npc.COORDINATOR
	if npc == Npc.COORDINATOR: hud.dungeons.open(level)
	movement.face_npc(hero, npcs[npc].feet)
	hero.action = -1
	if arts: arts.clear()
	hero.pose(0,0,false)
	if megumi: megumi.enter()
	refresh_overlay()

func approach_npc(vendor: bool) -> void:
	approach(Npc.VENDOR if vendor else Npc.TEACHER)

func approach_instructor(index: int) -> void:
	if index < 0 or index >= INSTRUCTORS.size() or dungeons.active: return
	if map_index == INSTRUCTOR_AREA:
		approach(INSTRUCTORS[index])
	else:
		walk_to_zone(INSTRUCTOR_AREA)
		if route_target == INSTRUCTOR_AREA: _route_instructor = index

func approach(npc: Npc) -> void:
	if not npcs.has(npc): return
	stop_auto(true)
	if in_npc_range(npc):
		open_npc(npc)
		return
	npc_target = npc
	strike.clear()
	approaching = true
	var at := npcs[npc].feet
	# Stand forward of the station row, outside the reach of the next service.
	var offset := Vector2(100, 120) if map_index == KAWASAKI else Vector2(155, 65)
	if hero.position.x < at.x: offset.x = -offset.x
	destination = constrain(at + offset)

func request_shrine() -> void:
	if map_index != 0: return
	dialogue = false
	if zone_locked(SHRINE):
		hud.shop.notify_player(hud.atlas.route_requirement(SHRINE) + " trước.")
	else:
		walk_to_zone(SHRINE)

func take_hunt() -> void:
	if not dialogue or speaker != Npc.NITTA or not in_npc_range(Npc.NITTA): return
	var hunt := local_hunt()
	if not hunt or (progress.quests.accepted(hunt) and not progress.quests.ready(hunt)): return
	_settle_quest(hunt)

func interact_quest(vendor: bool) -> void:
	if not near_npc(vendor) or not (shop_open and hud.shop.quest_open if vendor else dialogue): return
	var quests := progress.quests
	_settle_quest(quests.SIDE if vendor else quests.MAIN)

func _settle_quest(quest: Progress.Quest) -> void:
	if progress.interact_quest(quest, save.checkpoint) != OK:
		hud.shop.notify_player("Chưa lưu được nhiệm vụ. Hãy thử lại.")
		return
	life += progress.max_life - max_life
	max_life = progress.max_life
	hud.expanded = true
	dialogue = false
	shop_open = false
	hud.shop.notify_player(("Đã nhận  ·  " + quest.reward()) if progress.quests.paid(quest) else "Đã nhận nhiệm vụ  ·  " + quest.title)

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
	if _batch_hit:
		_checkpoint_after_hit = true
		return
	exp_save_in = 0.0
	life += progress.max_life - max_life
	max_life = progress.max_life
	save_failed = save.checkpoint() != OK
	save_retry = 5.0

func drop_loot(at: Vector2, boss: bool, lethal: bool, elite: bool) -> void:
	if boss and dungeons.tournament: return
	if encounters.active == null or map_index in [0, Story.JOGO]: return
	loot.drop(constrain(at), economy.roll_loot(progress.gear,loot.reserved,boss,lethal,elite,encounters.active.mob_level))

func reward_damage(damage: int, critical: bool, target: Encounters.Target) -> void:
	hit_fx.on_damage(damage, critical, target)
	var blow := arts.action if arts else hero.action
	if not combat.splashing and (not _batch_hit or not (arts.points.size() > 1 if arts else hero.connected)):
		settings.play_impact(target is Encounters.TrainingPost, critical or blow in [2, 4, 5], blow == 1)
	hud.growth.on_hit(target.position, target.boss, damage, critical)
	if target.level > 0:
		if critical:
			if megumi: combat.reduce_cooldowns(megumi.cooldowns, megumi.AREA_SLOTS.slice(0, 2), progress)
			else:
				var boost_active := hero.buff > 0.0 or blow == Hero.BOOST
				combat.reduce_cooldowns(hero.cooldowns, range(1, hero.cooldowns.size()), progress, boost_active)
		if life > 0 and life < max_life and not reflecting:
			var area := megumi.striking in megumi.AREA_SLOTS if megumi else (arts.is_area() if arts else hero.action == 3)
			life = mini(max_life, life + combat.leech(damage, progress, area or combat.splashing))
	if target == encounters.sukuna:
		var hunt := progress.sukuna
		if hunt.record(damage, target.hp):
			progress.yen += hunt.YEN
			hud.shop.notify_player("Đã gây %d sát thương lên Sukuna  ·  +%d Yên" % [hunt.DAMAGE_GOAL, hunt.YEN])
			checkpoint()
		elif exp_save_in <= 0: exp_save_in = 1.0
	if director.sparring() or target.level == 0 or not progress.record_damage(target, damage): return
	if progress.max_life != max_life:
		checkpoint()
	elif exp_save_in <= 0:
		exp_save_in = 1.0

func _exit_tree() -> void:
	if exp_save_in > 0: checkpoint()

func reward_kill(boss: bool) -> void:
	if map_index == 0 or encounters.active == null: return
	if map_index == Story.JOGO:
		trial.on_defeat(self)
		return
	if map_index == SHRINE:
		progress.quests.record_kill(boss)
	elif not director.event and not dungeons.active and local_hunt():
		progress.quests.record_hunt(local_hunt())
	director.on_defeat(self,boss)
	checkpoint()

func allocate_potential(points: Dictionary) -> Error:
	if not hud.bag.open or hud.bag.view != hud.bag.View.CHARACTER:
		return ERR_UNAVAILABLE
	var result := progress.allocate(points, save.checkpoint)
	if result == OK:
		max_life = progress.max_life
	return result

func can_change_build() -> bool:
	return hud.bag.open and hud.bag.view == hud.bag.View.CHARACTER and not auto_enabled \
		and not acting and hurt <= 0.0 and combat.engaged <= 0.0 and not revival.waiting

func change_potential(index: int) -> Error:
	if not can_change_build(): return ERR_BUSY
	var result := progress.reset_potential(save.checkpoint) if index == -1 else progress.switch_potential(index, save.checkpoint)
	if result == OK:
		max_life = progress.max_life
		life = mini(life, max_life)
		energy = minf(energy, progress.max_energy)
		combat.shield = 0
		combat.rush = 0.0
		combat.reset_chain()
	return result

func remaining_spawns() -> int:
	return encounters.remaining()

func forest_boss_name() -> String:
	return encounters.boss_name(FOREST_BOSS)

func toggle_gear(id: String) -> bool:
	if not hud.bag.open or not progress.gear.toggle(id, level, save.checkpoint):
		return false
	sync_equipment_stats()
	return true

func sync_equipment_stats() -> void:
	max_life = progress.max_life
	life = mini(life, max_life)
	energy = minf(energy, progress.max_energy)

# The shop sells everywhere. Selling, exchanging and quests still need the NPC.
func buy(id: String, quantity := 1) -> void:
	if shop_open and not hud.shop.exchanging and not hud.shop.quest_open:
		hud.shop.notify_player(economy.purchase(save, id, quantity))

func sell_from_bag(id: String) -> String:
	if not hud.bag.open or shop_open or hud.bag.selected != id:
		return ""
	if not near_vendor():
		var merchant := HavenStaff.NAMES[HavenStaff.Person.ARAI] if npcs.has(Npc.MEI_MEI) or maki_gone else "Maki"
		return "Đến gần %s để bán vật phẩm." % merchant
	return economy.trade(save, id, false)

func exchange(id: String) -> void:
	if shop_open and hud.shop.exchanging and in_npc_range(Npc.VENDOR):
		hud.shop.notify_player(economy.exchange(save, id))

func enhance_gear(id: String, attempts := 1) -> String:
	if not hud.bag.open and not hud.forge.open: return ""
	if attempts not in [1, Economy.Gear.RULES.BATCH]: return ""
	var rolls := PackedInt32Array()
	for i in attempts: rolls.append(randi_range(1, 100))
	var result := economy.enhance_rolls(save, id, rolls)
	sync_equipment_stats()
	return result

func use_potion(id: String, automatic := false) -> void:
	if id not in Economy.POTIONS or (not automatic and (dialogue or shop_open or hud.atlas.visible)): return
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
		hud.shop.notify_player("Hết thuốc. Mua thêm trong Cửa hàng.")

func auto_potion() -> void:
	if not auto_enabled or economy.cooldown > 0 or life <= 0 or director.sparring(): return
	var options := settings.values
	if life < max_life and life * 100 <= max_life * options.hp and progress.inventory.get(Economy.HP, 0) > 0:
		use_potion(Economy.HP, true)
	elif options.ce > 0 and energy < progress.max_energy and energy * 100 <= progress.max_energy * options.ce and progress.inventory.get(Economy.CE, 0) > 0:
		use_potion(Economy.CE, true)

func _enter_tree() -> void:
	# Bind before child _ready callbacks initialize HUD panels.
	var interface: CampusHUD = $Interface/HUD
	interface.g = self

func _ready() -> void:
	var growth_error := Progress.GROWTH.validation_error(Progress.Lessons.BOOKS[class_id].keys())
	if not growth_error.is_empty():
		push_error(growth_error)
		get_tree().quit(1)
		return
	save = HuntSave.new(save_path, class_id)
	if not save.progress.quests.valid() or not save.progress.story.valid() or not dungeons.valid():
		push_error("Invalid quest definitions.")
		get_tree().quit(1)
		return
	save_failed = save.load_error != OK
	var animation_error: String = hero.animation_validation_error()
	if animation_error.is_empty():
		animation_error = NPC_ART.validation_error(NPC_POSITIONS.size())
	if animation_error.is_empty(): animation_error = STAFF.validation_error(3)
	if animation_error.is_empty(): animation_error = FIELD_STAFF.validation_error(HavenStaff.NAMES.size())
	if not animation_error.is_empty():
		push_error("Invalid character art: " + animation_error)
		get_tree().quit(1)
		return
	var profile_error := combat.profile.validation_error()
	if not profile_error.is_empty():
		push_error("Invalid campus combat profile: " + profile_error)
		get_tree().quit(1)
		return
	var encounter_error := Zones.validation_error(zones)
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
	hero.flames.palette(class_id)
	$Interface.add_child(transition)
	add_child(settings)
	add_child(hit_fx)
	add_child(splash_fx)
	settings.setup(save_path, MAP_SIZE / PROJECT)
	bindings.setup(settings, combat.profile.skill_slots, progress.lessons.book)
	auto_combat.options = settings.values
	auto_combat.rotation = combat.profile.rotation_slots()
	get_viewport().size_changed.connect(layout)
	$Sprite.texture = $Pixels.get_texture()
	get_window().title = "Jujutsu Kaisen • " + player_name
	var side_portal := Node2D.new()
	side_portal.name = "SidePortal"
	side_portal.z_index = $Portal.z_index
	add_child(side_portal)
	move_child(side_portal, $ShrinePortal.get_index() + 1)
	portals.assign([$Portal, $ShrinePortal, side_portal])
	for portal in portals:
		var base := Node2D.new()
		base.show_behind_parent = true
		base.draw.connect(draw_portal_base.bind(base, portal == $ShrinePortal))
		portal.add_child(base)
		portal.draw.connect(draw_portal.bind(portal, portals.find(portal)))
	add_child(loot)
	encounters.loot_roll.connect(drop_loot)
	encounters.enemy_defeated.connect(reward_kill)
	hud.walk_requested.connect(walk_to)
	progress.experience_gained.connect(hud.growth.on_gain)
	for layer in trial_layers: add_child(layer)
	var field := EnemyField.new(hero, PROJECT, hud.font, constrain)
	field.minimap_bounds = hud.minimap_world_bounds
	encounters.populate(self, field, progress.story, trial)
	$Ground.draw.connect(func(): draw_ground($Ground,Rect2(Vector2.ZERO,map_size)))
	var teacher := ZoneNpc.new(0, Npc.TEACHER, "Gojo Satoru", "", GOJO, GOJO_SIZE + Vector2(0, 65))
	teacher.faces_left = false
	teacher.bind($Gojo, $TeacherShadow, NPC_ART, Npc.TEACHER)
	var vendor := ZoneNpc.new(0, Npc.VENDOR, "Maki Zenin", "Cửa hàng · Đổi ấn", MAKI, MAKI_SIZE + Vector2(0, 70))
	vendor.bind($Maki, $VendorShadow, NPC_ART, Npc.VENDOR)
	var coordinator := ZoneNpc.new(0, Npc.COORDINATOR, "Ijichi Kiyotaka", "Phó bản", IJICHI, Vector2(174, 265))
	coordinator.bind($Coordinator, $CoordinatorShadow, NPC_ART, Npc.COORDINATOR)
	residents.assign([teacher, vendor, coordinator])
	add_service(0, Npc.DOCTOR, "Ieiri Shoko", "Phòng y tế", SHOKO, STAFF, 1)
	add_service(0, Npc.PRINCIPAL, "Yaga Masamichi", "Hồ sơ", YAGA, STAFF, 2)
	HavenStaff.add_to(self)
	load_ground()
	$Overlay.draw.connect(draw_teacher)
	max_life = progress.max_life
	life = max_life
	energy = progress.max_energy
	hud.expanded = training > 0
	hero.position = SPAWN
	move_player(0)
	layout()
	preload("res://characters/mounts/mount.gd").new().attach(self)

func add_service(area: int, id: Npc, title: String, role: String, at: Vector2, sheet: ZoneNpc.Sheet, frame: int) -> void:
	var resident := ZoneNpc.new(area, id, title, role, at, Vector2(222, 290))
	var body := Sprite2D.new()
	var shadow := Node2D.new()
	add_child(shadow)
	add_child(body)
	resident.bind(body, shadow, sheet, frame)
	resident.faces_left = id not in [Npc.DOCTOR, Npc.PRINCIPAL, Npc.MEDIC]
	residents.append(resident)

func load_residents() -> void:
	npcs.clear()
	movement.ground.fixed.clear()
	for resident in residents:
		var present := resident.area == map_index
		if present and resident.id == Npc.NANAMI:
			present = progress.story.completed(Story.JOGO)
		# The world map also lists staff outside the current area.
		_replace_missing(resident)
		resident.sprite.visible = present
		resident.shadow.visible = present
		if present:
			npcs[resident.id] = resident
			movement.ground.fixed.append(resident.feet)

func _replace_missing(resident: ZoneNpc) -> void:
	var person: HavenStaff.Person
	var role := resident.role
	match resident.id:
		Npc.PRINCIPAL when gojo_gone:
			person = HavenStaff.Person.KUDO
		Npc.TEACHER when gojo_gone:
			person = HavenStaff.Person.TAKEDA
			role = "Tin và báo cáo"
		Npc.VENDOR when maki_gone:
			person = HavenStaff.Person.ARAI
		Npc.NANAMI when nanami_gone:
			person = HavenStaff.Person.TAKEDA
			role = "Sổ tay Nanami"
		_:
			return
	resident.replace_with(HavenStaff.NAMES[person], role, FIELD_STAFF, person)

func npc_at(point: Vector2, radius := 0.0) -> int:
	for id in npcs:
		var npc := npcs[id]
		if radius > 0:
			if npc.feet.distance_to(point) < radius: return id
		elif npc.hitbox.has_point(point):
			return id
	return -1

func update_impact() -> void:
	var fx := $Impact as ColorRect
	fx.hide()
	var age: float
	var at: Vector2
	var extent: Vector2
	var power: float
	match hero.action:
		3:
			if not hero.connected: return
			age = (hero.elapsed - hero.CUT_IMPACT) / hero.RUSH_BURST
			at = hero.position + hero.RUSH_CONTACT * hero.scale
			extent = Vector2(540, 395)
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
	if megumi and domain_fx:
		domain_fx.sync(megumi.domain_center, megumi.DOMAIN_RADIUS, megumi.domain_left, megumi.DOMAIN_DURATION, PROJECT, megumi.domain_pulse_age)
	var center: Vector2 = hero.position-Vector2(0,96)
	var screen := get_viewport_rect().size
	var ratio := maxf(screen.y/VIEW_HEIGHT,screen.x/MAP_SIZE.x)
	# Two texture pixels per screen pixel keep the outlines of the fighter smooth.
	var density := clampf(2.0*ratio*get_window().get_final_transform().get_scale().y, 1.0, 2.4)
	$Pixels.size = Vector2i((FIGHTER_VIEW * density).ceil())
	$Pixels.render_target_update_mode = SubViewport.UPDATE_ONCE
	$Pixels.canvas_transform = Transform2D(0,Vector2.ONE*density,0,Vector2($Pixels.size)*0.5-center*density)
	$Sprite.position = center
	$Sprite.scale = Vector2.ONE/density
	$Sprite.region_rect = Rect2((Vector2($Pixels.size)-Vector2.ONE*384*density)*0.5,Vector2.ONE*384*density)
	energy_cloak.set_shader_parameter("density", density)
	$Sprite.region_enabled = hero.action < 0 and hero.buff <= 0 and not revival.waiting
	energy_cloak.sync(hero, $Sprite)
	# The spirit and grave must remain readable even inside a pack of curses.
	$Sprite.z_index = 3 if hero.respawn and hero.respawn.visible else 0
	update_impact()
	hud.scale = Vector2.ONE*minf(screen.x/1440.0,screen.y/810.0)
	# Rasterize letters at their size on screen. Otherwise the scaled HUD stretches them.
	get_viewport().oversampling_override = hud.scale.y
	var screen_anchor := Vector2(0.5, 0.66 if map_index == KAWASAKI else 0.57)
	var camera: Vector2 = (hero.camera_focus()*ratio-screen*screen_anchor).clamp(Vector2.ZERO,map_size*ratio-screen)
	if map_index == Story.JOGO and trial.shake>0:
		camera = (camera+Vector2(sin(139*trial.time),cos(124*trial.time))*trial.shake*42).clamp(Vector2.ZERO,map_size*ratio-screen)
	get_viewport().canvas_transform = Transform2D(0,Vector2.ONE*ratio,0,-camera.round()+Vector2(7*sin(hit_pause*165),4*sin(hit_pause*246))*smoothstep(0,0.062,hit_pause))

func constrain(p: Vector2) -> Vector2:
	return movement.constrain(zone.constrain(p))

# Use the same layout for the scene, minimap and area map.
func draw_ground(layer: CanvasItem, rect: Rect2) -> void:
	const RegionArt := preload("res://world/map/region_art.gd")
	var tex: Texture2D = zone.background
	if map_index == Story.JOGO:
		TrialFX.background(layer,tex,rect,trial.domain)
		return
	if map_index!=0:
		layer.draw_texture_rect(tex, rect, false, zone.background_tint)
		RegionArt.draw_clues(self, layer, rect)
		return
	CampusGround.draw(layer, tex, rect)

# Megumi fights the targets of one zone, so each zone gets a new one.
func summon_megumi() -> void:
	if class_id != Classes.MEGUMI: return
	if not domain_fx:
		domain_fx = DomainFX.new()
		add_child(domain_fx)
		move_child(domain_fx, $Ground.get_index() + 1)
	domain_fx.hide()
	if megumi:
		spirit_buff = megumi.buff
		for i in 2:
			hound_rest[i] = megumi.spirits[i].rest
		megumi.free()
	megumi = ForestFarm.new()
	add_child(megumi)
	$Sprite.hide()
	hud.skill_art.queue_redraw()

func replay_story() -> void:
	if dungeons.active or not director.passing and (director.event or not progress.story.fight_at(map_index, true)): return
	cancel_route()
	load_ground(true)
	destination = Vector2.INF
	layout()
	hud.queue_redraw()

# A new wave is up, so locks on the last one are void.
func settle_targets() -> void:
	if auto_enabled: destination = Vector2.INF
	auto_combat.select_target(nearest_target() if auto_enabled else -1, targets)

func load_ground(replay_requested := false, keep_loot := false) -> void:
	movement.enter(zone)
	hud.growth.clear_hits()
	hit_fx.clear_hits()
	splash_fx.clear()
	if not keep_loot: loot.clear()
	$Ground.queue_redraw()
	$Ground.material = ground_grade
	ground_grade.set_shader_parameter("map_size", map_size)
	ground_grade.set_shader_parameter("floor_light", zone.floor_light)
	ground_grade.set_shader_parameter("school", map_index == 0)
	ground_grade.set_shader_parameter("bamboo", in_forest_hunt)
	director.event = null if dungeons.active else progress.story.fight_at(map_index, replay_requested)
	var special: Encounters.Definition = director.event.fight if director.event else null
	if dungeons.active: special = dungeons.current().fight
	var passing := progress.story.completed(map_index) and not replay_requested
	# Past the forest a zone is quiet unless a chapter, a dungeon or a farm is on.
	if map_index > FOREST_BOSS: passing = not special and not zone.encounter and not zone.is_haven
	var in_trial := map_index == Story.JOGO and not passing
	for layer in trial_layers: layer.visible = in_trial
	if not in_trial: trial.reset()
	for i in portals.size():
		portals[i].visible = i < zone.gates.size() and not dungeons.active
		if portals[i].visible:
			portals[i].position = zone.gates[i].at
			portals[i].queue_redraw()
	load_residents()
	stop_auto(true)
	strike.clear()
	skills.end_domain()
	# Kills made before the first forest quest starts do not count toward it.
	var hunting := training == Progress.Tutorial.Progress.COMPLETE and not progress.forest_complete
	targets = encounters.activate(map_index, passing, hunting, special)
	movement.ground.bodies = targets if map_index != Story.JOGO else []
	# Leaving a practice fight restores pre-fight HP over the usual zone heal.
	life = max_life
	director.enter(self, passing)
	if in_trial:
		for layer in trial_layers:
			layer.bind(trial, hero, targets)
			layer.queue_redraw()
	summon_megumi()
	if arts: arts.clear()
	hero.reaction.clear()
	hero.stop_respawn()
	hurt = 0
	safe_time = revival.PROTECTION
	reset_hero_tint()
	hit_pause = 0
	combat.reset_chain()
	combat.shield = 0
	combat.rush = 0.0
	combat.engaged = 0.0

func zone_locked(area: int) -> bool:
	if area == Story.JOGO and progress.story.step == Story.Step.REPORT and progress.story.current.area == area: return true
	if area == KAWASAKI: return not progress.story.completed(Story.JOGO)
	if area == progress.s05.mission.sewer_area: return not progress.s05.sewer_open()
	if area > FOREST_BOSS:
		var goal := zones[area]
		return not (progress.story.finished(goal.opens_after) if goal.opens_with.is_empty() else progress.story.accepted(goal.opens_with))
	if area == DETENTION_WING: return progress.story.chapter < progress.quests.HUNT_CHAPTER
	if area == SHRINE:
		return not progress.story.unlocked(Story.ROPPONGI) and not progress.quests.accepted(progress.quests.MAIN)
	return progress.story.has_area(area) and not progress.story.unlocked(area)

func transfer(to := -1) -> void:
	if to == -1: to = zone.destination
	if to < 0 or to >= zones.size() or to == map_index: return
	if zone_locked(to) or dungeons.active: return
	var origin := map_index
	_enter_zone(to, route_replay and route_target == to)
	var entry := zone.gate_to(origin)
	movement.arrive(hero, entry if entry else zone.gates[0])
	_settle_in()

# Dungeons are the only places reached without walking. Without a spot the player starts at the first gate.
func jump_to(area: int, at := Vector2.INF) -> void:
	_enter_zone(area)
	movement.arrive(hero, zone.gates[0])
	if at.is_finite(): hero.position = constrain(at)
	_settle_in()

func _enter_zone(area: int, replay := false) -> void:
	shop_open = false
	approaching = false
	hud.dungeons.visible = false
	map_index = area
	load_ground(replay)

func _settle_in() -> void:
	queued_skill = 0
	dialogue = false
	hero.action = -1
	hero.combo = 0
	if arts: arts.clear()
	hero.pose(0,0,false)
	if megumi: megumi.enter()
	flash = 0.0 if transition.visible else 0.28
	if hud.atlas.visible: hud.atlas.refresh()
	$Overlay.queue_redraw()

func in_npc_range(npc: Npc) -> bool:
	return npcs.has(npc) and ((hero.position - npcs[npc].feet) / PROJECT).length() < 235

func near_teacher() -> bool:
	return in_npc_range(Npc.TEACHER)

func near_vendor() -> bool:
	return in_npc_range(Npc.VENDOR) or in_npc_range(Npc.MEI_MEI)

func near_npc(vendor: bool) -> bool:
	return in_npc_range(Npc.VENDOR) if vendor else near_teacher()


func input_axis() -> Vector2:
	return movement.input_axis()


func _unhandled_input(e: InputEvent) -> void:
	if hud.binding_panel.handle(e): return
	if hud.handbook.open:
		hud.handbook.handle(e)
		return
	if hud.activities.open:
		hud.activities.handle(e)
		return
	if route_target >= 0 and e is InputEventKey and e.pressed and e.keycode in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_UP, KEY_LEFT, KEY_DOWN, KEY_RIGHT, KEY_ESCAPE]:
		cancel_route()
		if e.keycode == KEY_ESCAPE: return
	if transition.visible: return
	if revival.waiting:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			hud.revival_panel.click(hud, e.position / hud.scale)
		return
	if director.scene != director.Scene.NONE:
		if e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_ENTER,KEY_SPACE,KEY_ESCAPE]:
			director.proceed()
		elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and director.button(hud).has_point(e.position/hud.scale):
			director.proceed()
		return
	if hud.options.open:
		hud.options.handle(hud, e)
		return
	if hud.dungeons.visible:
		if e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE: hud.dungeons.visible = false
		elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			hud.dungeons.click(hud, e.position / hud.scale)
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
			hud.bag.scroll(e.position / hud.scale, 1 if e.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1)
		elif e is InputEventKey and e.pressed and not e.echo:
			if e.keycode == KEY_ESCAPE:
				if not hud.bag.close_batch_salvage(): hud.bag.toggle()
			elif e.keycode in [KEY_B, KEY_I, KEY_C]: _toggle_bag_view(e.keycode)
		elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			hud.bag.click(e.position / hud.scale)
		return
	if hud.forge.open or hud.lessons.open:
		if hud.forge.open and e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			hud.forge.scroll(e.position / hud.scale, -1 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1)
		if e is InputEventKey and e.pressed and not e.echo and (e.keycode == KEY_ESCAPE or (hud.lessons.open and e.keycode == KEY_K)):
			if hud.forge.open: hud.forge.toggle()
			else: hud.lessons.toggle()
		elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			hud.click(e.position / hud.scale)
		return
	if hud.atlas.handle(e): return
	if e is InputEventMouseButton and e.pressed and not dialogue and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		hud.quest_panel.scroll(hud, e.position / hud.scale, 1 if e.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1)
		return
	if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
		if hud.click(e.position/hud.scale): return
	if dialogue:
		if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_ESCAPE:
			dialogue = false
			$Overlay.queue_redraw()
		return
	if e is InputEventKey and e.pressed and not e.echo:
		var k: Key = e.keycode
		var bound := bindings.find_key(k)
		if k in [KEY_B, KEY_I, KEY_C]: _toggle_bag_view(k)
		elif k == KEY_K: hud.lessons.toggle()
		elif k==KEY_Q: toggle_auto()
		elif k==KEY_TAB: cycle_target()
		elif k==KEY_ESCAPE and (auto_enabled or selected_target >= 0): stop_auto(true)
		elif k==KEY_ESCAPE and (approaching or strike.pending >= 0):
			approaching = false
			strike.clear()
			destination = Vector2.INF
		elif k==KEY_ESCAPE: get_tree().quit()
		elif k==KEY_F11:
			var options := settings.values.duplicate()
			options.screen = 2 if options.screen == 0 else 0
			if not settings.save(options): hud.shop.notify_player("Không lưu được cài đặt.")
		elif k==KEY_SPACE: cast(0)
		elif bound >= bindings.SKILL_SLOTS: use_bound_item(bound - bindings.SKILL_SLOTS)
		elif bound >= 0: use_bound_skill(bound + 1)
	if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
		stop_auto()
		strike.clear()
		approaching = false
		var target: Vector2 = get_viewport().canvas_transform.affine_inverse()*e.position
		var npc := npc_at(target)
		for i in targets.size():
			if targets[i] is Encounters.DuelBoss and targets[i].contains_point(target):
				auto_combat.select_target(i, targets, true)
				destination = Vector2.INF
				return
		if npc >= 0:
			approach(npc as Npc)
		elif npcs.has(Npc.TEACHER) and hud.show_bubble() and Rect2(hud.bubble_position()-Vector2(178,69), Vector2(340,132)).has_point(target):
			approach(Npc.TEACHER)
		else:
			dialogue = false
			for exit in zone.gates if not dungeons.active else []:
				var bounds := Rect2(-175, -144, 350, 254) if exit.bottom_edge else Rect2(-144, -202, 288, 312)
				if bounds.has_point(target - exit.at):
					request_gate(exit)
					return
			destination = constrain(target)

func _toggle_bag_view(key: Key) -> void:
	var bag := hud.bag
	var view := bag.View.CHARACTER if key == KEY_C else bag.View.ITEMS
	if bag.open and bag.view != view: bag.switch_view(view)
	else: bag.toggle(bag.Filter.ALL, view)

# Keys and clicks on the skill bar both come here.
func use_bound_skill(slot: int) -> void:
	if slot < 0 or slot > bindings.SKILL_SLOTS: return
	var id := bindings.skill(slot)
	if hud.is_domain_skill(id) and not hud.has_domain():
		cast_domain()
		return
	var reason := skills.use(id)
	if not reason.is_empty(): hud.shop.notify_player(reason)

func use_bound_item(index: int) -> void:
	var id := bindings.item(index)
	if id in Economy.POTIONS:
		use_potion(id)
	elif not (dialogue or shop_open or hud.atlas.visible):
		hud.shop.notify_player(economy.activate(save, id))

func cast_domain() -> void:
	if not megumi or revival.waiting or dialogue or hud.has_browsing_panel() or hud.atlas.visible: return
	if director.scene != director.Scene.NONE or transition.visible: return
	if not hud.has_domain():
		hud.show_domain_info()
		return
	var reason := megumi.domain_blocked()
	if not reason.is_empty():
		hud.shop.notify_player(reason)
		return
	if megumi.cast_domain(): hud.queue_redraw()

func cast(slot: int, automatic:=false) -> void:
	if megumi and not revival.waiting:
		if not automatic: stop_auto()
		megumi.request(slot)
		return
	if revival.waiting or hero.cooldown(slot) > 0 or (slot == 4 and hero.action == 6): return
	if slot > 0 and not progress.lessons.is_learned(combat.profile.skill_slots[slot]):
		if not automatic: hud.shop.notify_player("Chưa học %s  ·  Mở bảng Kỹ năng" % skill_title(slot))
		return
	if slot == 0 and not automatic and arts and arts.kites:
		if auto_enabled: stop_auto()
		if acting:
			arts.press()
			return
		if is_travelling(input_axis()) or arts.stays_put():
			attack_in_stride()
			return
	if not automatic: stop_auto()
	approaching = false
	if acting:
		if slot>0: queued_skill = slot
		return
	if not automatic: dialogue = false
	destination = Vector2.INF
	var blocked := strike.blocked
	strike.clear()
	var axis := Vector2.ZERO if automatic else input_axis()
	if axis != Vector2.ZERO: direction = axis
	var cost := combat.energy_cost(slot, progress)
	if energy<cost:
		return
	if strike.needs_target(slot):
		var victim := strike.choose(slot, targets, hero.position, signf(axis.x) if axis.x != 0.0 else movement.facing, auto_combat.focus)
		if victim < 0:
			hud.shop.notify_player("Không có mục tiêu trong tầm")
			return
		var at: Vector2 = targets[victim].position
		strike.victim = victim
		if not automatic and not strike.in_reach(slot, hero.position, at):
			if not blocked:
				strike.pending = slot
				destination = strike.landing(hero.position, at, constrain)
				return
			if not auto_combat.focus.in_range(at, hero.position, Strike.RANGE):
				hud.shop.notify_player("Mục tiêu ngoài tầm")
				return
		if not is_equal_approx(at.x, hero.position.x): direction = Vector2(signf(at.x - hero.position.x), 0)
	energy -= cost
	if slot > 0:
		hero.cooldowns[slot] = combat.begin_cooldown(slot, progress)
	if arts:
		arts.cast(slot)
		if slot == Strike.BUFF_SLOT and (auto_enabled or combat.engaged > 0.0): practice(slot)
		return
	if slot == 1:
		var branch := progress.branch("flash_cut")
		hero.cut_radius = combat.profile.slash_radius * (1.0 + float(branch.get("radius_bonus", 0.0)))
		hero.cut_primary_bonus = branch.get("primary_bonus", 0.0)
	hero.cast(slot)
	settings.play_attack(hero.action)
	# The aura hits nothing itself, so it counts when it is used during a fight.
	if slot == Strike.BUFF_SLOT and (auto_enabled or combat.engaged > 0.0): practice(slot)

# The player is on the way somewhere. Walking up to a victim does not count.
func is_travelling(axis: Vector2) -> bool:
	return axis != Vector2.ZERO or (destination.is_finite() and strike.pending < 0)

# A basic attack that keeps the current path and never walks up to anyone.
func attack_in_stride() -> void:
	var victim := arts.pick_in_reach()
	if victim < 0: return
	strike.clear()
	strike.victim = victim
	arts.cast(0)

func skill_title(slot: int) -> String:
	return progress.lessons.lesson_for(String(combat.profile.skill_slots[slot])).title

# Megumi's skills report here once they hit.
func skill_landed(slot: int) -> void:
	practice(slot)
	if progress.record_hit(map_index == 0, combat.profile.skill_slots[slot]): checkpoint()

# Each use against real enemies brings the skill closer to its next level.
func practice(slot: int) -> void:
	if map_index == 0: return
	var id := String(combat.profile.skill_slots[slot])
	var lessons := progress.lessons
	var raised := lessons.practice(id)
	if exp_save_in <= 0: exp_save_in = 1.0
	if not raised: return
	checkpoint()
	var note := "%s lên cấp %d" % [skill_title(slot), lessons.level_for(id)]
	if lessons.level_for(id) == progress.BUILDS.branch_level and not lessons.is_basic(id): note += "  ·  Chọn nhánh trong bảng Kỹ năng"
	hud.shop.notify_player(note)

func live_targets() -> Dictionary:
	var result := {}
	for i in targets.size():
		if targets[i].hp>0: result[i] = targets[i].position
	return result

func auto_skip() -> Dictionary:
	# Do not loop on early respawns or spare enemies during the first forest quest.
	if map_index > FOREST_BOSS or map_index == DETENTION_WING or (in_forest_hunt and progress.forest_complete):
		return {}
	return encounters.settled()

# During the first forest quest Auto passes enemies it no longer needs. One of them may wall off the way.
var blocker := -1

func is_blocking(index: int) -> bool:
	if index < 0 or targets[index].hp <= 0 or not auto_combat.contains(targets[index].position): return false
	return ((targets[index].position - hero.position) / PROJECT).length() < 300.0

# Too close to step back for a clean hit, so swing from here.
func is_pinned() -> bool:
	return movement.blocked and auto_target >= 0 and targets[auto_target].hp > 0 and strike.in_reach(0, hero.position, targets[auto_target].position)

func nearest_target() -> int:
	if auto_enabled and in_forest_hunt and not progress.forest_complete:
		if movement.blocked and blocker < 0: blocker = auto_combat.nearest_target(targets, hero.position)
		if is_blocking(blocker): return blocker
	blocker = -1
	return auto_combat.nearest_target(targets, hero.position, auto_skip() if auto_enabled else {})

func auto_pickup() -> Vector2:
	# Break out first. The drops can wait.
	if is_blocking(blocker): return Vector2.INF
	var point := loot.nearest(hero.position,progress,auto_combat,movement.ground.bodies)
	if is_farm_zone and point.is_finite() and auto_target >= 0:
		var gap: Vector2 = (targets[auto_target].position-hero.position)/PROJECT
		if ((point-hero.position)/PROJECT).length_squared() > gap.length_squared():
			return Vector2.INF
	return point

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
	cancel_route()
	blocker = -1
	if megumi:
		megumi.approaching = false
		megumi.queued_slots.clear()
	if auto_combat.stop(targets, clear_lock):
		destination = Vector2.INF

func toggle_auto() -> void:
	cancel_route()
	if encounters.active == null:
		hud.shop.notify_player("Khu an toàn · Không có mục tiêu.")
		return
	if auto_enabled:
		stop_auto(true)
		return
	queued_skill = 0
	strike.clear()
	approaching = false
	destination = Vector2.INF
	auto_combat.start(targets, hero.position, auto_skip(), encounters.sukuna)

func check_hit() -> void:
	_batch_hit = arts != null or hero.action == 3
	var action := arts.resolve() if arts else combat.resolve_hit(hero, targets, hero.position, movement.facing, 0, null, progress, strike.victim)
	if action >= 0 and not arts: settings.play_confirmed_hit(action)
	if action >= Hero.COMBO_LENGTH: practice(action - 2)
	if combat.take_basic_hit(): practice(0)
	if action >= Hero.COMBO_LENGTH and progress.record_hit(map_index == 0, combat.profile.skill_slots[action - 2]):
		checkpoint()
	_batch_hit = false
	if _checkpoint_after_hit:
		_checkpoint_after_hit = false
		checkpoint()
	if action==5:
		hit_pause = 0.09

func update_targets(dt: float) -> void:
	hurt = maxf(0,hurt-dt)
	safe_time = maxf(0,safe_time-dt)
	# Sprites and nameplates extend up from the feet, so look further below the screen.
	var view := (get_viewport().canvas_transform.affine_inverse() * get_viewport_rect()).grow_individual(260, 60, 260, 420)
	for actor in targets:
		actor.tick(dt,hero.position.y)
		if map_index in [0, Story.JOGO]: continue
		var curse: Encounters.Curse = actor
		var inflicted := 0
		if megumi and megumi.summons.is_bound(curse):
			curse.moving = false
		elif safe_time > 0:
			# Distant patrols continue while the player enters or revives.
			if ((actor.position - hero.position) / PROJECT).length() > 495.0:
				curse.patrol(dt)
			else:
				curse.moving = false
		else:
			inflicted = megumi.pursue_target(curse,dt) if megumi else curse.pursue(dt)
		curse.animate(dt, curse.boss or view.has_point(curse.position))
		if receive_damage(inflicted, curse.position, curse.boss, curse.level, curse.hit_curse_weight, curse): return
	if map_index == Story.JOGO and not director.passing:
		var previous := trial.domain
		var damage := trial.advance(dt,self)
		if trial.domain != previous:
			# The painted domain has its own lighting, separate from the mountain road.
			$Ground.material = null if trial.domain > 0 else ground_grade
			$Ground.queue_redraw()
		for layer in trial_layers: layer.queue_redraw()
		if receive_damage(damage,trial.origin,trial.phase==Trial.Phase.BOSS, zone.encounter.boss_level, 1.0, _trial_attacker()): return
	director.tick(self)
	$Sprite.modulate = Color(1.5,0.55,0.55) if hurt>0.40 else Color.WHITE
	if selected_target >= 0 and (targets[selected_target].hp <= 0 or not auto_combat.contains(targets[selected_target].position)):
		if auto_enabled: destination = Vector2.INF
		auto_combat.select_target(nearest_target() if auto_enabled else -1, targets)
	var respawned := encounters.tick_respawn(dt, auto_target>=0 or acting)
	if (respawned and map_index == 0) or (auto_enabled and auto_target < 0 and (respawned or settings.values.radius > 0)):
		auto_combat.select_target(nearest_target() if auto_enabled else -1, targets)

	if is_farm_zone and auto_enabled and not auto_combat.focus.manual and not acting:
		var nearest := nearest_target()
		if nearest != auto_target:
			destination = Vector2.INF
			auto_combat.select_target(nearest,targets)

# The casts of Jogo's trial only remember where they came from.
func _trial_attacker() -> Encounters.Target:
	var index := auto_combat.focus.nearest(targets, trial.origin)
	return targets[index] if index >= 0 else null

func receive_damage(damage: int, at: Vector2, boss: bool, attacker_level := 0, curse_weight := 0.0, attacker: Encounters.Target = null) -> bool:
	if encounters.active == null or damage<=0 or hurt>0 or hero.vanished(): return false
	combat.engaged = progress.class_stat("chain_window", 2.0)
	if combat.dodges(progress): return false
	combat.reset_chain()
	var buffed := megumi.buff > 0.0 if megumi else hero.buff > 0.0
	var received := combat.incoming(damage, attacker_level if attacker_level > 0 else level, curse_weight, progress, buffed)
	life = maxi(0, life - combat.absorb(received))
	combat.try_shield(life, progress)
	hit_fx.spark(hero.position - Vector2(0, 98), boss)
	hurt = 0.55
	if life==0:
		skills.end_domain()
		if director.sparring():
			director.restart_practice(self)
			return true
		if megumi: megumi.fall()
		if arts: arts.clear()
		revival.begin(self)
		return true
	reflect(received, attacker)
	if megumi:
		megumi.pose.reaction.hit(at.x-hero.position.x,boss)
	else:
		hero.reaction.hit(at.x - hero.position.x, boss, 1.0 - progress.stat("control_resist"))
	return false

# Panda sends part of every blow back. It is not an attack, so it cannot crit or feed other effects.
func reflect(received: int, attacker: Encounters.Target) -> void:
	var share := progress.class_stat("reflect", 0.0)
	if share <= 0.0 or not is_instance_valid(attacker) or attacker.hp <= 0: return
	reflecting = true
	attacker.take_hit(maxi(1, roundi(received * share * (progress.damage_scale if attacker.level > 0 else 1.0))))
	reflecting = false

func move_bonus() -> int:
	var bonus := progress.stat("move_speed")
	if combat.rush > 0.0: bonus = minf(bonus + progress.stat("rush_speed"), Progress.BUILDS.limits["move_speed"])
	if riding(): bonus += progress.wardrobe.mount_speed(progress.collection)
	return roundi(Movement.SPEED * bonus)

# On the mount outside a fight. Any blow, given or taken, gets the hero off it for a few seconds.
func riding() -> bool:
	return _calm >= progress.wardrobe.REMOUNT_DELAY and not dungeons.active and not revival.waiting \
		and progress.wardrobe.mount_speed(progress.collection) > 0.0

# Godot redraws queued items after every physics tick, so a slow frame would draw
# the whole scene several times. Run its ticks together and draw once.
func _physics_process(_dt: float) -> void:
	_pending_ticks += 1

func _process(_dt: float) -> void:
	while _pending_ticks > 0:
		_pending_ticks -= 1
		advance(1.0 / Engine.physics_ticks_per_second)

# These panels take every click, so they must not stay open under the revival panel or a story page.
func close_guides() -> void:
	if hud.handbook.open: hud.handbook.toggle()
	if hud.activities.open: hud.activities.toggle()

func advance(dt: float) -> void:
	settings.tick_combat_audio(dt, hero.buff > 0 and not megumi and not revival.waiting)
	if exp_save_in > 0:
		exp_save_in -= dt
		if exp_save_in <= 0: checkpoint()
	if transition.visible:
		if transition.advance(dt):
			var goal := route_target
			var replay := route_replay
			var instructor := _route_instructor
			transfer(transition.target.area)
			if instructor >= 0: approach_instructor(instructor)
			elif goal >= 0 and goal != map_index: walk_to_zone(goal, replay)
			layout()
			hud.queue_redraw()
		return
	if revival.waiting or director.scene != director.Scene.NONE: close_guides()
	hud.growth.tick(dt)
	hud.refresh(dt)
	hit_fx.tick(dt)
	splash_fx.tick(dt)
	hud.shop.tick(dt)
	if revival.waiting:
		if hero.respawn:
			hero.respawn.advance(hero.rig, dt)
		layout()
		return
	if director.scene != director.Scene.NONE: return
	# The farm of this zone returns once the last page of its chapter is closed. The boss drops stay.
	if director.event_over: load_ground(false, true)
	dungeons.tick(self, dt)
	if hud.bag.open: hud.bag.tick(dt)
	economy.cooldown = maxf(0, economy.cooldown - dt)
	if hit_pause>0:
		hero.freeze_fx += minf(dt,hit_pause)
		hero.queue_redraw()
		hit_pause = maxf(0,hit_pause-dt)
		layout()
		return
	loot.tick(dt)
	_calm = 0.0 if acting or hurt > 0.0 or combat.engaged > 0.0 else _calm + dt
	life = mini(max_life, life + combat.tick(dt, progress, hero.buff > 0.0))
	update_targets(dt)
	if revival.waiting:
		layout()
		$Overlay.queue_redraw()
		return
	auto_potion()
	energy = minf(progress.max_energy, energy + dt * progress.stat("energy_regen"))
	clock += dt
	flash = maxf(0,flash-dt)
	# A finishing attack can clear the movement goal after a gate click.
	if route_target >= 0 and not destination.is_finite() and not acting:
		destination = Zones.next_gate(zones, map_index, route_target).at
	move_player(dt)
	check_hit()
	if map_index != 0:
		var picked_up: bool = not hero.vanished() and loot.collect(hero.position, progress, hud.shop.notify_player, auto_combat)
		var cleared := in_forest_hunt and progress.try_clear_forest(remaining_spawns())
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
	for i in zone.gates.size():
		portals[i].queue_redraw()
		var exit := zone.gates[i]
		if route_target >= 0 and destination.is_finite() and exit.at != destination: continue
		if auto_enabled or dungeons.active or ((hero.position - exit.at) / PROJECT).length() >= 91: continue
		if not zone_locked(exit.destination):
			transition.begin(zones[exit.destination], hud.font)
			break
	layout()
	if dialogue and not in_npc_range(speaker): dialogue = false
	for id in npcs:
		npcs[id].face_player(hero.position)
	$Overlay.queue_redraw()

func move_player(dt: float) -> void:
	var old: Vector2 = hero.position
	var can_control := not (hud.has_browsing_panel() or hud.atlas.visible or dialogue)
	var axis := input_axis() if can_control else Vector2.ZERO
	var attack_pressed := can_control and Input.is_key_pressed(KEY_SPACE)
	var kiting := arts != null and arts.kites and not auto_enabled
	if axis != Vector2.ZERO or (attack_pressed and not (kiting and is_travelling(axis))): stop_auto()
	if arts and arts.kites:
		if can_control: arts.track_run(not auto_enabled and is_travelling(axis), attack_pressed)
		else: arts.forget_press()
	movement.velocity = Vector2.ZERO
	movement.detours = not auto_enabled and strike.pending < 0 and not (megumi and megumi.approaching)
	if megumi:
		megumi.advance(dt, axis, attack_pressed)
		return
	if skills.class_domain.advance(dt): return
	if axis != Vector2.ZERO and (not acting or (arts and arts.feet_free())):
		approaching = false
		direction = axis
		destination = Vector2.INF
		# Steering away from the victim cancels an attack that is still on its way.
		# Whoever attacks on the run steers alone, so any step cancels a basic one.
		if strike.pending >= 0 and strike.victim >= 0:
			if (strike.pending == 0 and arts and arts.kites) or axis.dot(targets[strike.victim].position - hero.position) <= 0.0: strike.clear()
	if not acting:
		if queued_skill>0:
			cast(queued_skill)
			queued_skill = 0
		elif strike.pending > 0: cast(strike.pending)
		elif attack_pressed or strike.pending == 0: cast(0)
		elif arts and arts.is_pressed(): attack_in_stride()
		elif auto_enabled:
			if arts:
				arts.automate()
			elif is_pinned():
				direction = Vector2(1 if targets[auto_target].position.x >= hero.position.x else -1, 0)
				cast(0, true)
			else:
				auto_combat.advance(hero, movement, targets, energy, cast, auto_pickup(), progress.lessons)
	var was_attacking := hero.action >= 0 and hero.action < 6
	hero.attack_speed = progress.stat("attack_speed")
	var on_the_run := arts != null and arts.feet_free() and not auto_enabled and (axis != Vector2.ZERO or destination.is_finite())
	if arts and arts.action >= 0: arts.advance(dt, on_the_run)
	if on_the_run or not arts or arts.action < 0:
		movement.advance(dt, hero, old, axis, not npcs.is_empty(), live_targets, selected_target if selected_target >= 0 else strike.victim, move_bonus(), arts.look() if arts and not auto_enabled else 0.0)
	strike.blocked = strike.pending >= 0 and axis == Vector2.ZERO and hero.position.is_equal_approx(old)
	strike.follow(hero, targets, auto_combat.focus, constrain)
	if was_attacking and hero.action < 0 and not hero.connected: combat.reset_chain()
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

# Textured discs share one batch. draw_circle() uploads a polygon for every call.
func _draw_disc(layer: CanvasItem, center: Vector2, radius: float, color: Color) -> void:
	layer.draw_texture_rect(_disc, Rect2(center - Vector2.ONE * radius, Vector2.ONE * radius * 2.0), false, color)

static func _make_disc() -> GradientTexture2D:
	var disc := GradientTexture2D.new()
	disc.width = 256
	disc.height = 256
	disc.fill = GradientTexture2D.FILL_RADIAL
	disc.fill_from = Vector2(0.5, 0.5)
	disc.fill_to = Vector2(1, 0.5)
	disc.gradient = Gradient.new()
	disc.gradient.offsets = PackedFloat32Array([0.98, 1.0])
	disc.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	return disc

func draw_portal(portal: Node2D, index: int) -> void:
	if index >= zone.gates.size(): return
	var view := get_viewport().canvas_transform.affine_inverse() * get_viewport_rect()
	if not view.grow(270).has_point(portal.position): return
	var target := zone.gates[index].destination
	var locked := zone_locked(target)
	var pulse := 0.5+0.5*sin(clock*3.5)
	portal.modulate = Color("9694a8") if locked else Color.WHITE
	var cream := Color("fff9ce")
	portal.draw_set_transform(Vector2(0, -9.4), 0, Vector2(1, 0.31))
	for j in 8:
		var a := j*TAU/8+clock*0.5
		var v := Vector2.from_angle(a)
		_draw_disc(portal, v*54,5,cream)
		portal.draw_arc(v*20,18,0,TAU,24,cream,3,true)
	# Layer translucent columns and tiny sparks over the metal.
	portal.draw_set_transform(Vector2(0,-58),0,Vector2(0.55,1.35))
	for i in 18:
		_draw_disc(portal, Vector2.ZERO,144-i*6,Color(cream,0.032+pulse*0.018))
	portal.draw_set_transform(Vector2.ZERO)
	for j in 58:
		var t := fmod(clock*(0.37+0.06*(j%5))+j*0.618,1.0)
		var p := Vector2((79-55*t)*sin(j*13.2+clock),-7-207*t+13*cos(j*9.1))
		var light := Color(cream,(1-t)*0.95)
		_draw_disc(portal, p,1+j%3,light)
		if j%5==0:
			portal.draw_line(p-Vector2(6,0),p+Vector2(6,0),light,2)
			portal.draw_line(p-Vector2(0,9),p+Vector2(0,9),light,2)
	var title := zones[target].title
	if locked: title += " · Khóa"
	var anchor := Vector2(-175, -95 if zone.gates[index].bottom_edge else -145)
	var label_pos: Vector2 = (get_viewport().canvas_transform*(portal.position+Vector2(0,anchor.y)))/hud.scale
	if (label_pos.y < 154 and label_pos.x < 425) or (label_pos.y < 207 and label_pos.x > hud.size_ui().x - 330):
		anchor.y = 95
	if gate_label_obscured(title, portal.position + Vector2(0, anchor.y)):
		if anchor.y > 0 or gate_label_obscured(title, portal.position + Vector2(0, 95)): return
		anchor.y = 95
	portal.draw_string_outline(hud.font,anchor,title,HORIZONTAL_ALIGNMENT_CENTER,350,38,9,Color("512925"))
	portal.draw_string(hud.font,anchor,title,HORIZONTAL_ALIGNMENT_CENTER,350,38,Color("fff8ed"))

func gate_label_obscured(title: String, baseline: Vector2) -> bool:
	var canvas := get_viewport().canvas_transform
	var size := hud.font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 38)
	var bounds := Rect2(baseline - Vector2(size.x * 0.5, size.y), size).grow(10)
	var box := Rect2((canvas * bounds.position) / hud.scale, bounds.size * canvas.get_scale() / hud.scale)
	if box.intersects(hud.exp_bar()) or hud.shop.remaining > 0 and box.intersects(hud.shop.notice()): return true
	if hud.expanded and box.intersects(hud.quest_panel.PANEL): return true
	var social := hud.quest_panel.PANEL
	social.position += hud.quest_panel.social_offset(hud)
	if hud.quest_panel.social_open and box.intersects(social): return true
	for center in [hud.auto_center(), hud.target_center()]:
		if box.intersects(Rect2(center - hud.AUTO_SIZE * 0.5, hud.AUTO_SIZE)): return true
	for slot in bindings.SKILL_SLOTS + 1:
		var center := hud.skill_center(slot)
		if center.distance_to(center.clamp(box.position, box.end)) < hud.skill_radius(slot) + 7: return true
		if box.intersects(hud.key_rect(slot)): return true
	for i in 2:
		if box.intersects(hud.shortcuts.potion(hud, i)): return true
	return false

func draw_teacher() -> void:
	if flash>0: $Overlay.draw_rect(Rect2(Vector2.ZERO,map_size),Color(0.76,0.98,1,flash*2))
	hud.draw_names($Overlay)
