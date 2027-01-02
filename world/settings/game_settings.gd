extends Node

const Gear := preload("res://world/equipment/hunt_equipment.gd")
const DEFAULTS := {"effects": 60, "music": 25, "screen": 0, "radius": 0, "hp": 50, "ce": 30, "yen": true, "gear": true, "materials": true,
	"salvage_tier": -1, "salvage_keep": 0}
const SIZES := [Vector2i.ZERO, Vector2i(960,540), Vector2i(1280,720), Vector2i(1600,900), Vector2i(1920,1080)]
const SCREENS := ["Toàn màn hình", "960 × 540", "1280 × 720", "1600 × 900", "1920 × 1080"]
var values := DEFAULTS.duplicate()
var max_radius: int
var path: String
var music := AudioStreamPlayer.new()
var effects := AudioStreamPlayer.new()
const PUNCH := [preload("res://world/audio/impact.wav"), preload("res://world/audio/heavy.wav")]
const POST := [preload("res://world/audio/post.wav"), preload("res://world/audio/post_heavy.wav")]
var impacts: Array[AudioStreamPlayer] = []
const PITCH := [1.03, 0.97, 1.0]
var next_impact := 0
const SWING := preload("res://world/audio/swing.wav")
const CAST := [SWING, SWING, SWING, preload("res://characters/yuji/audio/rush.wav"),
	preload("res://characters/yuji/audio/double_wind.wav"), preload("res://characters/yuji/audio/flash_wind.wav"),
	preload("res://world/audio/charge.wav")]
const SHOUT := preload("res://characters/yuji/audio/yuji_shout.wav")
var wind := AudioStreamPlayer.new()
var burst := AudioStreamPlayer.new()
var voice := AudioStreamPlayer.new()
var boss_voice := AudioStreamPlayer.new()
var aura := AudioStreamPlayer.new()
var _voice_rest := 0.0
var _duck_left := 0.0
var _music_gain := 0.0
var _aura_gain := 0.0

func setup(save_path: String, dimensions: Vector2) -> void:
	path = save_path.get_basename() + "_settings.cfg"
	max_radius = ceili(dimensions.length() / 100.0) * 100
	var file := ConfigFile.new()
	if file.load(path) == OK:
		for key in DEFAULTS:
			var value = file.get_value("options", key, DEFAULTS[key])
			if typeof(value) != typeof(DEFAULTS[key]): continue
			if value is int:
				var limit := max_radius if key == "radius" else (SIZES.size()-1 if key == "screen" else 100)
				var minimum := 0
				if key == "salvage_tier":
					minimum = -1
					limit = Gear.RARITIES.size() - 1
				elif key == "salvage_keep": limit = Gear.AFFIXES.maximums.size()
				if value < minimum or value > limit: continue
			values[key] = value
	add_child(music)
	add_child(effects)
	for player in [wind, burst, voice, boss_voice, aura]:
		add_child(player)
	for i in PITCH.size():
		var player := AudioStreamPlayer.new()
		add_child(player)
		impacts.append(player)
	music.stream = preload("res://world/audio/theme.ogg")
	set_audio(values)
	if DisplayServer.get_name() != "headless":
		music.play()
		apply_screen()

func set_audio(options: Dictionary) -> void:
	_music_gain = options.music / 100.0
	effects.volume_linear = options.effects / 100.0
	if options.effects == 0:
		_duck_left = 0.0
		_voice_rest = 0.0
		_aura_gain = 0.0
		for player in [wind, burst, voice, aura]:
			player.stop()
		set_sukuna_windup(false)
		aura.stream = null
	music.volume_linear = _music_gain * (db_to_linear(-4.0) if _duck_left > 0 else 1.0)
	wind.volume_linear = effects.volume_linear
	voice.volume_linear = effects.volume_linear * 0.81
	boss_voice.volume_linear = voice.volume_linear
	burst.volume_linear = effects.volume_linear * 0.78
	aura.volume_linear = effects.volume_linear * _aura_gain
	for player in impacts:
		player.volume_linear = effects.volume_linear * 0.88
		if options.effects == 0: player.stop()

func play_effect(sound: AudioStream = preload("res://world/audio/select.wav")) -> void:
	_play(effects, sound)

func play_attack(action: int) -> void:
	wind.pitch_scale = PITCH[action] if action < 3 else 1.0
	_play(wind, CAST[mini(action, CAST.size() - 1)])
	match action:
		3: _shout(SHOUT)
		4: _shout(preload("res://characters/yuji/audio/yuji_counter.wav"))
		6: _shout(preload("res://characters/yuji/audio/yuji_ready.wav"))

