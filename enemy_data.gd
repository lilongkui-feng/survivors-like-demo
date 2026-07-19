extends Resource
class_name EnemyData

@export var id: String
@export var display_name: String
@export var scene: PackedScene
@export var max_health: int = 20
@export var move_speed: float = 50.0
@export var contact_damage: int = 10
@export var xp_value: int = 5
@export var xp_drop_chance: float = 0.5
@export var projectile_speed: float = 0.0
@export var projectile_interval: float = 0.0
@export var projectile_damage: int = 0
