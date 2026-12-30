extends RefCounted
# Anchors in the mirrored first cell of characters/enemies/skins/sukuna.png.
# The two closed fists come from the second cell, with its own wrist origins.
static func setup() -> Dictionary:
	return {
		"order": ["upper0", "lower0", "hand0", "shoe0", "leg0", "shoe1", "leg1", "hip",
			"torso", "neck", "upper1", "lower1", "hand1", "hem", "collar", "head"],
		"scale": 2.46,
		"origin": Vector2(255, 314), "chin": Vector2(248, 172),
		"shoulder": [Vector2(297, 225), Vector2(174, 225)],
		"elbow": [Vector2(329, 272), Vector2(148, 271)],
		"wrist": [Vector2(355, 240), Vector2(178, 315)],
		"hip": [Vector2(279, 346), Vector2(218, 346)],
		"knee": [Vector2(296, 401), Vector2(195, 400)],
		"ankle": [Vector2(298, 452), Vector2(180, 450)],
		"ball": [Vector2(344, 515), Vector2(147, 516)],
		"fist": [Vector2(362, 262), Vector2(145, 290)],
		"axis": [Vector2(38, -12), Vector2(2, 41)]
	}
