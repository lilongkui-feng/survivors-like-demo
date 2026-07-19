extends Node2D

## Root scene for Phase 3: XP, levels, upgrades.

const MAP_WIDTH := 1280
## Event item spawning
const ITEM_SCENES = [
	preload("res://scenes/items/event_item_heal.tscn"),
	preload("res://scenes/items/event_item_xp.tscn"),
	preload("res://scenes/items/event_item_frenzy.tscn"),
	preload("res://scenes/items/event_item_bomb.tscn"),
]
var _item_spawn_timer: float = 0.0
var _next_item_time: float = 0.0

const MAP_HEIGHT := 720
const EXP_BAR_WIDTH := 300.0
const CHEST_PICKUP_SCENE = preload("res://scenes/items/chest_pickup.tscn")

@onready var player: Node2D = $Player
@onready var health_label: Label = $HUD/HealthLabel
@onready var level_label: Label = $HUD/LevelLabel
@onready var time_label: Label = $HUD/TimeLabel
@onready var kill_count_label: Label = $HUD/KillCountLabel
@onready var result_screen: CanvasLayer = $ResultScreen
@onready var exp_bar_fill: ColorRect = $HUD/ExpBarFill
@onready var upgrade_panel: CanvasLayer = $UpgradePanel
@onready var chest_panel: CanvasLayer = $ChestPanel
@onready var synergy_notification: CanvasLayer = $SynergyNotification
@onready var settings_panel: CanvasLayer = $SettingsPanel

var bullet_scene: PackedScene = preload("res://scenes/bullet.tscn")
var _synergy_data := SynergyData.new()
var _active_synergy_ids: Array[String] = []
var _regen_timer: float = 0.0
var _shield_timer: float = 0.0
var _fire_rain_timer: float = 0.0
var _combat_soak := false


func _ready() -> void:
	_combat_soak = "--combat-soak" in OS.get_cmdline_user_args()
	GameState.reset()
	_next_item_time = randf_range(35.0, 50.0)

	# Load player SpriteSheet based on skin selection
	_load_player_skin()
	if "--chest-test" in OS.get_cmdline_user_args():
		call_deferred("_spawn_chest_test")

	# Give weapon its bullet scene reference
	var weapon: Node2D = player.get_node_or_null("Weapon") as Node2D
	if weapon != null:
		weapon.set("bullet_scene", bullet_scene)

	# Camera limits
	var camera: Camera2D = player.get_node("Camera2D") as Camera2D
	if camera:
		camera.limit_left = 0
		camera.limit_top = 0
		camera.limit_right = MAP_WIDTH
		camera.limit_bottom = MAP_HEIGHT

	# Map boundaries for player
	player.set("map_width", MAP_WIDTH)
	player.set("map_height", MAP_HEIGHT)

	# HUD signals
	GameState.health_changed.connect(_on_health_changed)
	GameState.level_up.connect(_on_level_up)
	GameState.game_over.connect(_on_game_over)
	GameState.victory.connect(_on_victory)
	GameState.kill_count_changed.connect(_on_kill_count_changed)
	GameState.exp_changed.connect(_on_exp_changed)
	GameState.upgrade_applied.connect(_on_upgrade_applied)

	# Initial HUD
	_on_health_changed(GameState.player_health, GameState.player_max_health)
	_on_level_up(GameState.level)
	_on_kill_count_changed(GameState.kill_count)
	_on_exp_changed(GameState.experience, GameState.xp_needed_for_level())
	
	# Shield label
	var shield_label := Label.new()
	shield_label.name = "ShieldLabel"
	shield_label.text = ""
	shield_label.modulate = Color(0.3, 0.8, 1.0, 0.9)
	shield_label.position = Vector2(10, 58)
	$HUD.add_child(shield_label)
	
	# Settings panel (invisible by default)
	if settings_panel:
		settings_panel.visible = false


func _process(delta: float) -> void:
	if _combat_soak and not get_tree().has_meta("combat_soak_restarted") and GameState.time_elapsed >= 180.0:
		get_tree().set_meta("combat_soak_restarted", true)
		print("COMBAT_SOAK: 180 seconds reached; restart path invoked")
		result_screen._on_restart_pressed()
		return

	var remaining = GameState.get_remaining_time()
	time_label.text = "Time: %d" % remaining
	
	if not GameState.is_game_over and not GameState.is_victory:
		_update_item_spawn(delta)
		_update_periodic_effects(delta)
		
		# Shield label
		var sl := $HUD.get_node_or_null("ShieldLabel") as Label
		if sl and GameState.current_shield_hp > 0.0:
			sl.text = "Shield: %d" % int(GameState.current_shield_hp)
			sl.visible = true
		elif sl:
			sl.visible = false


func _on_health_changed(current: int, max_hp: int) -> void:
	health_label.text = "HP: %d/%d" % [current, max_hp]


func _on_level_up(lvl: int) -> void:
	level_label.text = "Lv. %d" % lvl


func _on_kill_count_changed(count: int) -> void:
	kill_count_label.text = "Kills: %d" % count


func _on_exp_changed(current: int, needed: int) -> void:
	var ratio := float(current) / float(needed) if needed > 0 else 0.0
	exp_bar_fill.offset_right = exp_bar_fill.offset_left + EXP_BAR_WIDTH * ratio


func _on_game_over() -> void:
	result_screen.show_result(false) if result_screen and result_screen.has_method("show_result") else null


func _on_victory() -> void:
	result_screen.show_result(true) if result_screen and result_screen.has_method("show_result") else null


func _check_synergies() -> void:
	var unlocked := _synergy_data.check_unlocks(GameState.upgrade_levels)
	for s in unlocked:
		var sid: String = s["id"]
		if sid not in _active_synergy_ids:
			_active_synergy_ids.append(sid)
			GameState.active_synergies.append(sid)
			GameState.synergy_unlocked.emit(s["name"], s["description"])


