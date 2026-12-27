extends Resource

@export var hold_seconds: float
@export var hold_radius: float
@export var fan_range: float
@export var fan_half_width: float
@export var fan_charge: float
@export var fan_travel: float
@export var fan_damage: int
@export var nova_radius: float
@export var nova_charge: float
@export var nova_travel: float
@export var nova_damage: int
@export var cooldown: float
@export var empowered_cooldown: float

func valid() -> bool:
	for value in [hold_seconds, hold_radius, fan_range, fan_half_width, fan_charge, fan_travel,
			nova_radius, nova_charge, nova_travel, cooldown, empowered_cooldown]:
		if not is_finite(value) or value <= 0: return false
	return fan_damage > 0 and nova_damage > 0 and hold_radius > nova_radius and fan_range > fan_half_width
