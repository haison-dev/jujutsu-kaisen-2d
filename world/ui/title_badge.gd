extends RefCounted

const Look := preload("res://world/ui/hud_look.gd")
const FONT_SIZE := 21
const HALF_HEIGHT := 21.0
const INK := Color("170f21")

class Inlay:
	var points: PackedVector2Array
	var light: Color
	var shade: Color

	func _init(top: String, bottom: String, coords: Array[int]) -> void:
		points = make_path(coords)
		light = Color(top)
		shade = Color(bottom)

	# Coordinates are pairs in world units, measured outwards from the end of the label.
	static func make_path(coords: Array[int]) -> PackedVector2Array:
		var points := PackedVector2Array()
		for i in range(0, coords.size(), 2):
			points.append(Vector2(coords[i], coords[i + 1]))
		return points

class Frame:
	var top: Color
	var bottom: Color
	var rim: Color
	var edge: PackedVector2Array
	var inlays: Array[Inlay]
	var _face := PackedVector2Array()
	var _half_width := -1.0

	func _init(light: String, shade: String, metal: String, profile: Array[int], details: Array[Inlay]) -> void:
		top = Color(light)
		bottom = Color(shade)
		rim = Color(metal)
		edge = Inlay.make_path(profile)
		inlays = details

	# The frame moves each tick, but its local contour only changes with the text width.
	func face(half: float) -> PackedVector2Array:
		if half != _half_width:
			_half_width = half
			_face.resize(edge.size() * 2)
			for i in edge.size():
				var point := edge[i] + Vector2(half, 0)
				_face[i] = point
				_face[-i - 1] = Vector2(-point.x, point.y)
		return _face

