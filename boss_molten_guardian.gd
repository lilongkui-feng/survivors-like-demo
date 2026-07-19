extends EnemyBase
class_name BossMoltenGuardian

const XP_ORB = preload("res://scenes/items/xp_orb.tscn")
const DEATH_PARTICLE = preload("res://scenes/particles/death_particle.tscn")

enum State { CHASE, CHARGE_WINDUP, CHARGE, RADIAL_WINDUP, RADIAL }
const ENEMY_BULLET = preload("res://scenes/enemy/enemy_bullet.tscn")

@export var charge_speed: float = 350.0
@export var charge_damage: int = 30
@export var radial_count: int = 12
@export var radial_speed: float = 120.0
@export var radial_damage: int = 15

var _state: int = State.CHASE
var _state_timer: float = 0.0
var _charge_dir: Vector2
var _boss_elapsed: float = 0.0
var _is_frenzy: bool = false
var _hp_bar: ProgressBar = null


func _ready() -> void:
	super._ready()
	
	# Boss config
	if health_component:
		health_component.max_health = 500
		health_component.current_health = 500
		health_component.health_changed.connect(_on_boss_health_changed)
	scale = Vector2(2.0, 2.0)
	contact_damage = 20
	move_speed = 40.0
	xp_value = 200
	
	add_to_group("boss")
	
	# Override death handler
	if health_component and health_component.died.is_connected(_on_died):
		health_component.died.disconnect(_on_died)
	if health_component:
		health_component.died.connect(_on_boss_died)
	
	_create_hp_bar()


func _create_hp_bar() -> void:
	if not is_inside_tree():
		return
	_hp_bar = ProgressBar.new()
	_hp_bar.max_value = health_component.max_health
	_hp_bar.value = health_component.current_health
	_hp_bar.size = Vector2(200, 12)
	_hp_bar.modulate = Color(1.0, 0.3, 0.1, 0.9)
	_hp_bar.show_percentage = false
	_hp_bar.position = Vector2(-100, -40)
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.2, 0.0, 0.0, 0.8)
	_hp_bar.add_theme_stylebox_override("background", style)
	var fg = StyleBoxFlat.new()
	fg.bg_color = Color(1.0, 0.15, 0.05, 1.0)
	_hp_bar.add_theme_stylebox_override("fill", fg)
	add_child(_hp_bar)


func _on_boss_health_changed(current: int, _max: int) -> void:
	if _hp_bar:
		_hp_bar.value = current


func _physics_process(delta: float) -> void:
	_boss_elapsed += delta
	_is_frenzy = GameState.time_elapsed > 180.0
	
	match _state:
		State.CHASE:
			_update_chase(delta)
		State.CHARGE_WINDUP:
			_update_windup(delta)
		State.CHARGE:
			_update_charge(delta)
		State.RADIAL_WINDUP:
			_update_windup(delta)
		State.RADIAL:
			_update_radial(delta)


func _update_chase(delta: float) -> void:
	var player := get_tree().get_first_node_in_group("player")
	var dir := Vector2.DOWN
	if player:
		dir = global_position.direction_to(player.global_position)
		velocity = dir * move_speed
	move_and_slide()

	_play_move_animation(dir)

	# Contact damage
	for i in get_slide_collision_count():
		var coll := get_slide_collision(i)
		if coll.get_collider().is_in_group("player"):
			coll.get_collider().take_damage(contact_damage)

	_state_timer += delta
	if _state_timer >= 4.0:
		_state_timer = 0.0
		if randi() % 2 == 0:
			_enter_state(State.CHARGE_WINDUP)
		else:
			_enter_state(State.RADIAL_WINDUP)


func _enter_state(new_state: int) -> void:
	_state = new_state
	_state_timer = 0.0
	velocity = Vector2.ZERO
	
	match new_state:
		State.CHARGE_WINDUP:
			if animator:
				animator.play("idle_down")
			var p := get_tree().get_first_node_in_group("player")
			if p:
				_charge_dir = global_position.direction_to(p.global_position)
			# Red telegraph
			modulate = Color(1.0, 0.1, 0.1, 0.8)
			scale = Vector2(2.2, 2.2)
		
		State.RADIAL_WINDUP:
			if animator:
				animator.play("idle_down")
			# Purple telegraph
			modulate = Color(0.8, 0.2, 1.0, 0.8)
			scale = Vector2(2.2, 2.2)


func _update_windup(delta: float) -> void:
	_state_timer += delta
	# Pulsing telegraph
	modulate.a = 0.6 + 0.4 * sin(_state_timer * 12.0)
	
	var windup_time: float = 1.0
	if _state == State.RADIAL_WINDUP:
		windup_time = 1.5
	if _is_frenzy:
		windup_time *= 0.7
	
	if _state_timer >= windup_time:
		if _state == State.CHARGE_WINDUP:
			_do_charge()
		else:
			_do_radial()


func _do_charge() -> void:
	_state = State.CHARGE
	if animator:
		animator.play("walk_down")
	modulate = Color(1, 1, 1, 1)
	scale = Vector2(2.0, 2.0)
	velocity = _charge_dir * charge_speed


func _update_charge(delta: float) -> void:
	move_and_slide()
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		if c.get_collider().is_in_group("player"):
			c.get_collider().take_damage(charge_damage)
	
	_state_timer += delta
	if _state_timer >= 0.8 or get_slide_collision_count() > 0:
		_enter_state(State.CHASE)


func _do_radial() -> void:
	_state = State.RADIAL
	if animator:
		animator.play("walk_down")
	modulate = Color(1, 1, 1, 1)
	scale = Vector2(2.0, 2.0)
	_state_timer = 0.0
	
	var count := radial_count + (4 if _is_frenzy else 0)
	var speed := radial_speed * (1.2 if _is_frenzy else 1.0)
	
	for i in range(count):
		var angle := i * (TAU / count)
		var b := ENEMY_BULLET.instantiate()
		b.global_position = global_position
		b.direction = Vector2(cos(angle), sin(angle))
		b.speed = speed
		b.damage = radial_damage
		b.owner_node = self
		get_parent().add_child(b)
	
	_state = State.CHASE


func _update_radial(delta: float) -> void:
	# Brief pause after radial, then chase
	_state_timer += delta
	if _state_timer >= 0.3:
		_enter_state(State.CHASE)


func _on_boss_died() -> void:
	if _is_dying:
		return
	_is_dying = true
	call_deferred("_finish_boss_died")


func _finish_boss_died() -> void:
	GameState.boss_active = false
	GameState.boss_defeated = true
	GameState.kill_count += 1
	GameState.elite_kill_count += 1
	GameState.boss_killed.emit()
	
	# Death particles
	for i in range(5):
		var p = DEATH_PARTICLE.instantiate()
		p.global_position = global_position + Vector2(randf_range(-20, 20), randf_range(-20, 20))
		get_parent().add_child(p)
	
	# Drop big XP reward
	var orb := XP_ORB.instantiate()
	orb.global_position = global_position
	orb.xp_value = 100 + GameState.level * 10
	get_parent().add_child(orb)
	
	# Signal victory
	GameState.is_victory = true
	GameState.victory.emit()
	queue_free()
