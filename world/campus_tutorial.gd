extends RefCounted

# Stage indices also select the existing HUD objective.
enum Progress { OFFERED, PRACTICE_CUT, PRACTICE_FLASH, COMPLETE }

var progress := int(Progress.OFFERED)
var dialogue := false
var approaching := false

func accept_training() -> bool:
	dialogue = false
	if progress == Progress.COMPLETE:
		return true
	if progress == Progress.OFFERED:
		progress = Progress.PRACTICE_CUT
	return false

func record_hit(in_campus: bool, action: int) -> void:
	if not in_campus:
		return
	if action == 3 and progress == Progress.PRACTICE_CUT:
		progress = Progress.PRACTICE_FLASH
	elif action == 5 and progress == Progress.PRACTICE_FLASH:
		progress = Progress.COMPLETE
