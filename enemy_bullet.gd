extends Area2D

var direction: Vector2
var speed: float = 150.0
var damage: int = 10
var owner_node: Node


func _ready() -> void:
	add_to_group("enemy_bullet")
	area_entered.connect(_on_area_entered)
	body_entered.connect(_on_body_entered)
	direction = direction.normalized()
	# Auto-remove after 6 seconds
	get_tree().create_timer(6.0).timeout.connect(queue_free)


func _physics_process(delta: float) -> void:
	global_position += direction * speed * delta


func _on_area_entered(area: Area2D) -> void:
	if area.is_in_group("player_hurtbox"):
		var player := area.get_parent() as Node2D
		if player and player.has_method("take_damage"):
			player.take_damage(damage)
		queue_free()


func _on_body_entered(body: Node2D) -> void:
	# Enemy projectiles only stop on the world; never on other enemies.
	if body is StaticBody2D:
		queue_free()