func _shout(line: AudioStream) -> void:
	if _voice_rest > 0.0 or voice.volume_linear <= 0: return
	_play(voice, line)
	_voice_rest = 1.65

func set_sukuna_windup(active: bool) -> void:
	if active:
		_play(boss_voice, preload("res://characters/enemies/story/sukuna_cry.wav"))
	else:
		boss_voice.stop()
		boss_voice.stream = null

# This event fires once per successful attack, even when a rush hits several targets.
func play_confirmed_hit(action: int) -> void:
	if effects.volume_linear <= 0: return
	match action:
		2: _shout(SHOUT)
		3: _play(burst, preload("res://characters/yuji/audio/rush_burst.wav"))
		5:
			_duck_left = 0.25
			music.volume_linear = _music_gain * db_to_linear(-4.0)
			_play(burst, preload("res://characters/yuji/audio/flash.wav"))
			_shout(preload("res://characters/yuji/audio/yuji_strike.wav"))

func play_echo() -> void:
	_play(burst, preload("res://world/audio/echo.wav"))

func tick_combat_audio(dt: float, buff_active: bool) -> void:
	_voice_rest = maxf(0.0, _voice_rest - dt)
	if _duck_left > 0.0:
		_duck_left = maxf(0.0, _duck_left - dt)
		if _duck_left == 0.0: music.volume_linear = _music_gain
	var active := buff_active and effects.volume_linear > 0
	if not active and aura.stream == null: return
	_aura_gain = move_toward(_aura_gain, 1.0 if active else 0.0, dt / 0.15)
	aura.volume_linear = effects.volume_linear * _aura_gain
	if active and aura.stream == null:
		_play(aura, preload("res://world/audio/aura.wav"))
	elif _aura_gain == 0.0:
		aura.stop()
		aura.stream = null

func play_impact(on_post: bool, heavy: bool, cross := false) -> void:
	if effects.volume_linear <= 0: return
	var player := impacts[next_impact]
	next_impact = (next_impact + 1) % impacts.size()
	player.pitch_scale = PITCH[next_impact]
	var sound: AudioStream = POST[int(heavy)] if on_post else PUNCH[int(heavy)]
	if cross and not heavy and not on_post:
		sound = preload("res://world/audio/cross.wav")
	_play(player, sound)

func _play(player: AudioStreamPlayer, sound: AudioStream) -> void:
	if player.volume_linear <= 0: return
	player.stream = sound
	if DisplayServer.get_name() != "headless": player.play()

# Options and key bindings share this file, so each write keeps the other section.
func write_section(section: String, entries: Dictionary) -> Error:
	var file := ConfigFile.new()
	if file.load(path) != OK: file.clear()
	for key in entries: file.set_value(section, key, entries[key])
	var temporary := path + ".tmp"
	var result := file.save(temporary)
	if result != OK: return result
	return DirAccess.rename_absolute(temporary, path)

func read_section(section: String) -> Dictionary:
	var file := ConfigFile.new()
	var entries := {}
	if file.load(path) != OK or not file.has_section(section): return entries
	for key in file.get_section_keys(section): entries[key] = file.get_value(section, key)
	return entries

func save(options: Dictionary) -> bool:
	var entries := {}
	for key in DEFAULTS: entries[key] = options[key]
	if write_section("options", entries) != OK: return false
	var resize: bool = options.screen != values.screen
	values.assign(options)
	set_audio(values)
	if resize: apply_screen()
	return true

func apply_screen() -> void:
	if DisplayServer.get_name() == "headless": return
	var window := get_window()
	if values.screen == 0:
		window.mode = Window.MODE_FULLSCREEN
		return
	var area := DisplayServer.screen_get_usable_rect(window.current_screen)
	var size: Vector2i = SIZES[values.screen]
	var fit := minf(1.0, minf(float(area.size.x-16)/size.x, float(area.size.y-48)/size.y))
	size = Vector2i(Vector2(size)*fit)
	# Leaving fullscreen first restores the project size. If that fills the screen,
	# Windows goes to exclusive fullscreen and ignores the new size, so cap it.
	window.max_size = size
	window.mode = Window.MODE_WINDOWED
	window.max_size = Vector2i.ZERO
	window.size = size
	window.position = area.get_center() - window.size / 2
