extends SceneTree
# Size of every body part on screen, per picture set, and its ratio to the run, the approved master.
# Usage: --script res://tools/figure/measure.gd -- yuji
var hero := "yuji"
var art := {}
func pic(id: String) -> Image:
	if not art.has(id):
		art[id] = Image.load_from_file("res://characters/%s/source/art/%s.png" % [hero, id]); art[id].convert(Image.FORMAT_RGBA8)
	return art[id]
# Width of the cloth across the bone, averaged over its middle part.
func wide(img: Image, a: Vector2, b: Vector2) -> float:
	var n := (b - a).normalized().orthogonal(); var sum := 0.0
	for k in 5:
		var c := a.lerp(b, 0.4 + 0.1 * k); var w := 0
		for s: float in [1.0, -1.0]:
			var i := 0.0
			while i < 200.0:
				var p := c + n * s * i
				if p.x < 0 or p.y < 0 or p.x >= img.get_width() or p.y >= img.get_height() or img.get_pixelv(p).a < 0.5: break
				i += 1.0
			w += int(i)
		sum += w
	return sum / 5.0
func area(img: Image, middle: Vector2, radius: float, skin: bool) -> float:
	var n := 0
	var r := img.get_used_rect()
	for y in range(r.position.y, r.end.y, 2): for x in range(r.position.x, r.end.x, 2):
		if radius > 0.0 and Vector2(x, y).distance_to(middle) > radius: continue
		var c := img.get_pixel(x, y)
		if c.a < 0.5: continue
		if skin and not (c.h > 0.02 and c.h < 0.12 and c.s > 0.15 and c.s < 0.72 and c.v > 0.6): continue
		if not skin and not (c.s > 0.55 and (c.h < (0.16 if hero == "megumi" else 0.05) or c.h > 0.93) and c.v > 0.3): continue
		n += 4
	return sqrt(n)
func _init() -> void:
	for name in OS.get_cmdline_user_args(): hero = name
	var home := "res://characters/%s/" % hero
	var moves: Variant = load(home + "moves.gd")
	var skins: Variant
	var table := {}; var ids := ["run"]
	if hero == "yuji":
		skins = load(home + "skins.gd")
		for id in skins.SETS: if id != &"run": ids.append(String(id))
	else:
		moves = moves.new()
		skins = moves
		ids.append_array(moves.rows.keys())
	for id in ids:
		var d: Dictionary = skins.of(id); var s: float = d.scale; var row := {}
		row["head width"] = pic(d.art.head).get_used_rect().size.x * d.head_size
		row["head height"] = pic(d.art.head).get_used_rect().size.y * d.head_size
		var axis: Vector2 = (d.neck - d.origin).normalized()
		var hip: Vector2 = (d.hip[0] + d.hip[1]) / 2.0
		row["hip to shoulder"] = ((d.shoulder[0] + d.shoulder[1]) / 2.0 - hip).dot(axis) * d.spine * s
		var pose: RefCounted
		if id != "run": pose = moves.painted(id)
		elif hero == "yuji": pose = moves.run(0.0, load(home + "run_pose.gd").new())
		else: pose = moves.run(0.0)
		var head := pic(d.art.head).get_used_rect()
		var top: Vector2 = pose.collar + ((d.chin - d.hood_at + Vector2(head.get_center().x, head.position.y) - d.chin) * d.head_size).rotated(pose.hood - d.hood)
		var chin: Vector2 = pose.collar + ((Vector2(d.chin.x, head.end.y) - d.hood_at) * d.head_size).rotated(pose.hood - d.hood)
		row["hip to chin"] = ((pose.hip[0] + pose.hip[1]) / 2.0).distance_to(chin)
		row["hip to head top"] = ((pose.hip[0] + pose.hip[1]) / 2.0).distance_to(top)
		row["head top height"] = -top.y
		for i in 2:
			var n := " far" if i == 0 else " near"
			var arm := pic(d.art.arm[i]); var leg := pic(d.art.leg[i]); var al: float = d.arm[i] * s; var ll: float = d.leg[i] * s
			row["upper arm" + n] = d.shoulder[i].distance_to(d.elbow[i]) * al
			row["forearm" + n] = d.elbow[i].distance_to(d.wrist[i]) * al
			row["sleeve width" + n] = wide(arm, d.elbow[i], d.wrist[i]) * s * d.arm_girth[i]
			row["fist" + n] = area(arm, Vector2(d.palm[i].x, d.palm[i].y), minf(d.palm[i].z, 210.0), true) * d.fist[i] * s
			row["thigh" + n] = d.hip[i].distance_to(d.knee[i]) * ll
			row["shin" + n] = d.knee[i].distance_to(d.ankle[i]) * ll
			row["whole leg" + n] = row["thigh" + n] + row["shin" + n]
			row["whole arm" + n] = row["upper arm" + n] + row["forearm" + n]
			row["thigh width" + n] = wide(leg, d.hip[i], d.knee[i]) * s * d.leg_girth[i]
			row["shin width" + n] = wide(leg, d.knee[i], d.ankle[i].lerp(d.knee[i], 0.25)) * s * d.leg_girth[i]
			row["shoe" + n] = area(pic(d.art.shoe[i]), Vector2.ZERO, 0.0, false) * d.shoe_size[i] * s
		table[id] = row
	print("%-18s" % "part", " ".join(ids.map(func(i: String): return "%12s" % i)))
	for part: String in table.run:
		var base: float = table.run[part]
		print("%-18s" % part, " ".join(ids.map(func(i: String): return "%5.0f (%.2f)" % [table[i][part], table[i][part] / base])))
	quit()
