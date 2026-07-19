extends Control

## Skin selection: "warrior" or "mage"
var selected_skin: String = "mage"

@onready var warrior_btn: Button = $WarriorBtn
@onready var mage_btn: Button = $MageBtn


func _ready() -> void:
	RenderingServer.set_default_clear_color(Color(0.08, 0.08, 0.10, 1.0))
	_update_selection()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("confirm"):
		_start_game()


func _on_warrior_pressed() -> void:
	selected_skin = "warrior"
	_update_selection()


func _on_mage_pressed() -> void:
	selected_skin = "mage"
	_update_selection()


func _update_selection() -> void:
	if warrior_btn:
		warrior_btn.modulate = Color(1, 1, 1, 1) if selected_skin == "warrior" else Color(0.5, 0.5, 0.5, 1)
	if mage_btn:
		mage_btn.modulate = Color(1, 1, 1, 1) if selected_skin == "mage" else Color(0.5, 0.5, 0.5, 1)


func _start_game() -> void:
	# Save selection to GameState for the main scene to use
	GameState.selected_skin = selected_skin
	get_tree().change_scene_to_file("res://scenes/main.tscn")
