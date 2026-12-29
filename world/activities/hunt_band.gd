extends Resource

# The hunting contest for ten levels. It borrows the ground and the enemies of a farm.
@export var levels: Vector2i
@export var area: int
# The safe zone that has to be open. Zero asks for the first forest quest instead.
@export var haven: int
# Zero keeps the level and the health of the farm.
@export var mob_level: int
@export var mob_hp: int
# Scores to reach, and what each of them pays once a day.
@export var goals: PackedInt32Array
@export var yen: PackedInt32Array
@export var stones: PackedInt32Array
@export var shards: PackedInt32Array
# Spent at the board of the dungeons.
@export var points: PackedInt32Array

func valid() -> bool:
	if levels.x < 1 or levels.y < levels.x or area <= 0 or haven < 0 or mob_level < 0 or mob_hp < 0 or goals.is_empty(): return false
	for list in [yen, stones, shards, points]:
		if list.size() != goals.size() or Array(list).any(func(amount: int) -> bool: return amount < 0): return false
	for i in goals.size():
		if goals[i] <= (goals[i - 1] if i > 0 else 0): return false
	return true

# How many goals this score reaches.
func reached(score: int) -> int:
	var count := 0
	for goal in goals: count += int(score >= goal)
	return count

func reward(index: int) -> String:
	return describe(yen[index], stones[index], shards[index], points[index])

static func describe(money: int, stone_count: int, shard_count: int, point_count: int) -> String:
	return "%d Yên  ·  %d Đá cường hóa  ·  %d Mảnh nguyền  ·  %d điểm phó bản" % [money, stone_count, shard_count, point_count]
