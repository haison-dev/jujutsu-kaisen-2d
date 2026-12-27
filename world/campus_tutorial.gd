extends RefCounted

# Stage indices also select the existing HUD objective.
enum Progress { OFFERED, PRACTICE_CUT, PRACTICE_FLASH, COMPLETE }

var progress := int(Progress.OFFERED)
var dialogue := false
var approaching := false
# The two skills Gojo asks for, in order.
var skills: Array[StringName] = [&"flash_cut", &"black_flash"]

func accept_training() -> bool:
	dialogue = false
	if progress == Progress.COMPLETE:
		return true
	if progress == Progress.OFFERED:
		progress = Progress.PRACTICE_CUT
	return false

# The skill to land on the straw dummy now, or an empty name.
func skill() -> StringName:
	return skills[progress - Progress.PRACTICE_CUT] if progress in [Progress.PRACTICE_CUT, Progress.PRACTICE_FLASH] else &""

func record_hit(in_campus: bool, id: StringName) -> void:
	if in_campus and not id.is_empty() and id == skill(): progress += 1
