extends Node
class_name SpawnDirector

const MAP_WIDTH := 1280
const MAP_HEIGHT := 720
const MAX_ENEMIES := 120

var elapsed_time: float = 0.0
var spawn_budget: float = 0.0
var spawn_cooldown: float = 0.0
var wave_modifier: float = 1.0

var _enemy_defs: Dictionary = {}
var boss_spawned: bool = false
var boss_defeated: bool = false


# Elite tracking
var elite_spawned_60s: bool = false
var elite_spawned_120s: bool = false


func _ready() -> void:
	_init_definitions()
	call_deferred("_spawn_initial_enemies")


func _spawn_initial_enemies() -> void:
	for i in range(3):
		_spawn_enemy("slime")


func _init_definitions() -> void:
	_def("slime", "Slime", preload("res://scenes/enemy/slime.tscn"), 20, 50.0, 10, 5, 0.5, 0, 0, 0)
	_def("bat", "Bat", preload("res://scenes/enemy/bat.tscn"), 12, 120.0, 8, 8, 0.4, 0, 0, 0)
	_def("spore", "Spore", preload("res://scenes/enemy/spore.tscn"), 15, 0.0, 12, 10, 0.4, 120.0, 0.8, 10)
	_def("beetle", "Beetle", preload("res://scenes/enemy/beetle.tscn"), 50, 35.0, 15, 15, 0.6, 0, 0, 0)


func _def(id: String, name: String, scene: PackedScene,
		  hp: int, speed: float, dmg: int, xp: int, xp_chance: float,
		  p_speed: float, p_interval: float, p_dmg: int) -> void:
	var d := EnemyData.new()
	d.id = id; d.display_name = name; d.scene = scene
	d.max_health = hp; d.move_speed = speed; d.contact_damage = dmg
	d.xp_value = xp; d.xp_drop_chance = xp_chance
	d.projectile_speed = p_speed; d.projectile_interval = p_interval
	d.projectile_damage = p_dmg
	_enemy_defs[id] = d


func _process(delta: float) -> void:
	elapsed_time += delta
	spawn_cooldown = max(0, spawn_cooldown - delta)
	
	# Check elite spawn points (3s pre-lull so trigger at 57s/117s)
	if elapsed_time >= 57.0 and not elite_spawned_60s:
		_trigger_elite_wave()
		elite_spawned_60s = true
	if elapsed_time >= 117.0 and not elite_spawned_120s:
		_trigger_elite_wave()
		elite_spawned_120s = true
	# Boss trigger: 165s warn, 170s spawn
	if elapsed_time >= 165.0 and not boss_spawned:
		boss_spawned = true
		GameState.boss_warning_shown = true
		_warn_boss_approach()
		wave_modifier = 0.15
	
	var rate := (1.0 + elapsed_time * 0.005) * wave_modifier
	spawn_budget += rate * delta
	
	
	if spawn_cooldown <= 0:
		_try_spend()
		spawn_cooldown = 0.25


# ===== Elite wave system =====

func _trigger_elite_wave() -> void:
	# Lull: nearly stop spawning
	wave_modifier = 0.1
	spawn_budget = 0.0
	
	_connect_timer(1.0, _show_elite_warning)
	_connect_timer(3.0, _spawn_elite)


func _show_elite_warning() -> void:
	var warning = get_node("/root/Main/EliteWarning")
	if warning and warning.has_method("show_warning"):
		warning.show_warning("ELITE APPROACHING!", 2.5)


func _spawn_elite() -> void:
	var types: Array[String] = ["slime", "bat", "beetle"]
	var type_id: String = types[randi() % types.size()]
	var affixes: Array[String] = ["frenzy", "pulse", "summon"]
	var affix_id: String = affixes[randi() % affixes.size()]
	
	var data := _enemy_defs[type_id] as EnemyData
	if not data:
		return
	
	var enemy := data.scene.instantiate()
	enemy.set("enemy_data", data)
	
	# Spawn near camera
	var cam := get_viewport().get_camera_2d()
	if cam:
		var dir := Vector2(randf_range(-1, 1), randf_range(-1, 1)).normalized()
		enemy.global_position = (cam.global_position + dir * 350.0).clamp(
			Vector2(50, 50), Vector2(MAP_WIDTH - 50, MAP_HEIGHT - 50))
	else:
		enemy.global_position = Vector2(MAP_WIDTH * 0.5, MAP_HEIGHT * 0.5)
	
	# Apply elite scaling
	if enemy.has_method("apply_elite"):
		enemy.apply_elite()
	
	# Add affix
	_add_affix(enemy, affix_id)
	
	get_parent().add_child(enemy)
	
	# Show affix name via warning briefly
	var warning = get_node("/root/Main/EliteWarning")
	var affix_display = {"frenzy": "Frenzy", "pulse": "Pulse", "summon": "Summon"}
	if warning and warning.has_method("show_warning"):
		warning.show_warning(type_id.capitalize() + " [" + affix_display[affix_id] + "]", 1.5)
	
	# Peak: double spawns for 6s
	wave_modifier = 2.0
	_connect_timer(6.0, _end_peak)


