extends RefCounted
# One pose of the whole character in picture pixels. x is forward, y is down, the ground is y = 0.
# Limb angles are measured from straight down, positive forward. Index 0 is the far side, 1 the near side.
var hips := Vector2.ZERO
var lean := 0.0
var spine := 1.0
var collar := Vector2.ZERO
var hood := 0.0
var head := 0.0
var bounce := 0.0
var shoulder: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var upper: Array[float] = [0.0, 0.0]
var lower: Array[float] = [0.0, 0.0]
var wrist: Array[float] = [0.0, 0.0]
var hip: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var ankle: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var pitch: Array[float] = [0.0, 0.0]
var toe: Array[float] = [0.0, 0.0]
# Where a run is in its cycle and which way it goes. gait is how much of the pose is the run.
var gait := 0.0
var phase := 0.0
var axis := Vector2.RIGHT

const SINGLE: Array[StringName] = [&"hips", &"lean", &"spine", &"collar", &"hood", &"head", &"bounce", &"gait"]
const PAIRS: Array[StringName] = [&"shoulder", &"upper", &"lower", &"wrist", &"hip", &"ankle", &"pitch", &"toe"]

func copy(from: RefCounted) -> void:
	mix(from, 1.0)

func mix(to: RefCounted, w: float) -> void:
	if to.gait > 0.0:
		phase = to.phase
		axis = to.axis
	for id in SINGLE: set(id, lerp(get(id), to.get(id), w))
	for id in PAIRS:
		var a: Array = get(id); var b: Array = to.get(id)
		for i in 2: a[i] = lerp(a[i], b[i], w)

# Moves the upper body with the hips and the spine. Feet stay where they are.
func shift(offset: Vector2, bend := 0.0) -> void:
	hips += offset
	lean += bend
	for i in 2:
		hip[i] += offset
		shoulder[i] = hips + (shoulder[i] + offset - hips).rotated(bend)
	collar = hips + (collar + offset - hips).rotated(bend)
	hood += bend * 0.7
