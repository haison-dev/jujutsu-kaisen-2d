extends RefCounted

# Original joint references are in a 376 × 376 view of each 1254 px drawing.
const SCALE := 1254.0 / 376.0
const Pieces := preload("res://characters/figure/pieces.gd")
const Master := preload("res://characters/yuji/skins.gd")
const RIG := {
	"megumi": [[160,213], [220,109], [236,102], [259,146,289,172,316,146], [172,119,120,115,104,170], [157,221,253,219,293,304,332,344], -0.41, 0.88, 0.91],
	"nobara": [[170,199], [225,102], [238,96], [260,138,294,162,319,130], [184,102,120,101,97,156], [174,213,271,208,309,309,340,335], -0.23, 1.00, 0.94],
	"panda": [[161,234], [221,105], [235,101], [279,156,311,177,333,141], [163,99,88,121,83,161], [171,239,263,239,286,318,330,337], -0.42, 1.08, 0.89]
}

static func pt(row: Array, i := 0) -> Vector2:
	return Vector2(row[i], row[i+1]) * SCALE

static func data(id: String) -> Dictionary:
	var d := Master.of("run").duplicate(true)
	d.erase("web")
	d.erase("web_ink")
	var r: Array = RIG[id]
	d.id = id
	d.art.head = "run_head"
	d.art.hood = "run_hood"
	d.art.shoe = ["run_shoe", "run_shoe"]
	d.origin = pt(r[0])
	d.neck = pt(r[1])
	d.collar = d.neck
	d.hood_at = d.neck
	d.chin = pt(r[2])
	d.head_size = r[7]
	d.spine = 360.0 / d.origin.distance_to(d.neck)
	d.lean = Pieces.down(d.origin - d.neck) * -1
	d.hood = 0.19
	d.front = Rect2(0, 146*SCALE, 9999, 9999)
	for i in 2:
		var arm: Array = r[3+i]
		var leg: Array = r[5]
		d.shoulder[i] = pt(arm)
		d.elbow[i] = pt(arm, 2)
		d.wrist[i] = pt(arm, 4)
		d.cuff[i] = d.wrist[i]
		d.hand[i] = d.wrist[i] - d.elbow[i]
		d.palm[i] = Vector3(d.wrist[i].x, d.wrist[i].y, 999)
		d.arm[i] = 300.0 / (d.shoulder[i].distance_to(d.elbow[i]) + d.elbow[i].distance_to(d.wrist[i]))
		d.fist[i] = 1.0
		d.hip[i] = pt(leg)
		d.knee[i] = pt(leg,2)
		d.ankle[i] = pt(leg,4)
		d.ball[i] = pt(leg,6)
		d.leg[i] = 493.0 / (d.hip[i].distance_to(d.knee[i]) + d.knee[i].distance_to(d.ankle[i]))
		d.leg_girth[i] = r[8]
		d.sole[i] = r[6]
		d.shoe_size[i] = 0.94 if id != "nobara" else 1.08
	return d
