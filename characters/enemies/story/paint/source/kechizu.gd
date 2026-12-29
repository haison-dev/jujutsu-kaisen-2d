extends "res://characters/enemies/story/paint/source/atlas.gd"

# A jade toad with a glowing throat sac. Hind legs tuck before the short lunge.
const JADE := "url(#jade)"
const RIND := "url(#rind)"
const THROAT := "url(#throat)"
const PINK := "#ff5874"
const GOLD := "#ffe39e"
const POSES := [
	[0, 0, 0, 0, 0.93, 0], [-10, -17, -4, 26, 0.79, 5], [8, 6, 5, -23, 0.83, -6],
	[25, 28, -8, 0, 1.13, 10], [-48, -21, 12, 12, 0.66, 32], [-15, 17, 7, 0, 0.82, -2],
]

func display_scale() -> float:
	return 0.61

func paint(frame: int) -> String:
	var p: Array = POSES[frame]
	var art := shade("jade", "#d8f08c", "#4ead79", "#246571")
	art += shade("rind", "#477068", "#2f4859", "#302540")
	art += shade("throat", "#ffdd89", "#ff586d", "#a62163")
	var center := Vector2(266 + p[0], 312 + p[1])
	art += _foot(center, false, p[3], frame)
	var chest := _back()
	var sac := oval(0, 0, 102, 87, INK) + oval(0, 0, 96, 81, THROAT)
	sac += line("M-90 15Q-33 78 50 55M-88 -35Q-52 19 22 23", "#ad3461", 6)
	sac += line("M-76 28Q-55 54 -31 56M-84 7L-72 19", GOLD, 7)
	sac += oval(-54, -22, 20, 8, "#fff49e")
	chest += place(sac, -73, 45, 0, p[4], p[4])
	chest += place(_head(frame), -44, -51, p[5] * 0.34)
	art += place(chest, center.x, center.y, p[2])
	art += _foot(center, true, -p[3], frame)
	return place(art, 16, 30, 0, 0.94, 0.94)

func _back() -> String:
	var art := shape("M-136 -60Q-34 -179 90 -123Q181 -98 177 16L132 108L-3 106L-82 42Z", JADE, 8)
	art += shape("M69 -123L152 -159L143 -104L182 -114L166 -73L205 -80L157 16L113 -45Z", RIND, 6)
	art += shape("M85 -99L140 -145L126 -93L167 -100L142 -57Z", "#9ec568")
	art += line("M-40 -100Q65 -151 128 -63", "#ddf994", 8)
	for i in 6:
		var bead := oval(0, 0, 24, 20, INK) + oval(0, 0, 19, 15, THROAT)
		bead += oval(-5, -6, 9, 4, GOLD)
		var radius := 1.0 - 0.08 * i
		art += place(bead, 12+i*27, -120+i*i*3, i*11, radius, radius)
	return art

func _head(frame: int) -> String:
	var art := shape("M-110 -27L-116 -117L-58 -93L-36 -38Z", RIND, 5)
	art += shape("M-147 40L-88 53L23 33L61 3Q64 65 -24 79L-108 73Z", "#fff0a6", 7)
	var mouth := shape("M-148 38Q-23 57 30 1L-9 51Q-72 80 -145 55Z", INK)
	mouth += shape("M-143 40L-114 38L-134 63ZM-53 42L-28 31L-38 55Z", "#fffbc6")
	art += mouth
	if frame == 4:
		art += shape("M-45 41Q-161 52 -136 124L-119 149L-138 126Q-172 36 -76 27Z", THROAT, 5)
		art += oval(-135, 144, 10, 17, PINK)
	var brow := shape("M-152 37Q-148 4 -98 -17L-82 -35L-87 -99L-40 -83L44 -141L38 -71L93 -97L67 -53L118 -62Q122 -4 50 12L-25 36Q-87 62 -152 37Z", JADE, 7)
	brow += shape("M-140 17L-91 -10L-81 -50L-32 -33L-8 -61L9 -35L64 -47L17 -12L-37 13L-94 22Z", "#315361")
	brow += shape("M-95 -35L-73 -99L-10 -69L44 -141L33 -65L-18 -37L-56 -51Z", RIND, 5)
	brow += shape("M-59 -69L-42 -65L25 -113L-5 -68L-31 -54Z", "#c5eb80")
	brow += shape("M-97 -36L-34 -21L-52 4L-86 5Z", INK, 5)
	brow += shape("M-90 -30L-42 -19L-59 0L-80 -3Z", GOLD)
	brow += oval(-71,-14,6,14,PINK)
	brow += oval(-73,-16,3,8,INK)
	brow += line("M-127 15L-111 12M-12 4L37 -11", "#dcf790", 5)
	brow += oval(-125,24,8,5,INK)
	for i in 4: brow += oval(41+i*12,-26+i*2,5,5,PINK)
	art += place(brow, 0, -24 if frame == 4 else 0, 6 if frame == 4 else 0)
	return art

func _foot(center: Vector2, near: bool, stride: int, frame: int) -> String:
	var toe := Vector2(169 if near else 93, 479 if near else 455) + Vector2(stride, -maxi(stride, 0))
	if frame == 4: toe.x -= 49
	var elbow := center + Vector2(18 if near else -99, 27)
	var leg := _arm(elbow, toe, near)
	if not near: return leg
	var haunch := shape("M0 -64Q74 -86 85 -13L48 83L-19 125L-79 126Q-103 96 -59 63L-53 2Z", RIND, 7)
	haunch += shape("M-73 64Q-81 -14 -1 -61Q70 -73 73 9L5 71L-55 93Z", JADE, 7)
	haunch += shape("M-59 70L-21 10L13 -5L21 20L-20 52L-22 34Z", "#326069")
	haunch += line("M-23 -17L7 -37L44 -26", "#ddf79b", 7)
	haunch += oval(28, 3, 15, 13, INK) + oval(28, 3, 10, 8, PINK)
	var foot := shape("M-21 0L-78 11L-98 40L-49 34L-33 42L-6 32L34 40L47 14Z", JADE, 6)
	var heel := Vector2(382 - stride, 438 + mini(stride, 0))
	var knee := center + Vector2(107, 5)
	var path := "M%s %sL%s %s" % [knee.x, knee.y+46, heel.x, heel.y]
	return line(path, INK, 52) + line(path, "#377373", 38) + place(foot, heel.x, heel.y) + place(haunch, knee.x, knee.y, -8) + leg

func _arm(root: Vector2, at: Vector2, near: bool) -> String:
	var gap := at - root
	var arm := shape("M-29 0Q-25 -49 19 -34L42 -12L54 48L20 72L23 116L-11 116L-28 85L-6 57Z", JADE if near else RIND, 7)
	arm += shape("M-22 1L6 18L16 5L32 43L-3 56L-4 21Z", "#24605d")
	arm += line("M5 -24L13 -21L25 -7", "#c9ee7e", 6)
	var palm := shape("M-9 -39L25 -33L43 -13L58 -3L18 -5L-12 -1L-26 -12L-63 -6L-28 -31Z", RIND, 6)
	for i in 3:
		palm += shape("M%d -19l-25 1l-19 17l38 -6Z" % [i*28-16], GOLD, 3)
	return place(arm, root.x, root.y, rad_to_deg(gap.angle()) - 90, 1, gap.length()/138.0) + place(palm, at.x, at.y)
