extends Resource

@export var spawn_cooldown: float
@export var curse_attack_cooldown: float
@export var boss_attack_cooldown: float
@export var post_slam_attack_cooldown: float
@export var slam_cooldown: float
@export var curse_windup: float
@export var boss_windup: float
@export var boss_retarget_windup: float
@export var attack_pose_duration: float
@export var slam_charge_duration: float
@export var slam_retarget_charge: float
@export var slam_recovery_duration: float


func validation_error() -> String:
	var cooldowns := {
		"spawn_cooldown": spawn_cooldown,
		"curse_attack_cooldown": curse_attack_cooldown,
		"boss_attack_cooldown": boss_attack_cooldown,
		"post_slam_attack_cooldown": post_slam_attack_cooldown,
		"slam_cooldown": slam_cooldown,
	}
	for field in cooldowns:
		if not is_finite(cooldowns[field]) or cooldowns[field] < 0.0:
			return "%s must be finite and nonnegative." % field
	var durations := {
		"curse_windup": curse_windup,
		"boss_windup": boss_windup,
		"boss_retarget_windup": boss_retarget_windup,
		"attack_pose_duration": attack_pose_duration,
		"slam_charge_duration": slam_charge_duration,
		"slam_retarget_charge": slam_retarget_charge,
		"slam_recovery_duration": slam_recovery_duration,
	}
	for field in durations:
		if not is_finite(durations[field]) or durations[field] <= 0.0:
			return "%s must be finite and positive." % field
	if boss_retarget_windup > boss_windup or slam_retarget_charge > slam_charge_duration:
		return "Retarget durations must fit within the original windup."
	return ""