func _end_peak() -> void:
	# Breather: half spawns for 10s
	wave_modifier = 0.4
	_connect_timer(10.0, _end_breather)


func _end_breather() -> void:
	wave_modifier = 1.0


# ===== Affix system =====

func _add_affix(enemy: Node2D, affix_id: String) -> void:
	var script_path := "res://scripts/components/affix_%s.gd" % affix_id
	var script_res = load(script_path)
	if not script_res:
		return
	var affix = script_res.new() as EliteAffix
	if not affix:
		return
	enemy.add_child(affix)
	affix.apply(enemy as EnemyBase)


# ===== Spawning =====

func _try_spend() -> void:
	var current := get_tree().get_nodes_in_group("enemy").size()
	if current >= MAX_ENEMIES:
		return
	
	var available_ids: Array[String] = []
	var weights: Array[float] = []
	
	available_ids.append("slime")
	weights.append(max(0.1, 2.0 - elapsed_time / 60.0))
	
	if elapsed_time >= 30.0:
		available_ids.append("bat")
		weights.append(min(4.0, 1.0 + (elapsed_time - 30.0) / 60.0))
	if elapsed_time >= 60.0:
		available_ids.append("spore")
		weights.append(min(3.0, 0.5 + (elapsed_time - 60.0) / 60.0))
	if elapsed_time >= 100.0:
		available_ids.append("beetle")
		weights.append(min(2.0, 0.3 + (elapsed_time - 100.0) / 60.0))
	
	var total := 0.0
	for w in weights:
		total += w
	if total <= 0.0:
		return
	
	var roll := randf_range(0.0, total)
	var cum := 0.0
	for i in range(available_ids.size()):
		cum += weights[i]
		if roll <= cum:
			var id := available_ids[i]
			if spawn_budget >= _cost_of(id):
				_spawn_enemy(id)
				spawn_budget -= _cost_of(id)
			return


func _cost_of(id: String) -> float:
	match id:
		"slime": return 1.0
		"bat": return 1.5
		"spore": return 2.0
		"beetle": return 3.0
		_: return 1.0


func _spawn_enemy(id: String) -> void:
	var data := _enemy_defs.get(id) as EnemyData
	if not data or not data.scene:
		return
	var enemy := data.scene.instantiate()
	enemy.global_position = _spawn_position()
	enemy.set("enemy_data", data)
	get_parent().add_child(enemy)


func _spawn_position() -> Vector2:
	var camera = get_viewport().get_camera_2d()
	var cam_pos = camera.global_position if camera else Vector2(MAP_WIDTH / 2, MAP_HEIGHT / 2)
	var dist = randf_range(400.0, 650.0)
	var angle = randf_range(0.0, TAU)
	var pos = cam_pos + Vector2(cos(angle), sin(angle)) * dist
	# Keep the 48px, foot-anchored enemy sprite inside the map at every edge.
	return pos.clamp(Vector2(24, 44), Vector2(MAP_WIDTH - 24, MAP_HEIGHT - 4))


func get_enemy_defs() -> Dictionary:
	return _enemy_defs.duplicate()


func get_active_count() -> int:
	return get_tree().get_nodes_in_group("enemy").size()


# ===== Boss wave =====
func _warn_boss_approach() -> void:
	var warning = get_node("/root/Main/EliteWarning")
	if warning and warning.has_method("show_warning"):
		warning.show_warning("BOSS APPROACHING!", 4.0)
	_connect_timer(5.0, _spawn_boss)


func _spawn_boss() -> void:
	if GameState.is_game_over or GameState.is_victory:
		return
	GameState.boss_active = true
	var scene = preload("res://scenes/enemy/boss_molten_guardian.tscn")
	var boss = scene.instantiate()
	boss.add_to_group("boss")
	var cam = get_viewport().get_camera_2d()
	if cam:
		boss.global_position = (cam.global_position + Vector2(0, -250)).clamp(
			Vector2(50, 50), Vector2(1230, 670))
	else:
		boss.global_position = Vector2(640, 100)
	get_parent().add_child(boss)


# Track timers for cleanup on restart
func _connect_timer(delay: float, callback: Callable) -> void:
	var timer := get_tree().create_timer(delay)
	timer.timeout.connect(callback)


## Reset local state when restarting the round
func cleanup() -> void:
	boss_spawned = false
	boss_defeated = false
	elite_spawned_60s = false
	elite_spawned_120s = false
	elapsed_time = 0.0
	spawn_budget = 0.0
	wave_modifier = 1.0
