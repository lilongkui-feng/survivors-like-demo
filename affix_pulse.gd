extends EliteAffix
class_name AffixPulse

const ENEMY_BULLET = preload("res://scenes/enemy/enemy_bullet.tscn")

var _timer: Timer


func apply(enemy: EnemyBase) -> void:
	display_name = "Pulse"
	_timer = Timer.new()
	_timer.wait_time = 2.5
	_timer.timeout.connect(_on_pulse.bind(enemy))
	_timer.autostart = true
	add_child(_timer)


func _on_pulse(enemy: EnemyBase) -> void:
	if not enemy or not enemy.is_inside_tree():
		return
	var parent = enemy.get_parent()
	if not parent:
		return
	for i in range(8):
		var angle := i * (TAU / 8.0)
		var b := ENEMY_BULLET.instantiate()
		b.global_position = enemy.global_position
		b.direction = Vector2(cos(angle), sin(angle))
		b.speed = 100.0
		b.damage = max(1, int(enemy.contact_damage * 0.5))
		parent.add_child(b)
