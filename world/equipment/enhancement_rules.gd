extends Resource

const MAX_LEVEL := 15
const BATCH := 5
@export var yen: PackedInt32Array
@export var stones: PackedInt32Array
@export var chance: PackedInt32Array

# Both offers aim for the next level. Charge for every roll, even on the first success.
func cost(level: int, attempts: int) -> Vector2i:
	return Vector2i(yen[level], stones[level]) * attempts

func probability(level: int, attempts: int) -> float:
	return 1.0 - pow(1.0 - chance[level] / 100.0, attempts)

func valid() -> bool:
	if yen.size() != MAX_LEVEL or stones.size() != MAX_LEVEL or chance.size() != MAX_LEVEL:
		return false
	for i in MAX_LEVEL:
		if yen[i] <= 0 or stones[i] <= 0 or chance[i] < 1 or chance[i] > 100:
			return false
	return true
