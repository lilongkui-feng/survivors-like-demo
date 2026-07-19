extends CanvasLayer

## Shows synergy unlock notification with name and description.

@onready var label: Label = $Label


func _ready() -> void:
	process_mode = PROCESS_MODE_WHEN_PAUSED
	visible = false
	GameState.synergy_unlocked.connect(_on_synergy)
	GameState.game_over.connect(_hide)


func _on_synergy(name: String, desc: String) -> void:
	label.text = "SYNERGY UNLOCKED!\n%s\n%s" % [name, desc]
	visible = true
	get_tree().create_timer(3.0).timeout.connect(_hide)


func _hide() -> void:
	if is_inside_tree():
		visible = false
