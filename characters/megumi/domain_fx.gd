extends Node2D

const Surge := preload("res://characters/megumi/surge.gd")

const HOUND := preload("res://characters/megumi/hound_run_atlas.tres")
const WATER := """
shader_type canvas_item;
render_mode unshaded;

uniform float seconds;
uniform float beat;
uniform float spread;

void fragment() {
	vec2 p = (UV - .5) * 2.24;
	float radius = length(p);
	float current = sin(9.0 * p.x + 4.0 * p.y - seconds * 2.7);
	float swell = sin(15.0 * p.y + 7.0 * p.x + current * 2.0 + seconds * 3.2);
	float chop = sin(39.0 * p.y - 12.0 * p.x + swell * 2.0 - seconds * 4.3);
	float water = radius + (.043 * current + .026 * swell + .013 * chop) * radius;
	float depth = spread - water;
	float mask = smoothstep(-.036, .08, depth);

	// Broken horizontal reflections meet the swell coming out of the shadows.
	float streak = sin(105.0 * p.y + 2.8 * swell + 1.3 * chop + seconds * 5.0);
	float glints = smoothstep(.86, 1.0, streak) * smoothstep(.25, .96, current - chop * .4);
	float crest = fract(3.0 * water - beat);
	float highlights = smoothstep(.62, .99, swell * .7 + chop * .5);
	float ripple = (1.0 - smoothstep(.0, .09, abs(crest - .5))) * highlights;
	float bank = (1.0 - smoothstep(.0, .14, abs(depth - .075))) * (.5 + .5 * swell);
	float surge = (1.0 - smoothstep(.0, .48, beat)) * (1.0 - smoothstep(.04, .81, radius));
	float shine = .065 + bank * .68 + ripple * .49 + glints * .54 + surge * .49;
	vec3 ink = vec3(.009, .017, .041);
	vec3 teal = vec3(.0, .42, .44);
	vec3 jade = vec3(.23, 1.0, .82);
	vec3 color = mix(ink, teal, smoothstep(.0, .94, shine));
	color = mix(color, jade, smoothstep(.53, 1.15, shine));
	COLOR = vec4(color, COLOR.a * mask * (.78 + .06 * swell + .08 * highlights));
}
"""

var _surface := ColorRect.new()
var _flow := ShaderMaterial.new()
var _shadow := preload("res://characters/megumi/shadow_fx.gd").new()
var _extent := Vector2.ZERO
var _age := 0.0
var _surge := 0.0
var _banks := [Surge.new(), Surge.new()]
var _last := false

func _init() -> void:
	z_index = -2
	texture_filter = TEXTURE_FILTER_LINEAR
	_flow.shader = Shader.new()
	_flow.shader.code = WATER
	_surface.material = _flow
	_surface.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_surface.show_behind_parent = true
	add_child(_surface)
	for surge in _banks:
		add_child(surge)
		surge.show_behind_parent = false
	hide()

func sync(center: Vector2, radius: float, left: float, duration: float, projection: Vector2, pulse_age: float) -> void:
	if left <= 0.0 or radius <= 0.0:
		if visible:
			hide()
			_age = 0.0
			_extent = Vector2.ZERO
			queue_redraw()
		return
	position = center
	var age := maxf(0.0, duration - left)
	var extent := projection * radius
	if visible and _age == age and _extent == extent: return
	if _extent != extent:
		_extent = extent
		_surface.size = extent * 2.24
		_surface.position = -_surface.size * .5
	_age = age
	var fade := smoothstep(0.0, .52, left)
	var spread := lerpf(.12, 1.0, smoothstep(0.0, .36, age)) * lerpf(.69, 1.0, fade)
	_flow.set_shader_parameter("spread", spread)
	_flow.set_shader_parameter("seconds", age)
	# Splash once on opening, then only on the combat clock's actual damage ticks.
	_surge = minf(age, pulse_age)
	_flow.set_shader_parameter("beat", _surge)
	_last = age > duration - 1.1
	var heat := 1.0 - smoothstep(0.06, 0.67, _surge)
	for i in 2:
		var shore := Vector2(_extent.x * (1.0 if i == 0 else -1.0) * 0.72, -_extent.y * 0.16)
		var lift := Vector2(1.13, 1.43) * (1.21 if _last or _age < 0.7 else 1.0)
		_banks[i].pulse(shore, age + i * 0.43, lift, heat)
	modulate.a = fade
	show()
	queue_redraw()

func _draw() -> void:
	if _extent.x <= 0.0: return
	var size := minf(_extent.x, 520.0)
	if _surge < .64:
		_shadow.emerge(self, Vector2.ZERO, _surge * 1.55, size * (.42 if _age == _surge else .26))
		_breaking_wave()
	var flow := _age - .28
	if flow <= 0.0: return
	for i in 5:
		var cycle := flow * .64 - (i * 2 % 5) * .2
		if cycle < 0.0: continue
		var t := fposmod(cycle, 1.0)
		if t < .005 or t * 1.45 >= 1.0: continue
		var angle := i * TAU / 5.0 + _age * .23
		var at := _extent * Vector2.from_angle(angle) * (.58 + t * .23)
		var height := size * (.12 + .045 * sin(i * 4.2)) * smoothstep(.0, .12, t)
		_shadow.emerge(self, at, t * 1.45, height)
	_draw_echo(fposmod(flow, 2.0) * .5, 1.0)
	if flow >= 1.0:
		_draw_echo(fposmod(flow - 1.0, 2.0) * .5, -1.0)

func _breaking_wave() -> void:
	var rise := smoothstep(0.0, 0.42, _surge)
	var heat := 1.0 - smoothstep(0.12, 0.64, _surge)
	var wave: Surge = _banks[0]
	wave.ring(self, Vector2.ZERO, _extent * (0.12 + 0.88 * rise), _age * 3.3, heat, 23 if _last else 15)
	var count := 15 if _last or _age < 0.7 else 10
	for i in count:
		var ray := Vector2.from_angle(i * TAU / count + _age * 0.8)
		var at := ray * _extent * (0.55 + rise * 0.36)
		var crest := at + Vector2(ray.x * 33, -180 - 84 * sin(i * 3.7)) * (0.3 + 0.7 * sin(_surge * PI / 0.64))
		wave.ribbon(self, at, at + Vector2(0, -125), crest + Vector2(88 * ray.x, -55), crest, 17 * heat, heat)
		_shadow.sweep(self, at, crest, 36.0 * ray.x, 17.0, Color(Surge.MIST, heat))

func _draw_echo(t: float, side: float) -> void:
	# Submerge the feet and then the whole silhouette at either end of the wake.
	var rise := smoothstep(.0, .21, t) * (1.0 - smoothstep(.71, 1.0, t))
	if rise < .02: return
	var at := _extent * Vector2(side * (t - .5) * 1.34, side * (.32 + .16 * sin(PI * t)))
	var frame: int = floori(t * 40.0) % HOUND.frame_rects.size()
	var src := Rect2(HOUND.frame_rects[frame])
	var dst: Rect2 = HOUND.frame_destination(frame, Vector2.ZERO, minf(1.0, _extent.x / 620.0))
	src.size.y *= .86 * rise
	dst.size.y *= .86 * rise
	dst.position.y = -dst.size.y
	draw_set_transform(at, 0, Vector2(side, .75))
	draw_texture_rect_region(HOUND.texture, dst, src, Color(.15, .94, .84, .72 * rise))
	draw_set_transform(Vector2.ZERO)
	_shadow.paint(self, 0, at, Vector2(1.36, .59) * dst.size.x, .84 * rise)
