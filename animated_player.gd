extends CharacterBody2D
class_name AnimatedPlayer

enum State { IDLE, MOVE }
enum ActionState { NONE, ATTACK, HURT, DEAD }

const FRAME_SIZE := Vector2i(48, 48)
const DIRECTIONS := ["down", "left", "right", "up"]

@export var move_speed := 170.0
@export var map_width := 1280
@export var map_height := 720
@export var debug_combat := false

var state: State = State.IDLE
var action_state: ActionState = ActionState.NONE
var facing_direction := Vector2.DOWN
var invincible_timer := 0.0
var _attack_weapon: Node
var current_attack_target: Node2D
var _attack_emitted := false
var _combat_soak := false

@onready var animator: AnimatedSprite2D = $AnimatedSprite2D
@onready var hurtbox: Area2D = $Hurtbox


func _ready() -> void:
	_combat_soak = "--combat-soak" in OS.get_cmdline_user_args()
	debug_combat = debug_combat or "--debug-combat" in OS.get_cmdline_user_args()
	add_to_group("player")
	hurtbox.add_to_group("player_hurtbox")
	hurtbox.area_entered.connect(_on_hurtbox_area_entered)
	animator.animation_finished.connect(_on_animation_finished)
	animator.frame_changed.connect(_on_animation_frame_changed)
	set_skin(GameState.selected_skin)


func set_skin(skin: String) -> void:
	var selected := skin if skin in ["mage", "warrior"] else "mage"
	_build_animations(selected)
	_update_loop_animation()


func _physics_process(delta: float) -> void:
	if debug_combat:
		queue_redraw()
	if action_state == ActionState.DEAD:
		velocity = Vector2.ZERO
		return

	if invincible_timer > 0.0:
		invincible_timer -= delta

	var input_dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if input_dir.length_squared() > 0.001:
		facing_direction = _four_direction(input_dir)

	if action_state == ActionState.HURT:
		velocity = Vector2.ZERO
		return

	velocity = input_dir * move_speed
	move_and_slide()
	# The 48px sprite is anchored at its feet and extends 44px above the body.
	global_position = global_position.clamp(Vector2(24, 44), Vector2(map_width - 24, map_height - 4))
	_set_state(State.MOVE if input_dir.length_squared() > 0.001 else State.IDLE)


func request_attack(weapon: Node, target: Node2D) -> bool:
	if action_state != ActionState.NONE:
		return false
	_attack_weapon = weapon
	current_attack_target = target
	_attack_emitted = false
	action_state = ActionState.ATTACK
	animator.play("attack_" + _direction_name())
	return true


func take_damage(amount: int) -> void:
	if _combat_soak or invincible_timer > 0.0 or action_state == ActionState.DEAD:
		return

	var absorbed := mini(amount, int(GameState.current_shield_hp))
	GameState.current_shield_hp -= absorbed
	GameState.player_health -= amount - absorbed
	invincible_timer = 0.6

	if GameState.player_health <= 0:
		GameState.is_game_over = true
		GameState.game_over.emit()
		action_state = ActionState.DEAD
		animator.stop()
		var fire_timer := get_node_or_null("Weapon/FireTimer") as Timer
		if fire_timer:
			fire_timer.stop()
		return

	action_state = ActionState.HURT
	animator.play("idle_" + _direction_name())
	get_tree().create_timer(0.2).timeout.connect(_end_hurt)


func _end_hurt() -> void:
	if action_state == ActionState.HURT:
		action_state = ActionState.NONE
		_update_loop_animation()


func _set_state(next_state: State) -> void:
	if state == next_state:
		if state == State.IDLE or state == State.MOVE:
			_update_loop_animation()
		return
	state = next_state
	_update_loop_animation()


func _update_loop_animation() -> void:
	if action_state != ActionState.NONE:
		return
	var prefix := "walk_" if state == State.MOVE else "idle_"
	animator.play(prefix + _direction_name())


func _on_animation_finished() -> void:
	if action_state != ActionState.ATTACK:
		return
	_attack_weapon = null
	current_attack_target = null
	action_state = ActionState.NONE
	_update_loop_animation()


func _on_animation_frame_changed() -> void:
	if action_state != ActionState.ATTACK or _attack_emitted or animator.frame != 2:
		return
	if is_instance_valid(_attack_weapon) and is_instance_valid(current_attack_target):
		_attack_weapon.emit_attack_projectile()
	_attack_emitted = true


func _four_direction(value: Vector2) -> Vector2:
	if abs(value.x) > abs(value.y):
		return Vector2.LEFT if value.x < 0.0 else Vector2.RIGHT
	return Vector2.UP if value.y < 0.0 else Vector2.DOWN


func _direction_name() -> String:
	if facing_direction == Vector2.LEFT:
		return "left"
	if facing_direction == Vector2.RIGHT:
		return "right"
	if facing_direction == Vector2.UP:
		return "up"
	return "down"


func _build_animations(skin: String) -> void:
	var move_texture := load("res://art/processed/player_%s_4dir.png" % skin) as Texture2D
	var attack_texture := load("res://art/processed/player_%s_attack_4dir.png" % skin) as Texture2D
	var frames := SpriteFrames.new()

	for row in range(DIRECTIONS.size()):
		var direction: String = DIRECTIONS[row]
		_add_animation(frames, "idle_" + direction, move_texture, row, [0], true, 2.0)
		_add_animation(frames, "walk_" + direction, move_texture, row, [0, 1, 2, 3], true, 8.0)
		_add_animation(frames, "attack_" + direction, attack_texture, row, [0, 1, 2, 3], false, 10.0)

	animator.sprite_frames = frames


func _add_animation(frames: SpriteFrames, name: String, texture: Texture2D, row: int, columns: Array[int], loop: bool, fps: float) -> void:
	frames.add_animation(name)
	frames.set_animation_loop(name, loop)
	frames.set_animation_speed(name, fps)
	for column in columns:
		var atlas := AtlasTexture.new()
		atlas.atlas = texture
		atlas.region = Rect2(column * FRAME_SIZE.x, row * FRAME_SIZE.y, FRAME_SIZE.x, FRAME_SIZE.y)
		frames.add_frame(name, atlas)


func _on_hurtbox_area_entered(area: Area2D) -> void:
	if area.is_in_group("enemy_bullet"):
		take_damage(area.get("damage") if "damage" in area else 10)


func _draw() -> void:
	if not debug_combat:
		return
	draw_line(Vector2.ZERO, facing_direction * 30.0, Color.CYAN, 1.5)
	var muzzle := get_node_or_null("Muzzle") as Marker2D
	if muzzle:
		draw_circle(muzzle.position, 3.0, Color.YELLOW)
	if is_instance_valid(current_attack_target):
		draw_line(Vector2.ZERO, to_local(current_attack_target.global_position), Color.YELLOW, 1.0)
	draw_rect(Rect2(-8, -8, 16, 16), Color(0.2, 0.8, 1.0, 0.6), false, 1.0)
	draw_string(ThemeDB.fallback_font, Vector2(-28, -52), "%s/%s %s" % [State.keys()[state], ActionState.keys()[action_state], animator.animation], HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color.WHITE)
