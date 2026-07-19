extends Area2D

## XP orb dropped by enemies. Attracts to player within range and adds XP on pickup.

@export var xp_value: int = 5
@export var attract_speed: float = 240.0

var _target: Node2D = null
var _attracting: bool = false


func _ready() -> void:
	add_to_group("xp_orb")
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	if not _attracting:
		var player := get_tree().get_first_node_in_group("player")
		if player:
			var dist := global_position.distance_to(player.global_position)
			if dist < GameState.pickup_range:
				_attracting = true
				_target = player
	elif _target and is_instance_valid(_target):
		var dir := global_position.direction_to(_target.global_position)
		global_position += dir * attract_speed * delta
		if global_position.distance_to(_target.global_position) < 10.0:
			_collect()


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		_collect()


func _collect() -> void:
	GameState.add_experience(xp_value)
	queue_free()
