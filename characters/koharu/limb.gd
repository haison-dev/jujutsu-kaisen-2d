extends Bone2D

const PIVOT := 31.0
const ROWS := 96
const HALF_WIDTH := 24.0

var bend := 0.0
var pitch := 0.0
var wrist := 0.0
var grip: Marker2D
var layer := 3
var surface: Polygon2D
var points := PackedVector2Array()


func _ready() -> void:
	if name.ends_with("Arm"):
		grip = Marker2D.new()
		grip.name = "Grip"
		add_child(grip)
		layer = $Sleeve.z_index
	else:
		build_leg()
	deform()


func build_leg() -> void:
	surface = Polygon2D.new()
	surface.texture = $Preview.texture
	surface.z_index = $Preview.z_index
	if name == "FarLeg":
		surface.modulate = Color(0.83, 0.83, 0.88)
	add_child(surface)
	$Preview.hide()

	# Each pair of UVs describes one horizontal slice of the boot atlas.
	var coords := PackedVector2Array()
	var faces := []
	for i in ROWS + 1:
		var y := i - 10.0
		var center := 237.0 + 41.0 * (1.0 - smoothstep(0, 29, y))
		var v := clampf(561.0 + y * 5.2 - 31.0 * smoothstep(0, 30, y) * (1.0 - smoothstep(33, 69, y)), 511.0, 1000.0)
		coords.append(Vector2(center - 164, v))
		coords.append(Vector2(center + 164, v))
		if i > 0:
			var j := i * 2
			faces.append(PackedInt32Array([j - 2, j - 1, j]))
			faces.append(PackedInt32Array([j, j - 1, j + 1]))
	points.resize(coords.size())
	surface.uv = coords
	surface.polygons = faces


func tip() -> Vector2:
	return Vector2.DOWN * PIVOT + Vector2.DOWN.rotated(bend) * (get_length() - PIVOT)


func deform() -> void:
	if grip:
		grip.position = tip()
		grip.rotation = bend
		$Elbow.rotation = bend
		$Elbow/Wrist.rotation = wrist
		# Rotate around the palm so the sword stays seated in the fist.
		$Elbow/Wrist.position = Vector2(0, get_length() - PIVOT) - Vector2.DOWN.rotated(wrist) * 8
		$Sleeve.z_index = layer
		$Elbow/Guard.z_index = layer
		$Elbow/Wrist/Fist.z_index = layer
		return

	var ankle := tip()
	var shin := Vector2.DOWN.rotated(bend)
	var boot := Vector2.DOWN.rotated(bend + pitch)
	for i in ROWS + 1:
		var y := i - 10.0
		var u := clampf((y - 17.0) / 28.0, 0, 1)
		var axis := Vector2.DOWN * y
		if y > 17:
			axis += (shin - Vector2.DOWN) * (14 * u * u + maxf(0, y - 45))
		# Blend ankle rotation into the shin, leaving the sole rigid.
		var angle := bend * u + pitch * clampf((y - 32) / 19.0, 0, 1)
		axis += (shin - boot) * 9.0 * clampf((y - 30) / 21.0, 0, 1)
		if y >= 51:
			axis = ankle + boot * (y - get_length())
		var across := Vector2.RIGHT.rotated(angle) * HALF_WIDTH
		points[2 * i] = axis - across
		points[2 * i + 1] = axis + across
	surface.polygon = points
