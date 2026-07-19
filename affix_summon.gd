extends EliteAffix
class_name AffixSummon

const SLIME_SCENE = preload("res://scenes/enemy/slime.tscn")

var _timer: Timer


func apply(enemy: EnemyBase) -> void:
	display_name = "Summon"
	_timer = Timer.new()
	_timer.wait_time = 4.0
	_timer.timeout.connect(_on_summon.bind(enemy))
	_timer.autostart = true
	add_child(_timer)


func _on_summon(enemy: EnemyBase) -> void:
	if not enemy or not enemy.is_inside_tree():
		return
	var parent = enemy.get_parent()
	if not parent:
		return
	var slime := SLIME_SCENE.instantiate()
	var offset := Vector2(randf_range(-40, 40), randf_range(-40, 40))
	slime.global_position = enemy.global_position + offset
	parent.add_child(slime)
