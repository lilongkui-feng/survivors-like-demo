extends Area2D
class_name CritExplosion

## Small area explosion triggered on crit kill.
## When chain_enabled is true, chains to nearby enemies.

@export var explosion_damage: int = 15
var chain_enabled: bool = false
var chain_range: float = 120.0


func _ready() -> void:
	add_to_group("crit_explosion")
	body_entered.connect(_on_body_entered)
	# Auto-remove after brief delay
	get_tree().create_timer(0.15).timeout.connect(queue_free)


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("enemy") and body.has_node("HealthComponent"):
		var hc: HealthComponent = body.get_node("HealthComponent")
		hc.take_damage(explosion_damage)
		
		# Chain explosion: if enemy dies, chain to nearby enemies
		if chain_enabled and hc.current_health <= 0:
			_chain_to_nearby(body.global_position)


func _chain_to_nearby(pos: Vector2) -> void:
	for enemy in get_tree().get_nodes_in_group("enemy"):
		if enemy == null or not is_instance_valid(enemy):
			continue
		var dist := pos.distance_to(enemy.global_position)
		if dist < chain_range and dist > 10.0:
			if enemy.has_node("HealthComponent"):
				enemy.get_node("HealthComponent").take_damage(int(explosion_damage * 0.7))
			# Small shake for chain
			var shake := get_tree().get_first_node_in_group("screen_shake")
			if shake and shake.has_method("shake"):
				shake.shake(3.0, 0.1)
