extends Node

## Game state singleton. Tracks health, XP, level, upgrades, etc.

signal health_changed(current: int, max_hp: int)
signal exp_changed(current: int, needed: int)
signal level_up(level: int)
signal game_over()
signal victory()
signal time_changed(seconds: int)
signal kill_count_changed(count: int)
signal combat_paused_for_upgrade()
signal elite_killed()
signal boss_killed()
signal synergy_unlocked(synergy_name: String, description: String)
signal upgrade_applied(upgrade_type: int, value: float)

## -----  Player stats -----
var player_health: int = 100:
	set(v):
		player_health = clampi(v, 0, player_max_health)
		health_changed.emit(player_health, player_max_health)

var player_max_health: int = 100:
	set(v):
		player_max_health = v
		health_changed.emit(player_health, player_max_health)

## -----  Kill count -----
var kill_count: int = 0:
	set(v):
		kill_count = v
		kill_count_changed.emit(kill_count)
var elite_kill_count: int = 0
var chosen_upgrades_list: Array[String] = []
var selected_upgrades_history: Array[String] = []

## -----  Experience & level  -----
var experience: int = 0
var level: int = 1

## -----  Upgrade tracking  -----
var upgrade_levels: Dictionary = {}  # id -> level
var pending_level_ups: int = 0
var is_level_up_choice: bool = false
var is_chest_choice: bool = false

## -----  Player attributes modified by upgrades  -----
var pickup_range: float = 80.0

## -----  Combat stats (upgrade-driven)  -----
var projectile_count: int = 0
var crit_rate: float = 0.0
var crit_damage_mult: float = 1.5
var regen_amount: float = 0.0
var shield_amount: float = 0.0
var current_shield_hp: float = 0.0
var active_synergies: Array[String] = []

## -----  Skin selection  -----
var selected_skin: String = "mage"

## -----  Match state  -----
var time_elapsed: float = 0.0
var is_game_over: bool = false
var is_victory: bool = false
var is_paused: bool = false

## -----  Boss tracking  -----
var boss_active: bool = false
var boss_defeated: bool = false

## -----  Warning tracking (prevent re-trigger same frame)  -----
var boss_warning_shown: bool = false


func _ready() -> void:
	reset()


func _process(delta: float) -> void:
	if not is_game_over and not is_victory and not is_paused and not is_level_up_choice:
		time_elapsed += delta


## -----  XP & Leveling  -----
func xp_needed_for_level(lvl: int = -1) -> int:
	if lvl < 0:
		lvl = level
	return 10 + lvl * 5


func add_experience(amount: int) -> void:
	experience += amount
	var needed: int = xp_needed_for_level()
	var leveled: bool = false
	while experience >= needed:
		experience -= needed
		level += 1
		needed = xp_needed_for_level()
		pending_level_ups += 1
		level_up.emit(level)
		leveled = true
	exp_changed.emit(experience, needed)
	
	if leveled and not is_level_up_choice and not is_game_over:
		_trigger_upgrade()


func _trigger_upgrade() -> void:
	is_level_up_choice = true
	combat_paused_for_upgrade.emit()


## -----  Upgrades  -----
func get_upgrade_level(upgrade_id: String) -> int:
	return upgrade_levels.get(upgrade_id, 0)


func apply_upgrade(upgrade) -> void:
	chosen_upgrades_list.append(upgrade.display_name)  # UpgradeData
	var id = upgrade.id
	upgrade_levels[id] = get_upgrade_level(id) + 1
	upgrade_applied.emit(upgrade.upgrade_type, upgrade.value_per_level)


## -----  Utility  -----
func get_remaining_time() -> int:
	return maxi(0, 180 - int(time_elapsed))


func reset() -> void:
	player_health = 100
	player_max_health = 100
	experience = 0
	level = 1
	kill_count = 0
	elite_kill_count = 0
	chosen_upgrades_list = []
	selected_upgrades_history = []
	time_elapsed = 0.0
	is_game_over = false
	is_victory = false
	is_paused = false
	is_level_up_choice = false
	is_chest_choice = false
	pending_level_ups = 0
	upgrade_levels = {}
	pickup_range = 80.0
	projectile_count = 0
	crit_rate = 0.0
	crit_damage_mult = 1.5
	regen_amount = 0.0
	shield_amount = 0.0
	current_shield_hp = 0.0
	active_synergies = []
	boss_active = false
	boss_defeated = false
	boss_warning_shown = false


func get_upgrade_summary() -> String:
	var names := {"damage":"Damage Up","attack_speed":"Attack Speed","move_speed":"Move Speed","max_hp":"Vitality","pickup_range":"Magnet","penetration":"Piercing"}
	var lines: Array[String] = []
	for id in upgrade_levels:
		var lv := upgrade_levels[id] as int
		var name := names.get(id, id) as String
		lines.append("  " + name + " (Lv." + str(lv) + ")")
	return "\n".join(lines)
