extends "res://characters/mounts/source/brush.gd"

const PartAtlas := preload("res://characters/figure/part_atlas.gd")

func broom() -> String:
	var art := path("M63 146Q96 137 140 145Q195 151 277 118L307 123Q294 138 262 143Q158 172 62 160Z","#8a4334",4)
	art += path("M69 147L128 148Q181 157 280 122L298 125Q204 153 149 156Z","#efae68")
	art += path("M233 134L250 129L258 144L239 148Z",NIGHT,3)
	art += path("M277 119L289 116L297 132L286 135Z",GOLD,3)
	art += path("M288 118L304 117L310 125L297 134Z",MINT,3)
	art += line("M141 146L147 159M150 147L156 158M159 147L166 157M169 146L174 155",INK,5)
	art += path("M208 141Q216 94 238 98L239 106Q222 105 222 137Z","#a26645",3)
	art += path("M228 96L252 91L253 103L226 107Z",RED,3)
	return art

func straw() -> String:
	var art := path("M108 139Q57 116 10 124L27 137L9 141L19 160L7 173L27 174L12 198L31 194L16 208Q44 221 102 165Z","#a45b37",4)
	art += path("M103 149Q61 149 15 131Q55 132 76 139L65 133Z",GOLD)
	art += path("M100 153L34 157L13 143L34 150L49 146Z",PEARL)
	art += path("M86 160L23 179L29 166L21 165L49 164Z",GOLD)
	art += path("M96 161L30 202L48 183L28 191L31 182Z","#e98840")
	art += line("M43 157L80 155M50 183L79 167M43 136L63 143",INK,2)
	art += path("M78 132L106 138L111 160L91 171L74 170Z",NIGHT,4)
	art += line("M81 136L80 166M99 140L103 164",GOLD,4)
	art += path("M97 147Q58 108 75 90Q95 90 105 136Q113 84 132 106Q142 129 105 149Z",RED,4)
	art += path("M82 101L99 139L80 118ZM111 133L126 110L127 119Z","#ffbc91")
	art += gem(Vector2(98,148),1.1)
	return art

func ribbon() -> String:
	var art := path("M93 132Q58 93 17 104L30 96L8 79Q70 78 96 120Z","#a91b42",3)
	art += path("M84 115L59 101L29 89L59 93Z",RED)
	art += path("M95 145Q72 126 16 150L24 134L14 131Q63 108 95 137Z",RED,3)
	art += line("M31 134Q58 123 86 136",GOLD,2)
	return art

func tail() -> String:
	return line("M110 157C15 169 21 226 70 222C112 218 67 168 16 235",INK,7) + line("M110 157C15 169 21 226 70 222C112 218 67 168 16 235","#6454c7",3) + path("M32 211L19 237L5 245L9 225Z",MINT,3)

func fin(far: bool) -> String:
	if far:
		return path("M98 163C121 121 107 76 52 38Q127 41 186 79Q230 106 238 156Z","#31265c",5) + path("M127 134Q141 97 77 48Q137 66 185 100L157 95L210 134Z","#54469e") + line("M107 57L153 79L190 116",MINT,3)
	var art := path("M92 166C153 198 144 217 67 263C126 245 197 265 253 178L213 157L156 170Z","#453787",5)
	art += path("M151 192Q178 203 94 253Q186 229 217 189L189 204L193 187Z","#8277cf")
	art += path("M135 242L204 206L169 233L184 231Z","#bb9aea")
	art += line("M154 229Q196 212 224 184M139 224L160 212",MINT,3)
	return art

func manta() -> String:
	var art := path("M67 161Q118 133 182 125Q215 112 260 128L291 116Q311 115 293 140L283 155Q298 184 268 194L292 194L296 205Q273 227 245 196Q203 191 179 183Q122 186 67 161Z","#494286",5)
	art += path("M82 161L129 154L180 157L226 141L203 154L249 150Q277 163 287 137L278 157L277 181Q272 193 243 191L185 179L139 180Z","#262047")
	art += path("M136 175Q196 185 242 171L255 178L275 168Q272 202 244 188Q188 182 136 175Z","#cebff7")
	art += path("M133 143L192 127Q236 114 260 133L237 131L222 138L202 133L174 148Z","#9d95e5")
	art += path("M245 150Q267 146 273 153L253 166L245 160Z",MINT,3)
	art += oval(258,154,2.5,5,INK)
	art += line("M219 165L225 174M207 168L210 177M194 169L197 178",INK,2)
	art += path("M274 181L294 155L306 157L300 181Q290 203 263 193Z","#7a69cb",4)
	art += path("M282 179L298 164L293 182L278 190Z",MINT)
	art += path("M137 136L150 123L199 119L212 130L198 156L166 168L151 153Z","#273251",4)
	art += line("M150 130L161 147L170 154L191 148L202 129",GOLD,3)
	art += gem(Vector2(175,148),0.88)
	for i in 6: art += oval(95+i*8,159-3*sin(i),2.3,2.3,MINT)
	return art

