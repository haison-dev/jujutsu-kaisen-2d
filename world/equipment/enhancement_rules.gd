extends Resource

const MAX_LEVEL := 15
@export var yen: PackedInt32Array
@export var stones: PackedInt32Array
@export var chance: PackedInt32Array

func valid() -> bool:
	if yen.size() != MAX_LEVEL or stones.size() != MAX_LEVEL or chance.size() != MAX_LEVEL:
		return false
	for i in MAX_LEVEL:
		if yen[i] <= 0 or stones[i] <= 0 or chance[i] < 1 or chance[i] > 100:
			return false
	return true
