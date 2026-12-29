extends "res://characters/enemies/story/paint/source/atlas.gd"

# A porcelain scorpion. The reservoir glows before the barb whips forward.
const IVORY := "url(#ivory)"
const SHELL := "url(#shell)"
const TOXIN := "#ff4084"
const GOLD := "#ffce80"
const POSES := [
	[0, 0, 0, 0, 0, 0], [-6, -8, 16, -11, -13, -5], [6, 5, -16, 7, 11, 6],
	[23, 19, 0, -13, -32, -10], [-29, -19, 0, 28, 28, 20], [-13, 13, 0, 11, 9, 8],
]

func display_scale() -> float:
	return 0.61

func paint(frame: int) -> String:
	var p: Array = POSES[frame]
	var art := shade("ivory", "#fffdef", "#e1c5cc", "#846a9e")
	art += shade("shell", "#753f89", "#48295e", "#231735")
	art += shade("venom", "#ffbe96", "#ff447c", "#901561")
	var center := Vector2(259 + p[0], 333 + p[1])
	art += place(_tail(frame, p[4]), center.x, center.y)
	art += place(_claw(false, p[3], frame), center.x - 93, center.y - 2)
	for layer in [0, 1]:
		for i in 4:
			var sign_side := 1 if (i + layer) % 2 else -1
			var step: int = sign_side * p[2]
			var hip := center + Vector2(-55 + i * 39, 26)
			var toe := Vector2(164 + i * 88 + step - 22 * layer, 452 + 29 * layer - maxi(0, step))
			var knee := hip.lerp(toe, 0.6) + Vector2(-18 + i * 14, -64 + 6 * i)
			art += _leg(hip, knee, toe, layer == 0)
		if layer == 0: art += place(_body(frame), center.x, center.y, p[5])
	art += place(_claw(true, p[3], frame), center.x - 50, center.y + 27)
	return place(art, 44, 30, 0, 0.91, 0.93)

func _leg(hip: Vector2, knee: Vector2, foot: Vector2, far: bool) -> String:
	var path := "M%s %sL%s %sL%s %s" % [hip.x, hip.y, knee.x, knee.y, foot.x, foot.y - 9]
	var art := line(path, INK, 26) + line(path, "#633361" if far else "#9c4781", 15)
	var blade := shape("M-13 2L-11 -15L4 -21L17 -4L13 38L1 82L-3 39Z", SHELL if far else IVORY, 4)
	blade += shape("M-7 -7L7 -15L5 7Z", TOXIN)
	art += place(blade, knee.x, knee.y, rad_to_deg((foot - knee).angle()) - 90.0, 1.0, knee.distance_to(foot) / 81.0)
	return art

func _body(frame: int) -> String:
	var art := shape("M-123 10Q-115 -55 -23 -64Q72 -90 141 -37L142 10Q110 74 5 67L-116 51Z", SHELL, 7)
	for i in 4:
		var band := shape("M-46 -26L-18 -60L13 -65L53 -28L22 -18L-7 45L-28 5Z", IVORY, 5)
		band += shape("M-38 -27L-21 -43L25 -34L2 -23L-7 25L-19 -12Z", "#9d749e")
		band += shape("M-14 -22L0 -18L-7 6Z", TOXIN)
		art += place(band, 106 - i * 36, -5 + i * 5, 12.0 - i * 6.0, 0.88, 0.95)
	var mask := shape("M-150 15L-123 -35L-76 -53L-29 -28L-41 19L-114 77L-147 47Z", IVORY, 6)
	mask += shape("M-147 6L-122 5L-54 -24L-80 10L-135 41Z", INK)
	mask += shape("M-135 14L-77 -5L-99 15L-125 23Z", "#fff1ac" if frame == 3 else TOXIN)
	mask += shape("M-126 35L-107 41L-129 84L-149 85L-135 71ZM-98 37L-60 24L-80 69L-109 81Z", SHELL, 4)
	mask += line("M-117 -28L-86 -41L-65 -33", "#fff8e8", 6)
	for i in 3: mask += oval(-66 + i*7, 9 - i*8, 3, 4, GOLD)
	return art + mask

func _claw(near: bool, tilt: int, frame: int) -> String:
	var art := shape("M14 -6L-35 56L-80 63L-98 36L-48 12L-7 -23Z", SHELL, 6)
	art += shape("M-68 45L-43 5L-6 -6L-12 18L-43 37Z", IVORY, 4)
	var pincer := shape("M0 -18Q-35 -64 -99 -31L-123 -5L-85 -10L-66 1L-40 -6L-29 23Z", IVORY, 5)
	pincer += shape("M-8 -14L-27 -39L-83 -33L-42 -24L-35 -11Z", "#ad7d9a")
	pincer += line("M-24 -21L-43 -30L-80 -28", TOXIN, 4)
	var jaw := shape("M0 0Q-42 52 -114 21L-82 19L-65 7L-60 15L-42 4L-32 -14Z", SHELL, 5)
	jaw += shape("M-10 3L-47 16L-68 25L-28 19Z", TOXIN)
	pincer += place(jaw, 0, 1, -16 if frame == 3 else 4)
	var zoom := 1.0 if near else 0.72
	return art + place(pincer, -69, 41, tilt + (0 if near else 22), zoom, zoom)

func _tail(frame: int, tilt: int) -> String:
	var end := Vector2(-31 - tilt * 2.3, -230 + tilt * 1.8)
	var prev := Vector2(86, -10)
	var art := ""
	for i in 7:
		var t := (i + 1.0) / 7.0
		var point := Vector2(86, -10).bezier_interpolate(Vector2(240, -67), Vector2(207, -298), end, t)
		var shell := shape("M-6 -11L8 -23L34 -30L52 -12L48 13L19 22L2 14Z", SHELL, 5)
		shell += shape("M9 -18L29 -33L50 -22L39 -3L19 5Z", IVORY, 3)
		shell += line("M11 13L5 0L13 -12", TOXIN, 4)
		art += place(shell, prev.x, prev.y, rad_to_deg((point - prev).angle()), prev.distance_to(point) / 43.0, 1.15 - i * 0.045)
		prev = point
	var bulb := shape("M14 0Q-13 -53 -66 -28Q-88 -19 -84 15L-58 36L-21 34L9 18Z", "url(#venom)", 6)
	bulb += shape("M-5 -5L-31 -40L-72 -32L-58 -19L-37 -20L-21 8Z", IVORY, 4)
	bulb += shape("M-57 23Q-99 40 -125 93L-115 46L-89 12L-77 -3Z", SHELL, 5)
	bulb += line("M-82 18L-111 48", GOLD, 3)
	bulb += oval(-50, 1, 13, 8, "#fffbc2")
	if frame in [3, 4]:
		bulb += oval(-121, 104, 6, 11, TOXIN)
		bulb += oval(-132, 122, 4, 5, "#ffcd98")
	return art + place(bulb, end.x, end.y, 19 if frame == 4 else -6)
