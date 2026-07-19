extends CanvasLayer

## Simple volume settings panel. Pauses game when open.

@onready var slider: HSlider = $Panel/VolumeSlider
@onready var close_btn: Button = $Panel/CloseBtn


func _ready() -> void:
	process_mode = PROCESS_MODE_WHEN_PAUSED
	visible = false
	slider.value = db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Master"))) * 100.0
	slider.value_changed.connect(_on_slider_changed)
	close_btn.pressed.connect(_on_close)


func _on_slider_changed(value: float) -> void:
	AudioServer.set_bus_volume_db(
		AudioServer.get_bus_index("Master"),
		linear_to_db(clampf(value / 100.0, 0.0, 1.0))
	)


func _on_close() -> void:
	visible = false
	get_tree().paused = false


func toggle() -> void:
	visible = not visible
	get_tree().paused = visible
