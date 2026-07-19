extends CanvasLayer

## Displays a warning message before elite spawns, then auto-hides.


func _ready() -> void:
	visible = false


func show_warning(text: String, duration: float = 2.5) -> void:
	$Label.text = text
	visible = true
	get_tree().create_timer(duration).timeout.connect(_hide)


func _hide() -> void:
	if is_inside_tree():
		visible = false
