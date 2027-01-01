extends RefCounted

const TesterPanel := preload("res://world/ui/dev_tester_panel.gd")
const Progress := preload("res://world/progression/hunt_progress.gd")
const MAX_YEN := 0x7fffffff

var is_invulnerable := false
var _stage: CampusGame
var _panel: TesterPanel
var _map_names := PackedStringArray()


func _init(stage: CampusGame) -> void:
	_stage = stage


func handle(event: InputEvent) -> bool:
	if not event is InputEventKey or not event.pressed or event.echo: return false
	if is_open() and event.keycode in [KEY_F10, KEY_ESCAPE]:
		_panel.close()
		return true
	if event.keycode != KEY_F10 or _stage.transition.visible: return false
	_open()
	return true


func is_open() -> bool:
	return _panel != null and _panel.is_open()


func _open() -> void:
	if not _panel: _build_panel()
	# All checkpoint callers, including rewards and transactions, stay in memory from here on.
	_stage.save.is_session_only = true
	_panel.open(_map_names, _stage.map_index, _stage.level, _points(), _stage.progress.yen,
		is_invulnerable, _can_replay())


func _build_panel() -> void:
	_panel = TesterPanel.new()
	_panel.teleport_requested.connect(_teleport)
	_panel.replay_requested.connect(_replay)
	_panel.level_requested.connect(_set_level)
	_panel.stats_requested.connect(_set_points)
	_panel.yen_requested.connect(_set_yen)
	_panel.refill_requested.connect(_refill)
	_panel.invulnerability_requested.connect(_set_invulnerable)
	_panel.cooldown_reset_requested.connect(_reset_cooldowns)
	for zone in _stage.zones:
		_map_names.append(zone.title)
	_stage.add_child(_panel)


func _points() -> Dictionary[String, int]:
	var points := _stage.progress.allocated.duplicate()
	points["free_points"] = _stage.progress.free_points
	return points


func _can_replay() -> bool:
	if _stage.dungeons.active: return false
	var story := _stage.progress.story
	return story.fight_at(_stage.map_index, true) != null or (
		_stage.map_index == _stage.Story.JOGO and story.completed(_stage.map_index))


func _teleport(area: int) -> void:
	if not is_open() or area < 0 or area >= _stage.zones.size(): return
	if _stage.dungeons.active:
		_panel.set_status("Hãy rời phó bản hoặc hoạt động trước khi dịch chuyển.")
		return
	_jump(area, false)


func _replay() -> void:
	if not is_open() or not _can_replay(): return
	_jump(_stage.map_index, true)


func _jump(area: int, replay: bool) -> void:
	var hud := _stage.hud
	hud.reveal_combat_prompt()
	_stage.close_guides()
	if hud.lessons.open: hud.lessons.toggle()
	if hud.forge.open: hud.forge.toggle()
	if hud.options.open: hud.options.close(hud, false)
	_stage.revival.waiting = false
	_stage.revival.message = ""
	_stage.jump_to(area, Vector2.INF, replay)
	_stage.layout()
	hud.queue_redraw()
	_panel.close()
	hud.shop.notify_player(("Đánh lại  ·  " if replay else "Đã tới  ·  ") + _stage.zone.title)


func _set_level(level: int) -> void:
	if not is_open() or level < 1 or level > Progress.GROWTH.MAX_LEVEL: return
	var progress := _stage.progress
	if level != progress.level:
		progress.level = level
		progress.exp = 0
		progress.exp_cents = 0
		progress.lessons.reached_level = level
		_sync_build()
	_panel.set_status("Cấp nhân vật  ·  %d" % level)


func _set_points(points: Dictionary[String, int]) -> void:
	if not is_open(): return
	if not Progress.valid_points(points, _stage.progress.earned_points):
		_panel.set_status("Tổng điểm tiềm năng tối đa là %d." % _stage.progress.earned_points)
		return
	_stage.progress.allocated.assign(points)
	_sync_build()
	_panel.update_points(_points())
	_panel.set_status("Đã áp dụng điểm tiềm năng.")


func _sync_build() -> void:
	_stage.sync_equipment_stats()
	_stage.combat.shield = 0
	_stage.combat.rush = 0.0
	_stage.combat.reset_chain()
	_stage.hud.queue_redraw()


func _set_yen(yen: int) -> void:
	if not is_open() or yen < 0 or yen > MAX_YEN: return
	_stage.progress.yen = yen
	_panel.set_status("Đã chỉnh số Yên.")


func _refill() -> void:
	if not is_open(): return
	if _stage.revival.waiting:
		_panel.set_status("Hãy hồi sinh hoặc dịch chuyển trước.")
		return
	_stage.life = _stage.max_life
	_stage.energy = _stage.progress.max_energy
	_stage.hud.queue_redraw()
	_panel.set_status("Đã hồi đầy HP và chú lực.")


func _set_invulnerable(enabled: bool) -> void:
	if not is_open(): return
	is_invulnerable = enabled
	_panel.set_status("Đã bật bất tử." if enabled else "Đã tắt bất tử.")


func _reset_cooldowns() -> void:
	if not is_open(): return
	_stage.hero.cooldowns.fill(0.0)
	_stage.spirit_delays.fill(0.0)
	_stage.skills.class_domain.cooldown = 0.0
	_stage.hud.queue_redraw()
	_panel.set_status("Đã xóa thời gian hồi kỹ năng và Lãnh địa.")
