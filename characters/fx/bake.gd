# Rebuild pixel effects with godot --headless --script res://characters/fx/bake.gd
extends SceneTree

const DASH := [0x48162fff, 0xb1284aff, 0xff6285ff, 0xffebd6ff]
const STORM := [0x231641ff, 0x5b3599ff, 0xd893ffff, 0xffeffaff]
const TIDE := [0x082680ff, 0x0071daff, 0x12decaff, 0xe4ffffff]
const BLOOM := [0x712043ff, 0xe14b72ff, 0xffb561ff, 0xfff4d6ff]
const SIZE := Vector2i(336, 152)
var tile: Image
var rng := RandomNumberGenerator.new()

func _initialize() -> void:
	for effect in ["dash", "tide", "storm", "bloom", "aura"]:
		var sheet := Image.create(SIZE.x * 4, SIZE.y * 4, false, Image.FORMAT_RGBA8)
		for frame in 16:
			tile = Image.create(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8)
			rng.seed = 2731
			var t := frame / 16.0
			match effect:
				"dash": dash(t)
				"tide": tide(t)
				"storm": storm(t)
				"bloom": bloom(t, false)
				"aura": bloom(t, true)
			sheet.blit_rect(tile, Rect2i(Vector2i.ZERO, SIZE), Vector2i(frame % 4, frame / 4) * SIZE)
		if sheet.save_png("res://characters/fx/" + effect + ".png") != OK:
			quit(1)
			return
	quit()

func dot(p: Vector2, radius: int, ink: int) -> void:
	var point := Vector2i(p.round()) + SIZE / 2
	for dy in range(-radius, radius + 1):
		var w := radius - absi(dy)
		var line := Rect2i(point.x - w, point.y + dy, w * 2 + 1, 1)
		if line.intersects(Rect2i(Vector2i.ZERO, SIZE)):
			tile.fill_rect(line.intersection(Rect2i(Vector2i.ZERO, SIZE)), Color.hex(ink))

func stroke(path: Array, width: int, palette: Array) -> void:
	for k in 4:
		for i in range(1, path.size()):
			var a: Vector2 = path[i - 1]
			var b: Vector2 = path[i]
			var steps := maxi(1, ceili(a.distance_to(b)))
			for j in steps:
				var f := float(j) / steps
				var u := (i - 1 + f) / (path.size() - 1)
				var size := roundi((width - k * 1.4) * pow(sin(PI * u), 0.6))
				if size >= 0 and (k == 0 or size > 0 or u > 0.12 and u < 0.88):
					dot(a.lerp(b, f), size, palette[k])

func star(p: Vector2, n: int, colors: Array) -> void:
	dot(p, n, colors[1])
	for i in range(-n*2, n*2+1):
		dot(p + Vector2(0, i), 0, colors[2])
		dot(p + Vector2(i, 0), 0, colors[2])
	dot(p, maxi(0,n-1), colors[3])

func dash(t: float) -> void:
	var power := sin(PI * t)
	for i in 9:
		var y := -28 + i * 8
		var x := 12 - rng.randf_range(0, 50) - 76 * t
		var length := rng.randf_range(54, 135) * power
		stroke([Vector2(x-length,y+3), Vector2(x-0.28*length,y), Vector2(x,y)], 2+i%3, DASH)
	for side in [-1, 1]:
		var curve := []
		for i in 30:
			var f := i / 29.0
			curve.append(Vector2(-150 + f * 176 - 85*t, side*(40 - 21*sin(f*PI)) + 5))
		stroke(curve, 4, DASH)
	for i in 18:
		star(Vector2(rng.randf_range(-110,32) - 70*t, rng.randf_range(-39,46)), 1+i%2, DASH)

func tide(t: float) -> void:
	for j in 3:
		var wave := []
		for i in 110:
			var x := i * 2.5 - 137
			wave.append(Vector2(x, (j-1)*11 + sin(x*0.066 - TAU*t + j)*9))
		stroke(wave, 7-j, TIDE)
	for i in 46:
		var x := rng.randf_range(-145,132)
		var y := rng.randf_range(14,45) * (-1 if i%2 else 1)
		dot(Vector2(x - 16*t, y*sin(PI*t)), i%3+1, TIDE[1])
		dot(Vector2(x - 16*t, y*sin(PI*t)-1), i%3, TIDE[3])

func storm(t: float) -> void:
	var reach := smoothstep(-0.1,0.32,t)
	for i in 28:
		var d := Vector2.from_angle(rng.randf_range(0,TAU))
		var p := d * (16 + rng.randf_range(40,110)*t)
		stroke([p, p+d*9, p+d*15], 2, STORM)
	rng.seed = 249 + floori(t*8)
	for j in 3:
		var path := []
		for i in 23:
			var u := i / 22.0
			var x := (u-0.5)*314 * reach
			var y := 0.29*x + (rng.randf_range(-10,10) + 18*(j-1)*sin(10*u+t*12))*sin(PI*u)
			var p := Vector2(x,y)
			path.append(p)
			if i%5==2:
				var v := Vector2(10 if x>0 else -10, 12 if i%2 else -12)
				stroke([p,p+v,p+v*1.5-Vector2(8,0),p+v*2.4], 2, STORM)
				star(p, 3, STORM)
		stroke(path, 3 if j<2 else 6, STORM)

func bloom(t: float, loop: bool) -> void:
	var radius := 34.0 if loop else 12+99*smoothstep(0,0.8,t)
	var base := Vector2(0,44)
	for j in 5:
		var arc := []
		for i in 50:
			var angle := (j + i/56.0)*TAU/5 + TAU*t
			arc.append(base + Vector2(cos(angle),sin(angle)*0.25)*radius)
		stroke(arc, 2 if loop else 4, BLOOM)
		star(arc[0], 2 if loop else 4, BLOOM)
	for i in (13 if loop else 38):
		var f := fmod(t + rng.randf(), 1.0) if loop else t
		var angle := TAU*(f + i*0.618)
		var x := (radius+8)*cos(angle)
		var y := 45.0 - f*rng.randf_range(60,123)
		var pos := Vector2(x,y)
		if i%4==0:
			star(pos, 2, BLOOM)
		else:
			var dir := Vector2.from_angle(angle)*2
			dot(pos, 2, BLOOM[1])
			dot(pos+dir, 1, BLOOM[2])
			dot(pos-dir, 1, BLOOM[2])
			dot(pos, 0, BLOOM[3])
