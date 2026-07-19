extends Node2D
class_name DamageNumber

## Floating damage text with optional crit styling.
## Auto-removes after animation. Caps at 50 visible numbers.

const MAX_NUMBERS := 50

var _value: int = 0
var _is_crit: bool = false
var _lifetime: float = 0.8


func init(value: int, is_crit: bool, pos: Vector2) -> void:
	_value = value
	_is_crit = is_crit
	global_position = pos


func _ready() -> void:
	# Cap active damage numbers
	var count := 0
	for n in get_tree().get_nodes_in_group("damage_number"):
		count += 1
		if count > MAX_NUMBERS:
			n.queue_free()
	
	add_to_group("damage_number")
	
	var label := Label.new()
	label.text = str(_value)
	if _is_crit:
		label.add_theme_color_override("font_color", Color(1, 0.8, 0, 1))
		label.add_theme_font_size_override("font_size", 18)
		label.text += "!"
	else:
		label.add_theme_color_override("font_color", Color(1, 1, 1, 1))
		label.add_theme_font_size_override("font_size", 14)
	
	label.position = Vector2(-20, -10)
	add_child(label)
	
	# Float upward
	var tween := create_tween()
	tween.tween_property(self, "position", position + Vector2(0, -30), _lifetime)
	tween.parallel().tween_property(label, "modulate:a", 0.0, _lifetime)
	tween.tween_callback(queue_free)
