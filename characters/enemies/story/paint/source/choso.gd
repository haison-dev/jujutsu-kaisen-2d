extends "res://characters/enemies/story/paint/source/atlas.gd"

# A crimson dragonfly spirit. The paired vanes line up with the projectile at release.
const RUBY := "url(#ruby)"
const WING := "url(#wing)"
const DARK := "url(#dark)"
const FIRE := "#ff5e50"
const AMBER := "#ffc463"
const PEARL := "#fff6bd"
const POSES := [
	[0, 0, 0, 0, 0, 0], [7, -16, -7, -13, 8, -12], [-6, 12, 4, 22, -4, 9],
	[18, 22, -12, -19, 23, -22], [-27, -13, 7, 12, -14, 16], [-7, 16, 2, 18, -4, 8],
]

func display_scale() -> float:
	return 0.68

func paint(frame: int) -> String:
	var p: Array = POSES[frame]
	var art := shade("ruby", "#ffbd64", "#fa4550", "#a01949")
	art += shade("wing", "#ffb96f", "#e65961", "#903766")
	art += shade("dark", "#504064", "#33213b", "#231a38")
	var root := Vector2(232+p[0], 252+p[1])
	art += place(_wing(false), root.x-18, root.y-36, -112 - 0.38*p[3], 0.68, 0.71)
	art += place(_wing(false), root.x-4, root.y-21, -75 + 0.45*p[3], 0.87, 0.78)
	art += place(_tail(p[5]), root.x+25, root.y+30, p[2])
	art += place(_bow(false, frame), root.x-65, root.y+12, -p[4], 0.71, 0.71)
	art += place(_body(frame), root.x, root.y, p[2])
	art += place(_wing(true), root.x+21, root.y-39, -26+p[3])
	art += place(_wing(true), root.x+31, root.y-21, 6+p[3], 0.92, 0.85)
	art += place(_bow(true, frame), root.x-13, root.y+28, p[4])
	if frame == 3:
		for i in 3:
			art += oval(root.x - 154 - i*14, root.y + 7 - i*17, 9-i, 13-i, FIRE)
	if frame == 4:
		art += place(shape("M0 -16L-85 0L0 19L-21 3Z", FIRE, 4), root.x-101, root.y+15)
		art += place(shape("M0 -7L-73 1L0 8L-14 2Z", PEARL), root.x-101, root.y+15)
	return place(art, 32, 47, 0, 0.88, 0.91)

func _wing(near: bool) -> String:
	var wing := shape("M-11 18Q34 -19 85 -41L170 -78L263 -81L233 -51L244 -49L178 -4L84 24L0 26Z", WING if near else DARK, 6)
	wing += shape("M7 17L56 -11L128 -35L104 -20L194 -49L158 -29L197 -22L137 -9L65 8L27 25Z", "#992448" if near else "#6c3259")
	wing += shape("M27 15L130 -23L91 9L134 -1L47 22Z", AMBER if near else FIRE, 3)
	wing += line("M8 11L85 -36L171 -67L242 -75M67 -26L97 -19L146 -57M139 -30L180 -61L218 -61", "#fff3ab" if near else "#bd5970", 3)
	wing += line("M32 5L93 -12L202 -54M144 -32L132 -1M180 -46L174 -7M201 -50L207 -26", INK, 3)
	wing += shape("M218 -69L233 -55L250 -76Z", INK)
	return wing

func _tail(bend: int) -> String:
	var art := ""
	var pivot := Vector2.ZERO
	for i in 5:
		var angle := 20.0 + i * 19.0 + bend * i * 0.38
		var scale := 1.0 - 0.07*i
		var ring := shape("M-17 0L-7 -26L46 -19L62 0L48 17L-1 19Z", DARK, 6)
		ring += shape("M-4 -18L33 -25L44 -14L56 -7L31 7L4 4Z", RUBY, 4)
		ring += line("M33 -15L26 9", AMBER, 4)
		art += place(ring, pivot.x, pivot.y, angle, scale, scale)
		pivot += Vector2.from_angle(deg_to_rad(angle)) * 51.0 * scale
	var barb := shape("M27 -14L18 19L-17 30L0 21L-38 28L-79 13L-36 -14L-11 -11Z", RUBY, 5)
	barb += shape("M-53 10L-26 1L7 3L-19 13Z", PEARL)
	return art + place(barb, pivot.x, pivot.y, -15 + bend)

func _body(frame: int) -> String:
	var art := shape("M-74 -55L-13 -104L32 -70L92 -25L76 24L28 66L-40 59L-99 -10Z", DARK, 7)
	for i in 3:
		var band := shape("M-26 42L-9 -7L27 -41L51 -24L34 -8L7 21L4 43Z", RUBY, 4)
		band += shape("M-9 16L-1 -6L29 -31L21 -12Z", AMBER)
		art += place(band, 12 - i * 18, 14 - i * 19, i * 6)
	var mask := shape("M-139 34L-133 -36L-105 -64L-89 -106L-52 -63L8 -87L-13 -48L1 -21L-26 21L-77 39L-108 74Z", DARK, 7)
	mask += shape("M-132 14L-133 -34L-100 -63L-53 -37L-58 -3L-82 28L-120 36Z", RUBY, 6)
	mask += shape("M-134 -17L-104 -49L-75 -40L-112 -32Z", AMBER)
	mask += shape("M-132 -11L-65 -23L-91 6L-117 13Z", INK, 4)
	mask += shape("M-125 -8L-76 -18L-104 2L-119 4Z", PEARL if frame != 3 else FIRE)
	mask += shape("M-92 -81L-54 -51L-7 -82L-34 -32L-63 -35Z", RUBY, 4)
	mask += shape("M-120 31L-70 15L-89 48L-106 61Z", AMBER, 4)
	mask += line("M-49 -6L-28 -16M-56 9L-34 -1", AMBER, 4)
	return art + mask

func _bow(near: bool, frame: int) -> String:
	var grip := shape("M-3 -24L48 19L25 53L-42 47L-98 15L-76 -7L-29 5Z", DARK, 6)
	grip += shape("M-68 7L-17 8L5 -14L32 15L12 30L-34 31Z", RUBY, 5)
	grip += line("M-37 17L-18 19L13 4", AMBER, 5)
	var bow := shape("M20 4L0 -48L35 -106L13 -70L44 -90L13 -10L8 6L37 72L64 114L20 94L-7 62L-28 9Z", RUBY, 6)
	bow += shape("M-11 8L8 -32L-1 10L29 77L4 55Z", PEARL)
	bow += oval(-5,6,18,18,INK) + oval(-5,6,12,12,AMBER)
	bow += oval(-8,6,7,7,PEARL)
	var reach := -112 if frame == 4 else -87
	return grip + place(bow, reach, 7, -8 if near else 7, 1.0, 1.0 if near else 0.72)