func _update_periodic_effects(delta: float) -> void:
	# Regen
	if GameState.regen_amount > 0.0:
		_regen_timer += delta
		if _regen_timer >= 8.0:
			_regen_timer = 0.0
			GameState.player_health = min(GameState.player_max_health, GameState.player_health + int(GameState.regen_amount))
	
	# Shield
	if GameState.shield_amount > 0.0:
		_shield_timer += delta
		var interval := 20.0
		if "ember_shield" in GameState.active_synergies:
			interval = 12.0
		if _shield_timer >= interval:
			_shield_timer = 0.0
			GameState.current_shield_hp = GameState.shield_amount
			_trigger_shake(2.0, 0.3)
	
	# Fire Rain synergy
	if "fire_rain" in GameState.active_synergies:
		_fire_rain_timer += delta
		if _fire_rain_timer >= 2.5:
			_fire_rain_timer = 0.0
			_spawn_fire_rain()


func _spawn_fire_rain() -> void:
	var enemies := get_tree().get_nodes_in_group("enemy")
	if enemies.is_empty():
		return
	for _i in range(2):
		var target := enemies[randi() % enemies.size()] as Node2D
		if not target or not is_instance_valid(target):
			continue
		var b := bullet_scene.instantiate()
		b.global_position = target.global_position + Vector2(0, -200)
		b.direction = Vector2.DOWN
		b.speed = 400.0
		b.damage = 20 + GameState.level * 2
		b.penetration = 99
		b.modulate = Color(1.0, 0.5, 0.1, 1.0)
		b.scale = Vector2(1.5, 1.5)
		add_child(b)


func _trigger_shake(intensity: float, duration: float) -> void:
	var shake := get_tree().get_first_node_in_group("screen_shake")
	if shake and shake.has_method("shake"):
		shake.shake(intensity, duration)


func _on_upgrade_applied(upgrade_type: int, value: float) -> void:
	var weapon = player.get_node_or_null("Weapon")
	match upgrade_type:
		UpgradeData.UpgradeType.DAMAGE:
			if weapon:
				weapon.damage += int(value)
		UpgradeData.UpgradeType.ATTACK_SPEED:
			if weapon and weapon.fire_timer:
				weapon.attack_interval = max(0.15, weapon.attack_interval - value)
				weapon.fire_timer.wait_time = weapon.attack_interval
		UpgradeData.UpgradeType.MOVE_SPEED:
			player.move_speed += value
		UpgradeData.UpgradeType.MAX_HP:
			GameState.player_max_health += int(value)
			GameState.player_health += int(value)
		UpgradeData.UpgradeType.PICKUP_RANGE:
			GameState.pickup_range += value
		UpgradeData.UpgradeType.PENETRATION:
			if weapon:
				weapon.penetration += int(value)
		UpgradeData.UpgradeType.PROJECTILE:
			GameState.projectile_count += int(value)
		UpgradeData.UpgradeType.CRIT_RATE:
			GameState.crit_rate = min(0.6, GameState.crit_rate + value)
		UpgradeData.UpgradeType.CRIT_DAMAGE:
			GameState.crit_damage_mult += value
		UpgradeData.UpgradeType.REGEN:
			GameState.regen_amount += value
		UpgradeData.UpgradeType.SHIELD:
			GameState.shield_amount += value
	
	# Check synergies after every upgrade
	_check_synergies()


func _update_item_spawn(delta: float) -> void:
	if not get_tree().get_nodes_in_group("event_item").is_empty():
		return
	_item_spawn_timer += delta
	if _item_spawn_timer >= _next_item_time:
		_spawn_event_item()
		_item_spawn_timer = 0.0
		_next_item_time = randf_range(35.0, 50.0)


func _spawn_event_item() -> void:
	var scene = ITEM_SCENES[randi() % ITEM_SCENES.size()]
	var item = scene.instantiate()
	var pos = _find_item_position()
	if pos == Vector2(-1, -1):
		return
	item.global_position = pos
	add_child(item)


func _find_item_position() -> Vector2:
	var player := get_tree().get_first_node_in_group("player")
	if not player:
		return Vector2(-1, -1)
	var player_pos = player.global_position
	var margin := 30
	for _attempt in range(20):
		var angle := randf_range(0.0, TAU)
		var dist := randf_range(250.0, 450.0)
		var pos = player_pos + Vector2(cos(angle), sin(angle)) * dist
		pos = pos.clamp(Vector2(margin, margin), Vector2(MAP_WIDTH - margin, MAP_HEIGHT - margin))
		if pos.distance_to(player_pos) >= 200.0:
			return pos
	return player_pos + Vector2(300, 0)


# ===== Volume Settings =====
func _on_volume_slider_changed(value: float) -> void:
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Master"), linear_to_db(value / 100.0))


func _on_settings_toggled() -> void:
	if settings_panel:
		settings_panel.visible = not settings_panel.visible
		get_tree().paused = settings_panel.visible


func _on_settings_close() -> void:
	if settings_panel:
		settings_panel.visible = false
		get_tree().paused = false

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if GameState.is_game_over or GameState.is_victory:
			return
		if settings_panel and settings_panel.has_method("toggle"):
			settings_panel.toggle()


# ===== Player Skin Loading =====
func _load_player_skin() -> void:
	var skin: String = "mage"
	if "selected_skin" in GameState and GameState.selected_skin:
		skin = GameState.selected_skin

	if player and player.has_method("set_skin"):
		player.set_skin(skin)


func _spawn_chest_test() -> void:
	var chest := CHEST_PICKUP_SCENE.instantiate()
	chest.global_position = player.global_position
	add_child(chest)
