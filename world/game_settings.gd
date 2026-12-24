extends Node

const Gear := preload("res://world/hunt_equipment.gd")
const DEFAULTS := {"effects": 60, "music": 25, "screen": 0, "radius": 0, "hp": 0, "ce": 0, "yen": true, "gear": true, "materials": true,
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
	music.volume_linear = options.music / 100.0
	effects.volume_linear = options.effects / 100.0
	for player in impacts: player.volume_linear = effects.volume_linear

func play_effect(sound: AudioStream = preload("res://world/audio/select.wav")) -> void:
	_play(effects, sound)

func play_impact(on_post: bool, heavy: bool) -> void:
	if effects.volume_linear <= 0: return
	var player := impacts[next_impact]
	next_impact = (next_impact + 1) % impacts.size()
	player.pitch_scale = PITCH[next_impact]
	_play(player, POST[int(heavy)] if on_post else PUNCH[int(heavy)])

func _play(player: AudioStreamPlayer, sound: AudioStream) -> void:
	if player.volume_linear <= 0: return
	player.stream = sound
	if DisplayServer.get_name() != "headless": player.play()

func save(options: Dictionary) -> bool:
	var file := ConfigFile.new()
	for key in DEFAULTS: file.set_value("options", key, options[key])
	if file.save(path) != OK: return false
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