# The source saddle at (952, 376) maps to (150, 122) in carriage.gd.
# Each atlas texel spans four pixels of the painting. Leave the shoulder and
# rump under the mane and haunches to cover the seams when the limbs swing.
const DRAGON_ORIGIN := Vector2i(352, -112)
const DRAGON_CUTS := {
	"dragon_tail": [0,378,403,390,526,406,586,397,662,426,683,541,605,570,554,583,
		526,625,454,641,0,641],
	"dragon_far_hind": [746,561,935,573,902,632,920,669,980,679,980,777,741,777],
	"dragon_far_fore": [1301,561,1376,508,1420,496,1467,535,1507,569,1561,623,
		1598,670,1646,677,1684,682,1735,713,1735,808,1438,808,1332,647],
	"dragon": [516,316,1105,316,1149,366,1226,366,1342,444,1415,471,1415,531,
		1396,551,1375,591,1338,641,1309,674,1234,686,1180,665,1118,617,1037,665,
		986,692,917,648,886,638,824,602,759,591,701,581,635,559,595,519,563,464,
		530,441,517,430],
	"dragon_hind": [438,683,484,633,514,570,532,550,564,542,608,554,598,508,608,468,
		643,430,702,410,754,402,811,410,847,440,868,486,865,524,827,568,790,606,
		730,675,680,682,680,811,439,811],
	"dragon_fore": [985,800,985,683,1029,670,1000,644,1006,608,1035,569,1009,562,
		1031,537,1062,490,1086,460,1125,436,1097,426,1130,416,1174,422,1168,402,
		1218,419,1244,448,1244,428,1287,474,1290,530,1263,568,1226,593,1197,602,
		1203,646,1221,677,1310,682,1342,799],
	"head": [1101,124,1755,124,1755,677,1588,677,1588,637,1505,566,1479,558,
		1449,531,1413,536,1371,507,1351,508,1335,543,1316,496,1294,526,1283,487,1252,447,
		1226,430,1190,411,1157,404,1128,407,1112,397,1115,357,1101,326],
}

func paint_dragon(atlas: PartAtlas, icon: String) -> void:
	var picture := Image.load_from_file("res://characters/mounts/source/dragon.png")
	for y in picture.get_height():
		for x in picture.get_width():
			var c := picture.get_pixel(x, y)
			if c.a < 0.95: picture.set_pixel(x, y, Color(c, smoothstep(0.25, 0.95, c.a)))
	var path := ProjectSettings.globalize_path(atlas.texture.resource_path)
	var sheet := Image.load_from_file(path)
	for key: String in DRAGON_CUTS:
		var box: Rect2i = atlas.boxes[key]
		var slot := Rect2i(atlas.region(key))
		var frame := Rect2i(box.position * 2 + DRAGON_ORIGIN, slot.size * 4)
		var cut := _dragon_piece(picture, DRAGON_CUTS[key], frame)
		cut.fix_alpha_edges()
		cut.resize(slot.size.x, slot.size.y, Image.INTERPOLATE_TRILINEAR)
		sheet.blit_rect(cut, Rect2i(Vector2i.ZERO, slot.size), slot.position)
	assert(sheet.save_png(path) == OK)
	picture = picture.get_region(picture.get_used_rect())
	picture.fix_alpha_edges()
	picture.resize(248, roundi(248.0 * picture.get_height() / picture.get_width()), Image.INTERPOLATE_LANCZOS)
	var portrait := Image.create_empty(256, 256, false, Image.FORMAT_RGBA8)
	var center := (portrait.get_size() - picture.get_size()) / 2
	portrait.blit_rect(picture, Rect2i(Vector2i.ZERO, picture.get_size()), center)
	assert(portrait.save_png(icon) == OK)

func _dragon_piece(picture: Image, points: Array, frame: Rect2i) -> Image:
	var outline := PackedVector2Array()
	for i in range(0, points.size(), 2):
		outline.append(Vector2(points[i], points[i + 1]))
	var cut := Image.create_empty(frame.size.x, frame.size.y, false, Image.FORMAT_RGBA8)
	var area := frame.intersection(Rect2i(Vector2i.ZERO, picture.get_size()))
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			var c := picture.get_pixel(x, y)
			if c.a > 0.0 and Geometry2D.is_point_in_polygon(Vector2(x, y), outline):
				cut.set_pixelv(Vector2i(x, y) - frame.position, c)
	assert(Rect2i(Vector2i.ZERO, cut.get_size()).grow(-4).encloses(cut.get_used_rect()), "Clipped dragon part in %s" % frame)
	return cut
