extends RefCounted

const JOINTS := {"id": "panda", "scale": 0.84, "origin": Vector2(620, 780), "neck": Vector2(745, 330), "lean": 0.30, "spine": 0.95,
	"shoulder": [Vector2(905, 500), Vector2(590, 318)], "elbow": [Vector2(1000, 580), Vector2(330, 362)], "wrist": [Vector2(1080, 525), Vector2(275, 480)],
	"cuff": [Vector2(1080, 525), Vector2(275, 480)], "hand": [Vector2(0.50, -0.87), Vector2(-0.1, 1.0)], "palm": [Vector3(1080, 525, 999), Vector3(275, 480, 999)],
	"arm": [1.15, 0.85], "arm_girth": [0.88, 0.86], "fist": [0.85, 0.85], "arm_soft": [55.0, 90.0],
	"hip": [Vector2(620, 780), Vector2(620, 780)], "knee": [Vector2(880, 800), Vector2(880, 800)], "ankle": [Vector2(948, 1025), Vector2(948, 1025)],
	"ball": [Vector2(1105, 1105), Vector2(1105, 1105)], "sole": [-0.38, -0.38], "shoe_size": [1.13, 1.13], "leg": [1.13, 1.13], "leg_girth": [1.13, 1.13], "leg_soft": 110.0, "sock": Vector2(-75, 40), "shoe_over": true,
	"collar": Vector2(775, 345), "chin": Vector2(800, 350), "head_size": 1.12, "front": Rect2(0, 0, 440, 9999), "near_leg_over": true, "toe_soft": 0.3, "bend_axis": Vector2(-0.65, -0.76),
	"web": [Vector2(712, 890), Vector2(765, 860), Vector2(775, 910), Vector2(752, 940)], "web_ink": Vector2(700, 860), "far_arm": Color(0.80, 0.78, 0.84), "far_leg": Color(0.76, 0.74, 0.82)}
