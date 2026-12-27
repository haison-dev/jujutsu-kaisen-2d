extends RefCounted

const Mission := preload("res://world/story/s05/mission.gd")
# Saved as numbers. Append only.
enum Step { OFFER, INVESTIGATE, SEWER, STAIRS, REPORT, COMPLETE }
enum Clue { SEAT, EXIT }
const ALL_CLUES := 1 << Clue.SEAT | 1 << Clue.EXIT
const CLUE_RANGE := 170.0

# Load once the mission script is compiled, including in standalone headless runs.
var mission: Mission = load("res://world/zones/theatre/s05.tres")
var step := Step.OFFER
var clues := 0
var identified := false

func valid() -> bool:
	return mission != null and mission.valid()

func snapshot() -> Dictionary:
	return {"step": int(step), "clues": clues, "identified": identified}

func restore(data: Variant, available: bool) -> bool:
	if not data is Dictionary or not data.get("step") is int or data.step not in Step.values(): return false
	if not data.get("clues") is int or data.clues < 0 or data.clues > ALL_CLUES: return false
	if not data.get("identified") is bool: return false
	if not available and data.step != Step.OFFER: return false
	# Both clues lead to the sewer, and only an identified victim reveals the clusters.
	if (data.clues == ALL_CLUES) != (data.step >= Step.SEWER): return false
	if data.step == Step.OFFER and data.clues != 0: return false
	if data.identified and data.step < Step.SEWER: return false
	if not data.identified and data.step > Step.SEWER: return false
	step = data.step
	clues = data.clues
	identified = data.identified
	return true

func theatre_open() -> bool:
	return step >= Step.INVESTIGATE

func sewer_open() -> bool:
	return step >= Step.SEWER

func has_clue(clue: Clue) -> bool:
	return clues & 1 << clue != 0

# Returns -1 when no unread clue is close enough.
func clue_near(point: Vector2, projection: Vector2) -> int:
	if step != Step.INVESTIGATE: return -1
	for clue: Clue in Clue.values():
		if not has_clue(clue) and ((mission.clue_positions[clue] - point) / projection).length() <= CLUE_RANGE: return clue
	return -1

func inspect(clue: Clue) -> bool:
	if step != Step.INVESTIGATE or has_clue(clue): return false
	clues |= 1 << clue
	if clues == ALL_CLUES: step = Step.SEWER
	return true

func identify() -> bool:
	if step != Step.SEWER or identified: return false
	identified = true
	return true

func clear_clusters() -> bool:
	if step != Step.SEWER or not identified: return false
	step = Step.STAIRS
	return true

func reach_stairs() -> bool:
	if step != Step.STAIRS: return false
	step = Step.REPORT
	return true
