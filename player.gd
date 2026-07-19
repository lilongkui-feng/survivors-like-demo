extends CharacterBody2D

@export var move_speed: float = 170.0
@export var map_width: int = 1280
@export var map_height: int = 720

var facing_direction: Vector2 = Vector2.RIGHT:
	set(v):
		if v.length_squared() > 0.001:
			facing_direction = v.normalized()

var invincible_timer: float = 0.0


func _ready() -> void:
	add_to_group("player")
	var hurtbox := get_node_or_null("Hurtbox") as Area2D
	if hurtbox:
		hurtbox.add_to_group("player_hurtbox")
		hurtbox.area_entered.connect(_on_hurtbox_area_entered)


func _on_hurtbox_area_entered(area: Area2D) -> void:
	if area.is_in_group("enemy_bullet"):
		take_damage(area.get("damage") if "damage" in area else 10)


func _physics_process(_delta: float) -> void:
	var input_dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if input_dir.length_squared() > 0.001:
		facing_direction = input_dir
	velocity = input_dir * move_speed
	move_and_slide()

	var half_size := Vector2(6, 6)
	global_position = global_position.clamp(
		Vector2.ZERO + half_size,
		Vector2(map_width, map_height) - half_size
	)


func take_damage(amount: int) -> void:
	if invincible_timer > 0.0:
		return
	
	# Shield absorbs damage before HP (synergy system)
	var absorbed: int = mini(amount, int(GameState.current_shield_hp))
	GameState.current_shield_hp -= absorbed
	var final_damage: int = amount - absorbed
	GameState.player_health -= final_damage
	
	invincible_timer = 0.6
	
	# Screen shake on damage
	var shake := get_tree().get_first_node_in_group("screen_shake")
	if shake and shake.has_method("shake"):
		shake.shake(5.0, 0.2)
	
	if GameState.player_health <= 0:
		GameState.is_game_over = true
		GameState.game_over.emit()


func _process(delta: float) -> void:
	if invincible_timer > 0.0:
		invincible_timer -= delta
		modulate.a = 0.3 if int(invincible_timer * 12) % 2 == 0 else 1.0
	else:
		modulate = Color.WHITE
