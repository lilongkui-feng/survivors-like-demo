extends CharacterBody2D
class_name EnemyBase

const XP_ORB_SCENE = preload("res://scenes/items/xp_orb.tscn")
const CHEST_SCENE = preload("res://scenes/items/chest_pickup.tscn")
const DEATH_PARTICLE_SCENE = preload("res://scenes/particles/death_particle.tscn")
const DAMAGE_NUM = preload("res://scenes/ui/damage_label.tscn")

@export var move_speed: float = 50.0
@export var contact_damage: int = 10
@export var xp_value: int = 5
@export var xp_drop_chance: float = 0.5
@export var sprite_id: String = "slime"
@export var debug_combat := false
@export var separation_distance := 18.0

## When set by SpawnDirector, overrides the @export defaults.
var enemy_data: EnemyData
var _is_dying := false

@onready var health_component: HealthComponent = $HealthComponent as HealthComponent
@onready var animator: AnimatedSprite2D = $AnimatedSprite2D


func hit_flash() -> void:
	modulate = Color(1.0, 0.6, 0.6, 1.0)
	var tw := create_tween()
	tw.tween_property(self, "modulate", Color.WHITE, 0.1)

func _ready() -> void:
	if enemy_data:
		_apply_enemy_data(enemy_data)
	_build_animations()
	add_to_group("enemy")
	var hurtbox := get_node_or_null("Hurtbox") as Area2D
	if hurtbox:
		hurtbox.add_to_group("enemy_hurtbox")
		hurtbox.set_meta(&"damage_receiver", self)
		hurtbox.monitoring = true
		hurtbox.monitorable = true
	if health_component:
		health_component.died.connect(_on_died)

func _apply_enemy_data(data: EnemyData) -> void:
	move_speed = data.move_speed
	contact_damage = data.contact_damage
	xp_value = data.xp_value
	xp_drop_chance = data.xp_drop_chance
	if health_component:
		health_component.max_health = data.max_health
		health_component.current_health = data.max_health

## Scale this enemy to elite status. Called by SpawnDirector.
func apply_elite() -> void:
	scale = Vector2(1.5, 1.5)
	modulate = Color(0.7, 0.3, 1.0, 1.0)
	if health_component:
		health_component.max_health = int(health_component.max_health * 3.0)
		health_component.current_health = health_component.max_health
	contact_damage = int(contact_damage * 2.0)
	move_speed *= 1.2
	xp_value *= 5
	xp_drop_chance = 1.0
	add_to_group("elite")

func _physics_process(_delta: float) -> void:
	if debug_combat:
		queue_redraw()
	var player := get_tree().get_first_node_in_group("player")
	if not player:
		return

	var offset: Vector2 = player.global_position - global_position
	var dir: Vector2 = offset.normalized() if offset.length_squared() > 0.001 else Vector2.ZERO
	velocity = dir * move_speed if offset.length() > separation_distance else Vector2.ZERO
	move_and_slide()

	_play_move_animation(dir)

	for i in get_slide_collision_count():
		var coll := get_slide_collision(i)
		if coll.get_collider().is_in_group("player"):
			coll.get_collider().take_damage(contact_damage)


func receive_damage(amount: float, source: Node = null) -> void:
	if health_component:
		health_component.take_damage(roundi(amount))
		hit_flash()
		var damage_number := DAMAGE_NUM.instantiate()
		damage_number.init(roundi(amount), bool(source.get("is_crit")) if source else false, global_position)
		get_tree().current_scene.add_child(damage_number)


func get_target_point() -> Vector2:
	var target_point := get_node_or_null("TargetPoint") as Marker2D
	return target_point.global_position if target_point else global_position


func _play_move_animation(dir: Vector2) -> void:
	if not animator:
		return
	var direction := "down"
	if abs(dir.x) > abs(dir.y):
		direction = "left" if dir.x < 0.0 else "right"
	elif dir.y < 0.0:
		direction = "up"
	animator.play("walk_" + direction)


func _build_animations() -> void:
	var texture := load("res://art/processed/%s_4dir.png" % sprite_id) as Texture2D
	if not texture:
		return
	var frames := SpriteFrames.new()
	var directions: Array[String] = ["down", "left", "right", "up"]
	for row in range(directions.size()):
		var direction: String = directions[row]
		for prefix in ["idle_", "walk_"]:
			var animation: String = prefix + direction
			frames.add_animation(animation)
			frames.set_animation_loop(animation, true)
			frames.set_animation_speed(animation, 6.0)
			for column in range(1 if prefix == "idle_" else 4):
				var atlas := AtlasTexture.new()
				atlas.atlas = texture
				atlas.region = Rect2(column * 48, row * 48, 48, 48)
				frames.add_frame(animation, atlas)
	animator.sprite_frames = frames
	animator.play("idle_down")

func _on_died() -> void:
	if _is_dying:
		return
	_is_dying = true
	call_deferred("_finish_died")


func _finish_died() -> void:
	GameState.kill_count += 1
	if is_in_group("elite"):
		GameState.elite_kill_count += 1
		var chest := CHEST_SCENE.instantiate()
		chest.global_position = global_position
		get_parent().add_child(chest)
	else:
		if randf() < xp_drop_chance:
			var orb = XP_ORB_SCENE.instantiate()
			orb.global_position = global_position
			orb.xp_value = xp_value + GameState.level * 2
			get_parent().add_child(orb)
		var p := DEATH_PARTICLE_SCENE.instantiate()
		p.global_position = global_position
		get_parent().add_child(p)
	queue_free()


func _draw() -> void:
	if not debug_combat:
		return
	var target_point := get_node_or_null("TargetPoint") as Marker2D
	if target_point:
		draw_circle(target_point.position, 3.0, Color.MAGENTA)
	draw_rect(Rect2(-8, -8, 16, 16), Color(1.0, 0.2, 0.6, 0.7), false, 1.0)
