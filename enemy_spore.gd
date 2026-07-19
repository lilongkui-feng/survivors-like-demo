extends EnemyBase

## Spore enemy: stands still and shoots projectiles periodically.

const ENEMY_BULLET = preload("res://scenes/enemy/enemy_bullet.tscn")


func _ready() -> void:
	super._ready()
	var timer := get_node_or_null("ShootTimer") as Timer
	if timer:
		var interval := enemy_data.projectile_interval if enemy_data else 0.8
		timer.wait_time = max(0.3, interval)
		timer.timeout.connect(_on_shoot)
		timer.start()


func _physics_process(delta: float) -> void:
	# Spore doesn't chase — just sits in place
	move_and_slide()

	for i in get_slide_collision_count():
		var coll := get_slide_collision(i)
		if coll.get_collider().is_in_group("player"):
			coll.get_collider().take_damage(contact_damage)

	# Spore uses the shared four-direction idle animation until its projectile pass is rebuilt.
	if animator:
		animator.play("idle_down")


func _on_shoot() -> void:
	var player := get_tree().get_first_node_in_group("player")
	if not player or not is_inside_tree():
		return
	if animator:
		animator.play("idle_down")
		get_tree().create_timer(0.6).timeout.connect(_play_idle)

	var bullet = ENEMY_BULLET.instantiate()
	bullet.global_position = global_position
	bullet.direction = global_position.direction_to(player.global_position)
	bullet.speed = enemy_data.projectile_speed if enemy_data else 120.0
	bullet.damage = enemy_data.projectile_damage if enemy_data else 10
	bullet.owner_node = self
	get_parent().add_child(bullet)


func _play_idle() -> void:
	if animator:
		animator.play("idle_down")
