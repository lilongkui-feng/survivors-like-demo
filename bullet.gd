extends Area2D

var direction: Vector2 = Vector2.RIGHT
var speed: float = 420.0
var damage: int = 10
var penetration: int = 0
var is_crit: bool = false
var owner_node: Node
var lifetime := 2.0
var debug_combat := false
var has_hit := false
var _ray_start := Vector2.ZERO
var _ray_end := Vector2.ZERO
var _hit_position := Vector2.ZERO

const DAMAGE_NUM = preload("res://scenes/ui/damage_label.tscn")
const CRIT_EXPLOSION = preload("res://scenes/particles/crit_explosion.tscn")
const DEATH_PARTICLE = preload("res://scenes/particles/death_particle.tscn")
const ENEMY_BULLET = preload("res://scenes/enemy/enemy_bullet.tscn")


func _ready() -> void:
	area_entered.connect(_on_area_entered)
	body_entered.connect(_on_body_entered)
	direction = direction.normalized()
	get_tree().create_timer(lifetime).timeout.connect(queue_free)


func _physics_process(delta: float) -> void:
	if has_hit:
		return
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()
		return

	_ray_start = global_position
	_ray_end = _ray_start + direction * speed * delta
	var query := PhysicsRayQueryParameters2D.create(_ray_start, _ray_end, collision_mask)
	query.collide_with_areas = true
	query.exclude = [get_rid()]
	if owner_node is CollisionObject2D:
		query.exclude.append((owner_node as CollisionObject2D).get_rid())
	var result := get_world_2d().direct_space_state.intersect_ray(query)
	if not result.is_empty():
		if debug_combat:
			print("combat: ray hit ", result.get("collider"))
		_handle_ray_hit(result)
		return
	if debug_combat:
		print("combat: ray miss ", _ray_start, " -> ", _ray_end)

	global_position = _ray_end
	if debug_combat:
		queue_redraw()


func _on_area_entered(area: Area2D) -> void:
	if area.is_in_group("enemy_hurtbox"):
		_handle_hurtbox(area, area.global_position)


func _on_body_entered(body: Node2D) -> void:
	if not has_hit and body != owner_node:
		has_hit = true
		queue_free()


func _handle_ray_hit(result: Dictionary) -> void:
	var collider := result.get("collider") as Node
	var position := result.get("position", global_position) as Vector2
	if collider is Area2D and collider.is_in_group("enemy_hurtbox"):
		_handle_hurtbox(collider as Area2D, position)
	else:
		var receiver := _get_damage_receiver(collider)
		if receiver:
			_apply_damage(receiver, position)
		else:
			has_hit = true
			_hit_position = position
			global_position = position
			queue_free()


func _handle_hurtbox(hurtbox: Area2D, hit_position: Vector2) -> void:
	if has_hit:
		return
	var receiver := _get_damage_receiver(hurtbox)
	if not receiver:
		return
	_apply_damage(receiver, hit_position)


func _get_damage_receiver(collider: Node) -> Node:
	if not is_instance_valid(collider):
		return null
	if collider.has_method("receive_damage"):
		return collider
	if collider is Area2D:
		var receiver := (collider as Area2D).get_meta(&"damage_receiver", null) as Node
		if is_instance_valid(receiver) and receiver.has_method("receive_damage"):
			return receiver
	return null


func _apply_damage(receiver: Node, hit_position: Vector2) -> void:
	if has_hit or receiver == owner_node:
		return
	has_hit = true
	_hit_position = hit_position
	global_position = hit_position
	if debug_combat:
		print("combat: damage applied to ", receiver.name)
	receiver.receive_damage(damage, self)
	var hc: HealthComponent = receiver.get_node_or_null("HealthComponent") as HealthComponent
	_trigger_shake(6.0 if is_crit else 2.0, 0.2 if is_crit else 0.1)
	if is_crit and hc and hc.current_health <= 0:
		_spawn_crit_explosion(receiver.global_position)
	if "fire_rain" in GameState.active_synergies and is_crit:
		_trigger_fire_rain(receiver.global_position)
	queue_free()


func _spawn_damage_number(pos: Vector2) -> void:
	var d := DAMAGE_NUM.instantiate()
	d.init(damage, is_crit, pos)
	get_tree().current_scene.add_child(d)


func _trigger_shake(intensity: float, duration: float) -> void:
	var shake := get_tree().get_first_node_in_group("screen_shake")
	if shake and shake.has_method("shake"):
		shake.shake(intensity, duration)


func _spawn_crit_explosion(pos: Vector2) -> void:
	var exp := CRIT_EXPLOSION.instantiate()
	exp.global_position = pos
	exp.explosion_damage = int(damage * 0.5)
	# Chain explosion synergy: connect chain signal
	if "chain_explosion" in GameState.active_synergies:
		exp.set("chain_enabled", true)
	get_tree().current_scene.add_child(exp)
	# Extra shake for explosion
	_trigger_shake(8.0, 0.25)


func _trigger_fire_rain(pos: Vector2) -> void:
	# Spawn as child of current_scene, not self, to survive bullet queue_free
	var b := ENEMY_BULLET.instantiate()
	b.global_position = pos + Vector2(0, -100)
	b.direction = Vector2.DOWN
	b.speed = 300.0
	b.damage = int(damage * 0.6)
	b.set_meta(&"fire_bolt", true)
	b.modulate = Color(1.0, 0.5, 0.1, 1.0)
	get_tree().current_scene.add_child(b)


func _on_visible_on_screen_notifier_2d_screen_exited() -> void:
	queue_free()


func _draw() -> void:
	if debug_combat:
		draw_line(to_local(_ray_start), to_local(_ray_end), Color.LIME, 1.0)
		if _hit_position != Vector2.ZERO:
			draw_circle(to_local(_hit_position), 3.0, Color.RED)
		draw_circle(Vector2.ZERO, 3.0, Color.LIME, false, 1.0)
