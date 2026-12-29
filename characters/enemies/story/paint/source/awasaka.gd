extends "res://characters/enemies/story/paint/source/atlas.gd"

# Three mirrored plates hinge over the guardian's face while it braces.
const STEEL := "url(#steel)"
const BRONZE := "url(#brass)"
const DARK := "url(#dark)"
const AQUA := "#88f4e3"
const PALE := "#ffeca1"
const STATES := [
	[0, 0, 0, 0, 0, 0], [10, -10, -5, 23, -10, -5], [-7, 4, 2, -24, 5, 7],
	[26, 25, -9, 0, 18, -17], [-32, -13, 14, 0, -21, 29], [-12, 21, 5, 0, 7, 9],
]

func display_scale() -> float:
	return 0.62

func paint(frame: int) -> String:
	var p: Array = STATES[frame]
	var art := shade("steel", "#95d4d0", "#42808b", "#303658")
	art += shade("brass", "#fff7a4", "#e99e4f", "#a54d39")
	art += shade("dark", "#474469", "#302746", "#211b34")
	var center := Vector2(254 + p[0], 294 + p[1])
	art += _leg(center, false, p[3])
	art += place(_gauntlet(false), center.x - 105, center.y - 11, p[5] - 10, 0.8, 0.87)
	var shell := shape("M-101 -87Q23 -180 148 -75L192 62Q153 122 74 106L-27 82L-99 16Z", DARK, 8)
	for i in 3:
		var plate := shape("M-47 -93Q38 -110 84 -43L117 22L42 34L12 59L-39 45L-42 -23L-77 -66Z", STEEL, 7)
		plate += shape("M-42 -79L43 -60L89 -4L53 -13L1 18L-38 -2Z", DARK, 4)
		plate += shape("M-35 -5L0 16L56 -13L114 16L106 29L36 26L5 46L-25 30Z", BRONZE, 5)
		plate += line("M-20 -61L14 -56L56 -38", "#a4e6d7", 5)
		plate += shape("M4 -45L30 -35L2 -10L-20 -31Z", AQUA if frame == 3 else "#60aab0", 4)
		shell += place(plate, 73 - 5*i, 76 - i*54, i*3 - p[4]*0.37)
	art += place(shell, center.x, center.y, p[2])
	art += _leg(center, true, -p[3])
	art += place(_mask(frame), center.x-64, center.y-85, p[4] * -1)
	art += place(_gauntlet(true), center.x+8, center.y-25, p[5])
	return place(art, 37, 47, 0, 0.89, 0.9)

func _mask(frame: int) -> String:
	var horn := shape("M-76 -2Q-153 -77 -122 -175L-90 -141L-53 -169L-55 -127L-78 -103L-38 -30L-20 -6Z", DARK, 7)
	horn += shape("M-102 -110L-121 -157L-87 -127L-63 -151L-67 -125L-84 -103L-65 -54L-87 -68Z", BRONZE, 4)
	horn += line("M-112 -91L-104 -67L-84 -46", "#6ac8bd", 6)
	var art := shape("M-115 -9L-61 -80L15 -119L96 -94L150 -38L86 28L-7 83L-99 96L-127 47Z", STEEL, 8)
	art += shape("M-119 7L-72 -12L18 -39L78 -30L22 1L-4 54L-58 77L-114 48Z", DARK, 5)
	art += shape("M-109 29L-46 9L-79 61L-97 46Z", BRONZE, 5)
	art += shape("M-94 9L-46 -14L-13 -14L-67 16Z", AQUA)
	art += shape("M-84 -52L35 -152L115 -143L93 -81L148 -70L121 -31L44 -52L-40 -26Z", STEEL, 7)
	art += shape("M-62 -49L28 -99L102 -133L75 -82L44 -93Z", BRONZE, 4)
	art += line("M49 -133L85 -137L68 -122", "#bcffee", 5)
	art += shape("M-69 47L-26 19L27 13L8 57L-78 99L-44 55Z", BRONZE, 6)
	art += line("M-23 36L3 23L-4 44", PALE, 4)
	for i in 3:
		art += place(shape("M0 0L20 -7L24 15L4 18Z", AQUA if frame == 3 else BRONZE, 4), 15+i*24, -14-i*7)
	return art + horn

func _leg(center: Vector2, near: bool, step: int) -> String:
	var foot := Vector2(334 if near else 164, 469 if near else 445) + Vector2(step, -maxi(0, step))
	var pivot := center + Vector2(66 if near else -63, 63)
	var gap := foot - pivot
	var leg := shape("M-50 -9L-14 -45L35 -30L52 21L33 62L49 91L29 122L-42 110L-69 72L-41 39Z", DARK, 8)
	leg += shape("M-61 55L-31 39L4 66L43 49L54 88L2 108L-43 91Z", STEEL if near else DARK, 6)
	leg += line("M-39 53L-2 81L35 68", AQUA, 5)
	var paw := shape("M-46 -34L1 -43L44 -17L52 7L-69 11L-87 6Z", STEEL if near else DARK, 7)
	for i in 3: paw += place(shape("M-33 5L-8 -22L19 -17L5 5Z", BRONZE, 4), -48+27*i, 4)
	return place(leg, pivot.x, pivot.y, rad_to_deg(gap.angle())-90, 1, gap.length()/121.0) + place(paw, foot.x, foot.y)

func _gauntlet(near: bool) -> String:
	var art := shape("M-27 -23L32 -39L83 22L61 83L-27 93L-53 57Z", DARK, 8)
	art += shape("M-31 51L-99 45L-129 87L-115 134L-25 134L32 115L57 53Z", STEEL if near else DARK, 8)
	for i in 3:
		art += place(shape("M-36 -19L-12 -35L21 -16L13 16L-12 25L-27 17Z", BRONZE, 5), -108+i*31, 112)
	var disk := oval(0,0,76,76,INK) + oval(0,0,69,69,BRONZE)
	disk += oval(0,0,57,57,INK) + oval(0,0,49,49,STEEL if near else DARK)
	disk += shape("M-36 -4Q-17 -50 23 -22L35 -31L33 2L1 -6L12 -14Q-12 -29 -36 -4Z", AQUA, 3)
	disk += place(shape("M-36 -4Q-17 -50 23 -22L35 -31L33 2L1 -6L12 -14Q-12 -29 -36 -4Z", AQUA, 3),0,0,180)
	for i in 8: disk += place(oval(0,-64,4,4,INK),0,0,45*i)
	return art + place(disk, 18, 6, -7)
