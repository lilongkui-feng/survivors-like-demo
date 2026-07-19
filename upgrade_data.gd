extends Resource
class_name UpgradeData

@export var id: String
@export var display_name: String
@export var description: String

enum UpgradeType {
	DAMAGE,
	ATTACK_SPEED,
	MOVE_SPEED,
	MAX_HP,
	PICKUP_RANGE,
	PENETRATION,
	PROJECTILE,
	CRIT_RATE,
	CRIT_DAMAGE,
	REGEN,
	SHIELD,
}

@export var upgrade_type: UpgradeType
@export var value_per_level: float = 1.0
@export var max_level: int = 5
