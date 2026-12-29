extends "res://characters/enemies/story/paint/source/atlas.gd"

# Bell centre, two stinger sweeps, skirt drift, and bell compression.
const POSES := [
	[256, 168, -6, -22, 18, 6, 1.0, 1.0], [244, 150, -11, -39, 31, 31, 0.92, 1.08],
	[266, 181, -2, -7, 3, -31, 1.05, 0.92], [269, 150, 9, 21, 49, 38, 0.83, 1.10],
	[230, 187, -18, -24, 14, 55, 1.10, 0.86], [237, 173, -11, -49, 2, 48, 1.03, 0.97]]
const DEEP := "#263054"
const LIGHT := "#e6ffff"
const GOLD := "#ffed6f"

func paint(frame: int) -> String:
	var pose: Array = POSES[frame]
	var defs := shade("cap", "#f3ffff", "#a2e6f6", "#6e8dd6")
	defs += shade("veil", "#b3f4ff", "#7aafdd", "#444985")
	defs += shade("spine", "#aa91f9", "#5b4b99", "#23264b")
	var art := _veil(pose[5], frame)
	art += place(_sting(), 107, 33, pose[4] - 17, -0.86, 0.86)
	art += place(_dome(), 0, 0, pose[2], pose[6], pose[7])
	var drops := ""
	for i in 5:
		var x := -82 + i * 40
		var h := 74 + (i * 67 + frame * 19) % 63
		var bend: int = pose[5] + i * 9 - 21
		var tail := "M%d 49 c%d 44 %d %d %d %d" % [x, bend * 0.25, bend * 0.61, h + 13, bend, h + 34]
		drops += line(tail, "#ffe370", 5.4 if i % 2 else 3.2)
		drops += oval(x + bend, 84 + h, 3.5, 7.0, GOLD)
		drops += oval(x + bend - 2, 101 + h, 2.1, 4.0, "#fffabd")
	art += place(drops, 0, 0, pose[2], pose[6], pose[7])
	art += place(_sting(), -81, 47, pose[3], 0.75 if frame == 3 else 1.0)
	return "<defs>" + defs + "</defs>" + place(art, pose[0], pose[1])

func _dome() -> String:
	var cap := shape("M-149 34 Q-151 10 -118 -9 C-90 -29 -107 -104 -23 -113 C48 -124 58 -80 79 -60 C108 -35 135 -39 152 -9 Q166 21 146 32 Q140 55 115 42 Q103 65 83 49 Q61 78 38 56 Q15 80 -2 59 Q-24 79 -44 59 Q-63 78 -81 57 Q-105 72 -118 51 Q-146 60 -149 34Z", "url(#cap)", 6, DEEP)
	cap += shape("M-141 26 Q-135 -1 -100 -9 Q-77 -12 -52 1 C-25 15 -14 11 0 -5 Q23 -35 53 -15 Q67 -7 94 -12 Q129 -20 146 1 L142 28 Q132 14 113 23 Q95 6 76 24 Q51 11 35 33 Q9 9 -12 36 Q-41 21 -59 38 Q-85 18 -108 39 Q-128 25 -141 38Z", "#b5efff")
	cap += shape("M-88 -37 Q-69 -111 -16 -104 C-54 -94 -54 -48 -63 -35 Q-83 -20 -88 -37 M11 -105 Q49 -98 72 -62 Q42 -80 36 -64 Q39 -91 11 -105", LIGHT)
	cap += shape("M-65 -17 C-62 -66 -27 -81 15 -53 Q56 -27 18 -11 C-8 4 -31 -2 -65 -17Z", "#d4deff")
	cap += oval(-19, -31, 30, 23, "#ffeaff") + oval(-25, -29, 21, 17, "#fffdf0")
	cap += line("M-90 -18 Q-63 -32 -48 -7 M20 -14 Q48 -53 83 -28 M-128 15 Q-76 -6 -36 26 M37 12 Q75 -30 126 -2", LIGHT, 3.5)
	for x in [-76, 36]:
		cap += oval(x, -46, 15, 16, "#285275") + oval(x + 2, -50, 6, 6, LIGHT)
	for i in 7:
		var x := -122 + i * 40
		var y := 30 + int(12 * sin(PI * i / 6.0))
		cap += place(shape("M-17 0 Q-9 -23 3 -11 Q12 -20 18 -2 L11 7 Q4 5 4 20 L-6 21 Q-3 0 -17 0", GOLD, 2, "#ffe9a4") + oval(-6, -7, 4, 4, "#ffffe2"), x, y, (i - 3) * 8)
	for i in 21:
		var x := (i * 71) % 149 - 79
		var y := (i * 17) % 61 - 55
		cap += oval(x, y, 1 + (i % 3), 1 + (i % 3), LIGHT)
	return cap

func _sting() -> String:
	var arm := shape("M20 -25 C-12 -35 -25 -74 -67 -54 C-120 -28 -95 53 -44 44 Q8 35 20 -25Z", "url(#veil)", 5, DEEP)
	arm += line("M-7 -20 Q-15 18 -48 28 M-15 -27 Q-22 7 -53 19 M-23 -35 Q-31 -2 -59 10", "#c9fcff", 3)
	arm += shape("M-71 -35 Q-42 -42 -33 -12 Q-29 13 -65 7 Q-92 -12 -128 -58 Q-98 -52 -71 -35Z", "url(#spine)", 5, DEEP)
	arm += shape("M-113 -49 L-55 -23 L-44 -9 L-62 -12Z", "#c4b6ff")
	arm += shape("M-111 -45 L-66 0 L-55 2 L-77 -22Z", "#393669")
	return arm

func _veil(drift: int, frame: int) -> String:
	var art := ""
	for i in 9:
		var x := -114 + i * 28
		var length := 239 + int(39 * sin(i * 1.7 + frame * 0.88))
		var bend := drift + (i % 3 - 1) * 39
		var arch := 29 if i % 2 else -31
		var strip := "M-26 21 C%d 103 %d 148 %d %d Q%d %d %d %d C%d 145 %d 107 26 18Z" % [
			arch - 51, bend - arch, bend - 11, length - 36, bend - 4, length - 14, bend + 30, length, bend - arch + 19, arch + 37]
		var ribbon := shape(strip, "url(#veil)", 3.5, "#384a83")
		ribbon += line("M-9 43 C%d 109 %d 152 %d %d" % [arch - 37, bend - arch + 8, bend + 3, length - 25], "#bef4ff", 3)
		ribbon += line("M7 53 C%d 110 %d 151 %d %d" % [arch - 11, bend - arch + 4, bend + 10, length - 18], "#8be7ee", 1.6)
		for j in 3:
			ribbon += oval(arch * 0.28 + bend * 0.3 + j * 4, 76 + j * 11, 2, 3, LIGHT)
		art += place(ribbon, x, 0, (4 - i) * 0.7)
	return art