# Echo the emblems in the collection with broad facets that stay visible at 720p.
static var _frames: Dictionary[String, Frame] = {
	"title_student": Frame.new("355a9e", "142040", "f2d69e",
		[10,-14, 16,-17, 29,-15, 40,-9, 35,0, 40,10, 24,10, 17,17, 6,14], [
			Inlay.new("81c4ff", "435ca3", [8,-10, 35,-6, 31,0, 36,7, 12,7]),
			Inlay.new("fff8df", "bfaa9e", [6,-9, 13,-11, 19,-8, 25,-11, 31,-9, 29,5, 24,4, 19,7, 13,4, 8,5]),
			Inlay.new("685263", "292341", [18,-8, 20,-8, 20,6, 18,6]),
			Inlay.new("fff5ac", "f19928", [12,8, 19,10, 26,8, 19,15]),
		]),
	"title_rescuer": Frame.new("bf395d", "570e33", "ffd091",
		[4,-14, 11,-17, 19,-15, 25,-17, 34,-15, 39,-10, 40,-2, 37,4, 26,12, 21,17, 13,17, 6,14], [
			Inlay.new("ffdf97", "f29b51", [5,-2, 13,6, 20,10, 28,6, 37,-3, 34,4, 21,15, 15,14, 8,8]),
			Inlay.new("fff5d0", "ffc886", [7,-7, 10,-12, 16,-13, 20,-10, 24,-13, 30,-12, 33,-7, 31,-1, 20,8, 9,-1]),
			Inlay.new("ff6770", "dc002b", [10,-7, 13,-10, 16,-10, 20,-6, 24,-10, 28,-10, 30,-7, 29,-3, 20,5, 11,-3]),
			Inlay.new("fffdf6", "ffb7cd", [12,-6, 14,-9, 17,-8, 14,-4]),
		]),
	"title_survivor": Frame.new("635686", "251c38", "c6c5ff",
		[3,-14, 8,-17, 30,-13, 33,-7, 43,-5, 39,1, 41,9, 34,8, 31,15, 17,17, 14,12, 8,14], [
			Inlay.new("e6f6ff", "7381ad", [8,-13, 28,-10, 29,-6, 24,-5, 21,7, 17,8, 20,-6, 15,-7, 12,6, 8,5, 11,-8, 7,-9]),
			Inlay.new("d7dfff", "7a88bc", [29,-4, 38,-2, 34,2, 30,1, 32,6, 25,10]),
			Inlay.new("eeb8ff", "a832eb", [5,5, 11,3, 18,9, 25,4, 33,5, 29,11, 25,9, 18,14, 10,8, 7,10]),
		]),
	"title_grade_two": Frame.new("138782", "103737", "ffe29d",
		[4,-14, 17,-17, 32,-13, 32,-9, 42,-10, 38,-1, 42,8, 31,7, 28,12, 18,17, 9,14], [
			Inlay.new("fff4be", "bf672a", [4,-10, 17,-15, 30,-10, 28,4, 23,10, 17,14, 10,10, 6,4]),
			Inlay.new("78432a", "40212b", [7,-8, 17,-12, 27,-8, 25,4, 17,11, 9,4]),
			Inlay.new("caffff", "29e0de", [9,-4, 17,-9, 25,-4, 25,0, 17,-5, 9,0]),
			Inlay.new("caffff", "29e0de", [10,3, 17,-2, 24,3, 22,6, 17,2, 12,6]),
			Inlay.new("acffff", "21ac9c", [31,-6, 38,-7, 34,-1, 38,5, 30,4]),
		]),
	"title_best_friend": Frame.new("bf5124", "601633", "ffbc5e",
		[7,-14, 12,-17, 27,-17, 32,-11, 43,-13, 41,-4, 36,1, 43,9, 33,10, 27,16, 13,14], [
			Inlay.new("ff8680", "d61243", [6,-6, 33,-7, 40,-10, 34,0, 39,7, 30,5, 25,12, 11,9]),
			Inlay.new("fff9d9", "ed976b", [4,-3, 9,-8, 15,-7, 18,-4, 17,-2, 12,-3, 17,0, 17,3, 12,6, 5,2]),
			Inlay.new("fff9d9", "ed976b", [20,-4, 24,-7, 29,-8, 34,-3, 33,2, 26,6, 21,3, 21,0, 26,-3, 21,-2]),
			Inlay.new("fff8ad", "ffb127", [12,-13, 18,-10, 17,-15, 22,-15, 21,-10, 27,-13, 19,-6]),
			Inlay.new("fff18f", "fe9a23", [12,8, 19,6, 26,8, 19,12]),
		]),
	"title_grade_one": Frame.new("596eba", "191d55", "e1f4ff",
		[3,-14, 15,-17, 23,-12, 33,-15, 31,-8, 43,-11, 41,-3, 35,3, 38,7, 29,12, 16,17, 6,14], [
			Inlay.new("fffdf7", "9aacdc", [4,-10, 15,-15, 26,-10, 24,4, 15,13, 6,4]),
			Inlay.new("414662", "1c2857", [7,-8, 15,-12, 23,-8, 21,3, 15,9, 9,3]),
			Inlay.new("fff69f", "ff9b21", [7,-1, 15,-8, 23,-1, 22,4, 15,-2, 8,4]),
			Inlay.new("ffffff", "aaade4", [19,13, 31,3, 34,-5, 40,-8, 38,-2, 31,4, 35,6, 28,9]),
			Inlay.new("fffbe7", "aabff4", [26,4, 27,-8, 31,-12, 30,-2]),
		]),
	"title_domain": Frame.new("4c30a8", "1d103b", "b5a3ff",
		[5,-14, 12,-17, 24,-17, 33,-12, 37,-5, 44,-2, 44,2, 37,5, 33,12, 24,17, 12,17, 5,14], [
			Inlay.new("d2bcff", "6354df", [4,-2, 7,-10, 15,-15, 23,-14, 30,-9, 33,0, 30,9, 23,14, 15,15, 7,10]),
			Inlay.new("51188b", "170e49", [7,-2, 10,-9, 16,-12, 23,-11, 28,-7, 30,0, 28,7, 23,11, 16,12, 10,9]),
			Inlay.new("d5ffff", "47c1ff", [4,1, 13,-2, 9,1, 19,4, 28,1, 24,-2, 40,0, 28,5, 18,7, 8,5]),
			Inlay.new("ffffff", "62d6ff", [15,-3, 19,-10, 23,-3, 19,1]),
		]),
	"title_hunter": Frame.new("347940", "112e2c", "a8f967",
		[4,-14, 7,-10, 12,-10, 16,-17, 24,-17, 28,-10, 34,-10, 44,-3, 44,3, 34,10, 28,10, 24,17, 16,17, 12,10, 7,10, 4,14], [
			Inlay.new("d5ff90", "73d839", [3,-2, 10,-2, 10,2, 3,2]),
			Inlay.new("d5ff90", "73d839", [30,-2, 41,-2, 41,2, 30,2]),
			Inlay.new("d5ff90", "73d839", [8,-5, 15,-12, 18,-12, 20,-15, 22,-12, 25,-12, 32,-5, 32,5, 25,12, 22,12, 20,15, 18,12, 15,12, 8,5]),
			Inlay.new("122337", "191327", [11,-4, 16,-9, 24,-9, 29,-4, 29,4, 24,9, 16,9, 11,4]),
			Inlay.new("ffd5ff", "ac33ff", [13,3, 16,-4, 18,0, 22,-8, 26,2, 23,6, 18,7]),
		]),
	"title_star": Frame.new("167eab", "10304e", "7df8ff",
		[5,-14, 13,-17, 22,-11, 32,-10, 44,-16, 44,-9, 40,-3, 43,-2, 38,6, 26,11, 18,17, 8,14], [
			Inlay.new("fff6aa", "d8801c", [20,-4, 32,-7, 42,-13, 38,-5, 28,1, 37,-1, 31,5, 19,9]),
			Inlay.new("fffef2", "98f7ff", [2,0, 12,-4, 16,-15, 20,-4, 31,0, 20,4, 16,14, 12,4]),
			Inlay.new("3aa8de", "1379bf", [16,-10, 19,-2, 25,0, 17,0, 16,10, 13,2, 7,0, 15,0]),
		]),
	"title_special": Frame.new("a336b6", "400d5b", "ffdb77",
		[4,-14, 10,-10, 18,-17, 27,-10, 36,-13, 34,-5, 43,0, 34,5, 36,13, 27,10, 18,17, 10,10, 4,14], [
			Inlay.new("fff5ac", "d77928", [3,0, 18,-15, 33,0, 18,15]),
			Inlay.new("fa98ff", "7d08ca", [7,0, 18,-11, 29,0, 18,11]),
			Inlay.new("fffaff", "f7afff", [7,0, 18,-11, 15,-2, 23,0, 14,1, 18,11]),
			Inlay.new("fff9ca", "ffc33f", [30,-7, 34,-10, 33,-4, 39,0, 33,4, 34,10, 30,7, 34,0]),
		]),
	"title_king": Frame.new("b60e30", "300f20", "ff7155",
		[3,-14, 9,-11, 16,-17, 23,-13, 32,-7, 40,-13, 44,-15, 45,-7, 40,3, 30,9, 24,17, 12,13, 5,14], [
			Inlay.new("ff6958", "a40535", [21,1, 34,-4, 42,-11, 40,-2, 34,4, 24,9]),
			Inlay.new("fffbb7", "e98926", [3,-9, 12,-4, 17,-14, 23,-5, 32,-10, 27,2, 8,2]),
			Inlay.new("ffda67", "e87120", [8,4, 27,4, 25,8, 10,8]),
			Inlay.new("581133", "db1746", [13,-3, 17,-9, 21,-3, 17,1]),
			Inlay.new("ff9765", "ff043c", [12,10, 23,10, 22,14]),
		]),
	"title_shibuya": Frame.new("25559a", "19183c", "81c6ff",
		[5,-14, 9,-17, 18,-17, 18,-12, 25,-12, 25,-17, 33,-17, 33,-11, 41,-11, 41,7, 36,7, 36,13, 27,13, 23,17, 11,17, 7,14], [
			Inlay.new("92eaff", "6388ea", [10,-14, 15,-14, 15,9, 10,9]),
			Inlay.new("d3f9ff", "5983db", [27,-14, 31,-14, 31,8, 27,8]),
			Inlay.new("a7e2ff", "4666ab", [34,-8, 38,-8, 38,4, 34,4]),
			Inlay.new("ff947d", "eb1532", [3,-11, 10,-9, 26,-9, 33,-11, 30,-5, 5,-5]),
			Inlay.new("ff363a", "c0052a", [8,-5, 13,-5, 13,-1, 22,-1, 22,-5, 27,-5, 27,-1, 31,-1, 31,2, 27,2, 28,11, 23,12, 22,2, 13,2, 12,12, 7,11, 8,2, 4,2, 4,-1, 8,-1]),
		]),
	"title_peak": Frame.new("b56617", "54222a", "ffe985",
		[4,-14, 10,-11, 14,-16, 21,-17, 28,-13, 31,-8, 36,-11, 43,-4, 47,5, 39,6, 42,11, 27,11, 20,17, 8,14], [
			Inlay.new("fffed2", "ffc32b", [7,-4, 11,-11, 17,-15, 23,-14, 28,-9, 29,-2, 24,6, 11,5]),
			Inlay.new("653134", "8b3425", [3,8, 17,-10, 27,0, 33,-7, 43,5]),
			Inlay.new("ffffff", "ffeab0", [2,8, 17,-8, 26,2, 33,-4, 43,5, 33,0, 29,5, 18,-2, 15,3, 13,1]),
			Inlay.new("ffdb46", "d67820", [8,8, 18,0, 19,7, 24,4, 30,7]),
			Inlay.new("ff7262", "cc0733", [5,9, 19,10, 38,8, 27,10, 20,15]),
		]),
}

static func draw(layer: CanvasItem, font: Font, center: Vector2, label: String, scale: float, title_id: String) -> void:
	var frame: Frame = _frames.get(title_id, _frames["title_student"])
	var half := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x * 0.5
	var face := frame.face(half)
	layer.draw_set_transform(center)
	Look.shaded(layer, face, frame.top, frame.bottom)
	Look.outline(layer, face, INK, 5)
	Look.outline(layer, face, frame.rim, 2)
	for side: float in [-1.0, 1.0]:
		layer.draw_set_transform(center + Vector2(side * half, 0), 0, Vector2(side, 1))
		for piece in frame.inlays:
			Look.shaded(layer, piece.points, piece.light, piece.shade)
	layer.draw_set_transform(Vector2.ZERO)
	var baseline := center + Vector2(-half, (font.get_ascent(FONT_SIZE) - font.get_descent(FONT_SIZE)) * 0.5)
	layer.draw_string_outline(font, baseline, label, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, 4, INK, 3, 0, 0, scale)
	layer.draw_string(font, baseline, label, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, Color.WHITE, 3, 0, 0, scale)
