extends "res://characters/figure/source/form_cut.gd"

# Keep the boss atlas intact. Its cut assumes a fixed bent elbow and a hand
# in a pocket. The player's arm swings freely and uncovers both side seams.
const DEST := "res://characters/figure/sukuna_parts.png"
var packed := Image.create_empty(784, 208, false, Image.FORMAT_RGBA8)

func _init() -> void:
	src = load("res://characters/enemies/story/layers/parts.png").get_image()
	src.convert(Image.FORMAT_RGBA8)
	# Remove the scarf fragment under the jaw, including the speck in front.
	trim(src, [1507,198,1513,188,1518,186,1524,181,1534,172,1566,172,1566,198])
	trim(src, [1550,387,1568,386,1580,384,1597,378,1598,401,1550,401])
	# Keep the red collar. Follow its lower edge instead of the missing arm.
	pad(src, Vector2(120, 361), Vector2(30, 18), Color("360d19"))
	pad(src, Vector2(57, 390), Vector2(14, 22), Color("27172e"))
	var collar := [12,374,20,371,29,369,38,371,47,376,51,385]
	trim(src, collar + [37,393,8,393,8,374], collar)
	var waist := [48,440,50,449,54,455,55,461,53,470,54,474,61,479,81,486,87,492]
	pad(src, Vector2(66, 464), Vector2(15, 14), Color("26152f"))
	trim(src, waist + [37,493,37,440], waist)
	trim(src, [78,489,89,494,89,498,78,498])
	# The old sole and cloth shared a sliver of the red shoe.
	var hem := [1399,471,1413,470,1431,465,1445,465,1457,468]
	trim(src, hem + [1458,481,1399,481], hem)
	trim(src, [1456,465,1463,456,1471,456,1471,476,1456,476])
	pad(src, Vector2(485, 540), Vector2(22, 21), Color("341224"))
	var cap := [1384,355,1386,343,1392,333,1402,327,1415,324,1426,325,1436,331,1443,339,1446,349]
	trim(src, cap + [1452,317,1375,317,1375,355], cap)
	packed.blit_rect(src, Rect2i(1374, 8, 194, 186), Vector2i(8, 8))
	packed.blit_rect(src, Rect2i(8, 321, 166, 178), Vector2i(218, 8))
	packed.blit_rect(src, Rect2i(1481, 321, 128, 156), Vector2i(400, 8))
	packed.blit_rect(src, Rect2i(1377, 321, 96, 158), Vector2i(544, 8))
	packed.blit_rect(src, Rect2i(453, 507, 118, 96), Vector2i(656, 8))
	packed.fix_alpha_edges()
	quit(packed.save_png(DEST))
