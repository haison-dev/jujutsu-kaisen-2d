extends "res://characters/enemies/story/paint/source/atlas.gd"

# The four forelegs fold like sickles. The back pair plant on opposite phases.
const MOSS := "url(#moss)"
const PLATE := "url(#plate)"
const GOLD := "url(#amber)"
const SUN := "#ffdb73"
const PALE := "#d4f9aa"
const POSES := [
	[0, 0, 0, 0, 10, -6], [10, -12, -6, 28, 16, -17], [-8, 10, 3, -24, 1, 7],
	[26, 29, 11, 0, 58, 32], [-24, -3, -12, 0, -10, -19], [-16, 24, -8, 0, 2, -8],
]

func display_scale() -> float:
	return 0.55

func paint(frame: int) -> String:
	var p: Array = POSES[frame]
	var art := shade("moss", "#b9ef6b", "#579457", "#1a524f")
	art += shade("plate", "#5a5c71", "#263352", "#1f183c")
	art += shade("amber", "#fff7b2", "#ffb13b", "#e5534a")
	var root := Vector2(251+p[0], 265+p[1])
	art += _leg(root, false, p[3])
	for i in 2: art += _claw(root, i, false, p[4], frame)
	art += place(_thorax(p[5]), root.x, root.y, p[2])
	art += _leg(root, true, -p[3])
	art += _claw(root, 0, true, p[4], frame)
	art += place(_mask(frame), root.x-39, root.y-113, p[2])
	art += _claw(root, 1, true, p[4], frame)
	return place(art, 47, 20, 0, 0.86, 0.95)

func _thorax(angle: int) -> String:
	var wing := shape("M-19 -20Q54 -64 134 -48L210 -17Q138 29 53 40L-15 8Z", MOSS, 7)
	wing += shape("M-6 -2L59 -36L140 -32L203 -17L55 19Z", "#214c51")
	wing += line("M14 -13L155 -20M46 -15L71 -34M65 -15L118 -28M39 -12L77 3L145 -10", "#a4e980", 4)
	var body := place(wing, 37, -21, 36 + angle)
	body += shape("M-47 15L-68 -63L-28 -112L46 -78L64 4L108 52L85 103L-1 76Z", PLATE, 7)
	for i in 4:
		var plate := shape("M-40 -35L30 -21L62 9L-9 32L-43 14Z", MOSS, 6)
		plate += line("M-33 -23L18 -13L40 4", "#bbe777", 4)
		plate += shape("M-24 -10L13 0L-5 14Z", GOLD, 3)
		body += place(plate, 35-i*14, 62-i*35, 4*i)
	return body

func _mask(frame: int) -> String:
	var art := ""
	for side in [1, -1]:
		var horn := line("M-14 -24Q-50 -92 -144 -116", INK, 8)
		horn += line("M-14 -24Q-50 -92 -144 -116", SUN, 3)
		horn += oval(-142,-116,7,7,SUN)
		art += place(horn, 9*side, 2, side * 11 - (12 if frame == 4 else 0), 0.84, 0.76)
	art += shape("M-87 -29L-43 -72L36 -70L97 -23L60 -2L89 3L23 59L-48 63L-100 28Z", MOSS, 7)
	art += shape("M-44 -62L13 -68L5 -96L76 -62L48 -51L103 -25L43 -27L13 -48Z", PLATE, 6)
	art += shape("M-79 -6L-26 -22L43 -34L3 12L-42 27L-83 16Z", PLATE, 5)
	art += shape("M-74 -12L-46 -45L9 -31L-22 8L-54 18Z", GOLD, 6)
	art += shape("M-58 -13L-39 -34L-43 -5L-55 2Z", "#fffece" if frame == 3 else INK)
	art += line("M-81 -27L-52 -57L-12 -53", PALE, 5)
	art += shape("M-99 20L-47 33L-65 71L-100 48L-84 42Z", MOSS, 5)
	art += shape("M-46 35L7 9L-3 53L-52 81L-32 47Z", GOLD, 5)
	for i in 3: art += line("M%d 11l4 15" % [13 + i * 10], INK, 5)
	return art

func _claw(root: Vector2, row: int, near: bool, tilt: int, frame: int) -> String:
	var shoulder := root + Vector2(10 if near else -49, -53 + row * 75)
	var elbow := shoulder + Vector2(15 if near else -31, 21 if row else -18)
	var wrist := shoulder + Vector2(-62 if near else -74, 54 if row else 7)
	if frame == 3:
		elbow += Vector2(37, 13)
		wrist += Vector2(42, -35)
	if frame == 4:
		elbow += Vector2(-31, -6)
		wrist += Vector2(-29, -8)
	var path := "M%s %sL%s %sL%s %s" % [shoulder.x, shoulder.y, elbow.x, elbow.y, wrist.x, wrist.y]
	var arm := line(path, INK, 33) + line(path, "#48754c" if near else "#393454", 22)
	arm += oval(elbow.x, elbow.y, 26, 24, INK) + oval(elbow.x, elbow.y, 19, 17, "#709557" if near else "#595276")
	arm += place(shape("M-13 0L-2 -11L15 -5L2 12Z", GOLD if near else PLATE, 3), elbow.x, elbow.y)
	var blade := shape("M11 21L-38 39L-69 31L-115 -4L-155 -59L-109 -32L-70 -19L-27 -27L7 -12Z", GOLD if near else PLATE, 6)
	blade += shape("M-141 -47L-72 -3L-42 -12L-14 -5L-23 26L-62 21Z", "#a85a30" if near else "#455160")
	blade += line("M-123 -33L-106 -19L-75 -9L-51 -10", "#fff5ac" if near else "#7ea0a5", 4)
	blade += shape("M-28 -14L-45 -40L-3 -32L24 -5L6 30L-30 22L-19 11L-51 -5Z", MOSS if near else PLATE, 5)
	blade += oval(0,-6,7,7,SUN)
	var angle := tilt + (6 if near else -7) + (-16 if row == 0 else -12)
	if frame == 4: angle = -16 if row == 0 else -31
	var reach := 1.0 if frame == 4 else 0.88
	if not near: reach *= 0.68
	return arm + place(blade, wrist.x, wrist.y, angle, reach, reach)

func _leg(root: Vector2, near: bool, step: int) -> String:
	var hip := root + Vector2(52 if near else -4, 66)
	var foot := Vector2(352 if near else 175, 476 if near else 456) + Vector2(step, -maxi(0, step))
	var knee := hip + Vector2(123 if near else -54, -66 + step)
	var shin := foot - knee
	var thigh := knee - hip
	var blade := shape("M-17 16L1 -34L55 -48L112 -32L121 -9L105 18L56 31L3 37Z", MOSS if near else PLATE, 7)
	blade += shape("M2 28L49 -28L103 -25L78 -10L63 21Z", "#314851")
	blade += line("M11 20L47 -17L73 -20", SUN, 4)
	var calf := shape("M-17 -3L8 -14L19 17L9 43L32 31L14 69L23 61L8 141L-5 163L-18 45Z", PLATE, 5)
	calf += shape("M-12 1L7 2L1 61L-6 85Z", MOSS)
	var toe := shape("M-6 -21L27 -11L45 3L-66 3L-51 -9L-66 -10L-41 -24Z", GOLD if near else PLATE, 6)
	var art := place(toe, foot.x, foot.y)
	art += place(calf, knee.x, knee.y, rad_to_deg(shin.angle())-90, 1, shin.length()/166.0)
	return art + place(blade, hip.x, hip.y, rad_to_deg(thigh.angle()), thigh.length()/115.0, 1)
