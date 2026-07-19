extends Node2D
class_name TargetScanner

var current_target: Node2D


func lock_target(origin: Vector2, attack_range: float) -> Node2D:
	if _is_target_valid(current_target, origin, attack_range):
		return current_target

	current_target = null
	var nearest_distance := attack_range
	for enemy in get_tree().get_nodes_in_group("enemy"):
		if not _is_target_valid(enemy as Node2D, origin, attack_range):
			continue
		var distance := origin.distance_to((enemy as Node2D).global_position)
		if distance < nearest_distance:
			nearest_distance = distance
			current_target = enemy as Node2D
	return current_target


func is_locked_target_valid(origin: Vector2, attack_range: float) -> bool:
	return _is_target_valid(current_target, origin, attack_range)


func _is_target_valid(target, origin: Vector2, attack_range: float) -> bool:
	return is_instance_valid(target) and target is Node2D and target.is_inside_tree() and origin.distance_to(target.global_position) <= attack_range
