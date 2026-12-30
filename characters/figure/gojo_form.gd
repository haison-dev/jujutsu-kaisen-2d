extends RefCounted

# Points in the original campus painting, facing right, measured before packing.
static func setup() -> Dictionary:
	return {
		"order": ["upper0", "lower0", "hand0", "shoe0", "leg0", "shoe1", "leg1",
			"hip", "torso", "neck", "upper1", "lower1", "hand1", "hem", "collar", "head"],
		"scale": 1.65, "origin": Vector2(235, 561), "chin": Vector2(220, 320),
		"shoulder": [Vector2(311, 400), Vector2(142, 402)],
		"elbow": [Vector2(342, 485), Vector2(111, 479)],
		"wrist": [Vector2(343, 529), Vector2(162, 532)],
		"hip": [Vector2(280, 584), Vector2(186, 580)],
		"knee": [Vector2(299, 678), Vector2(158, 677)],
		"ankle": [Vector2(306, 790), Vector2(129, 790)],
		"ball": [Vector2(368, 863), Vector2(102, 863)],
		"fist": [Vector2(167, 524), Vector2(167, 524)],
		"axis": [Vector2.DOWN, Vector2.DOWN]
	}
