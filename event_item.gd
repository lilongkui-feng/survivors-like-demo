extends Area2D
class_name EventItem

enum ItemType { HEAL, XP_MAGNET, FRENZY, BOMB }

@export var item_type: ItemType = ItemType.HEAL
@export var item_name: String = "Item"
@export var despawn_time: float = 18.0

var spawn_time: float = 0.0
var _collected: bool = false


func _ready() -> void:
	add_to_group("event_item")
	spawn_time = GameState.time_elapsed
	body_entered.connect(_on_body_entered)
	_spawn_feedback()
	# Warning 3s before despawn
	get_tree().create_timer(max(0.1, despawn_time - 3.0)).timeout.connect(_warning_feedback)
	# Despawn
	get_tree().create_timer(despawn_time).timeout.connect(_despawn)


func _spawn_feedback() -> void:
	scale = Vector2(0.3, 0.3)
	var tween := create_tween().set_trans(Tween.TRANS_BOUNCE)
	tween.tween_property(self, "scale", Vector2(1.0, 1.0), 0.35)


func _warning_feedback() -> void:
	if not is_inside_tree() or _collected:
		return
	# Flash 3 times
	var tween := create_tween().set_loops(3)
	tween.tween_property(self, "modulate", Color(1, 1, 1, 0.2), 0.25)
	tween.tween_property(self, "modulate", Color(1, 1, 1, 1.0), 0.25)


func _despawn() -> void:
	if is_inside_tree():
		queue_free()


func _on_body_entered(body: Node2D) -> void:
	if _collected or not body.is_in_group("player"):
		return
	_collected = true
	_apply_effect()
	# Pickup animation then free
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "scale", Vector2(1.8, 1.8), 0.15)
	tween.tween_property(self, "modulate", Color(1, 1, 1, 0), 0.15)
	tween.parallel().tween_callback(queue_free)


func _apply_effect() -> void:
	match item_type:
		ItemType.HEAL:
			GameState.player_health = mini(GameState.player_max_health, GameState.player_health + 30)
		
		ItemType.XP_MAGNET:
			GameState.add_experience(40)
		
		ItemType.FRENZY:
			_apply_frenzy()
		
		ItemType.BOMB:
			_apply_bomb()


func _apply_frenzy() -> void:
	var player := get_tree().get_first_node_in_group("player")
	if not player:
		return
	var weapon = player.get_node_or_null("Weapon")
	if not weapon or not "attack_interval" in weapon:
		return
	var original = weapon.attack_interval
	weapon.attack_interval = original / 2.0
	if weapon.fire_timer:
		weapon.fire_timer.wait_time = weapon.attack_interval
	# Restore after 6s using exact original value (no drift)
	var restore := func():
		if is_instance_valid(weapon):
			weapon.attack_interval = original
			if weapon.fire_timer:
				weapon.fire_timer.wait_time = original
	get_tree().create_timer(6.0).timeout.connect(restore)


func _apply_bomb() -> void:
	var dmg := 500
	for enemy in get_tree().get_nodes_in_group("enemy"):
		if enemy and enemy.has_node("HealthComponent"):
			enemy.get_node("HealthComponent").take_damage(dmg)
