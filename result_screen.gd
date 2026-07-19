extends CanvasLayer

## Unified victory/defeat result screen with full stats and upgrade history.

@onready var dim: ColorRect = $Dim
@onready var title: Label = $Title
@onready var stats: Label = $Stats
@onready var upgrades_label: Label = $UpgradesLabel
@onready var restart_btn: Button = $RestartBtn
@onready var menu_btn: Button = $MenuBtn


func _ready() -> void:
	process_mode = PROCESS_MODE_WHEN_PAUSED
	visible = false


func show_result(victory: bool) -> void:
	visible = true
	get_tree().paused = true
	
	if victory:
		title.text = "VICTORY"
		title.modulate = Color(1.0, 0.85, 0.2, 1.0)
	else:
		title.text = "DEFEATED"
		title.modulate = Color(1.0, 0.3, 0.3, 1.0)
	
	var time := int(GameState.time_elapsed)
	stats.text = "Survival Time:   %ds\nLevel:            %d\nKills:              %d\nElites Killed:  %d" % [
		time, GameState.level, GameState.kill_count, GameState.elite_kill_count,
	]
	
	var upg_text := ""
	var names := {"damage":"Damage Up","attack_speed":"Attack Speed","move_speed":"Move Speed","max_hp":"Vitality","pickup_range":"Magnet","penetration":"Piercing"}
	for id in GameState.upgrade_levels:
		var lv := GameState.upgrade_levels[id] as int
		var name := names.get(id, id) as String
		upg_text += "%s (Lv.%d)\n" % [name, lv]
	
	if upg_text.is_empty():
		upgrades_label.text = "  (none)"
	else:
		upgrades_label.text = upg_text


func _on_restart_pressed() -> void:
	get_tree().paused = false
	GameState.reset()
	get_tree().change_scene_to_file("res://scenes/main.tscn")


func _on_menu_pressed() -> void:
	get_tree().paused = false
	GameState.reset()
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
