extends SceneTree

# Feet at y=147 in each 192 × 160 cell. The two forepaws fold first on takeoff.
const INK := "#211938"
const FUR := "#fffcf8"
const COOL := "#bac2e1"

func _initialize() -> void:
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="768" height="160"><g stroke-linejoin="round" stroke-linecap="round">'
	for i in 4:
		svg += at(paint(i),i*192,0)
	var sheet := Image.new()
	if sheet.load_svg_from_string(svg + "</g></svg>", 3.0) != OK:
		quit(1)
		return
	sheet.resize(768,160,Image.INTERPOLATE_LANCZOS)
	for i in 4:
		var bounds := sheet.get_region(Rect2i(i*192,0,192,160)).get_used_rect()
		print("Rabbit ",i, " ",bounds)
		if not Rect2i(2,2,188,156).encloses(bounds):
			quit(1)
			return
	quit(sheet.save_png("res://characters/megumi/rabbits.png"))

func path(d: String, fill: String, width := 0.0, edge := INK) -> String:
	return '<path d="%s" fill="%s" stroke="%s" stroke-width="%s"/>' % [d, fill, edge if width else "none", width]

func at(art: String, x: float, y: float, angle := 0.0) -> String:
	return '<g transform="translate(%s %s) rotate(%s)">%s</g>' % [x,y,angle,art]

func head(i: int) -> String:
	var ear := path("M-7 4Q-15 -16 -9 -41Q0 -63 6 -39Q14 -22 5 6",FUR,4)
	ear += path("M-4 -2Q-8 -36 -1 -40Q5 -29 1 -4L-3 -13Z","#e7778f")
	var art := at(ear,0,-16,[-8,-11,-35,-42][i])
	art += path("M-29 13Q-30 0 -19 -12Q-7 -27 11 -15Q18 -10 20 -1L30 9Q33 18 22 19Q16 27 1 23L3 26L-17 20",FUR,4.5)
	art += path("M-24 5Q-13 12 -9 9L-13 14Q2 20 18 18Q16 25 1 22L2 25L-19 18Z",COOL)
	art += at(ear,-14,-10,[-35,-36,-60,-62][i])
	art += path("M-5 5Q-3 -10 9 -5Q16 0 9 8Q-4 12 -5 5Z",INK)
	art += path("M-2 4Q4 9 8 2L8 6Q2 11 -2 4Z","#fc4b77")
	art += path("M3 -3A3 3 0 1 0 3 3A3 3 0 1 0 3 -3",FUR)
	art += path("M23 8L31 9L28 14Z",INK)
	art += path("M27 13L22 17L17 15","none",2.2)
	return art

func paint(i: int) -> String:
	var back: String = [
		"M55 96Q34 131 51 138L50 145L99 145Q103 132 77 132L86 126",
		"M44 102L34 122Q19 127 16 143Q20 151 38 139L48 133Q63 111 92 109",
		"M55 91L45 107Q19 115 7 130Q8 147 35 133L64 119L94 113",
		"M72 77L50 106L22 119Q17 132 42 130L69 122L94 101"][i]
	var front: String = [
		"M93 116L106 144L136 145Q145 139 121 136L119 110",
		"M102 100L122 111L119 124Q128 137 134 114Q137 104 124 95",
		"M101 109L135 117L139 133Q154 144 151 123L149 110L128 99",
		"M108 108L123 132Q130 146 159 146Q171 140 147 133L136 113"][i]
	var art := at(path(back,COOL,4),7,-5)
	art += at(path(front,COOL,4),10,-9)
	art += at(path("M17 12Q-9 16 -9 4L-7 4Q-11 -6 -1 -16Q4 -18 12 -10L13 -16L23 2",FUR,4),[31,31,39,41][i],[109,103,85,77][i])
	var body: String = [
		"M41 127Q23 97 55 80Q84 64 110 79L126 88L116 124Q78 142 41 127Z",
		"M40 114Q25 89 56 81L112 64L123 97Q65 133 40 114Z",
		"M40 103Q29 72 63 71L126 69L144 96Q104 119 61 113Z",
		"M47 93Q37 59 69 58Q110 59 141 90L128 115Q90 125 47 93Z"][i]
	art += path(body,FUR,5)
	art += path(back,FUR,4)
	art += path(front,FUR,4)
	art += at(path("M0 0Q25 11 47 2L43 10L66 4Q29 28 4 17L13 13Z",COOL),[51,53,54,55][i],[115,101,96,84][i],[0,-13,-3,17][i])
	art += at(path("M-12 -1Q14 -16 19 3Q23 19 7 27L9 22L-3 27L1 19Q-16 22 -17 8Q-17 3 -12 -1Z",FUR),[63,62,67,71][i],[102,94,85,76][i])
	art += at(path("M-5 -5Q14 -13 19 3Q23 19 7 27L9 22L-3 27L1 19Q-16 22 -17 8Q-6 20 7 12L6 17Q24 5 8 -2Z",COOL),[63,62,67,71][i],[102,94,85,76][i])
	art += at(head(i),[116,128,145,142][i],[89,70,84,98][i],[2,-11,2,17][i])
	return art
