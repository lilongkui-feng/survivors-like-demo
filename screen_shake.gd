extends Node
class_name ScreenShake

## Attach to Camera2D. Provides shake effect with configurable intensity.

var _intensity: float = 0.0
var _duration: float = 0.0
var _timer: float = 0.0


func shake(intensity: float = 4.0, duration: float = 0.15) -> void:
	_intensity = max(_intensity, intensity)
	_duration = max(_duration, duration)
	_timer = _duration


func _process(delta: float) -> void:
	if _timer <= 0:
		return
	
	_timer -= delta
	var decay := _timer / _duration
	var cam := get_parent() as Camera2D
	if cam:
		cam.offset = Vector2(
			randf_range(-_intensity, _intensity) * decay,
			randf_range(-_intensity, _intensity) * decay
		)
		if _timer <= 0:
			cam.offset = Vector2.ZERO
