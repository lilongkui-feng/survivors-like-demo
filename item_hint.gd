extends CanvasLayer

## Shows direction/distance/name of active event item.

@onready var label: Label = $Label


func _process(_delta: float) -> void:
	var items := get_tree().get_nodes_in_group("event_item")
	if items.is_empty():
		visible = false
		return
	visible = true
	
	var item := items[0] as EventItem
	var player := get_tree().get_first_node_in_group("player")
	if not player or not item:
		return
	
	var dir_vec = (item.global_position - player.global_position).normalized()
	var dist = int(player.global_position.distance_to(item.global_position))
	var remaining = max(0, int(item.despawn_time - (GameState.time_elapsed - item.spawn_time)))
	
	var arrow := ""
	if abs(dir_vec.x) > abs(dir_vec.y):
		arrow = "→" if dir_vec.x > 0 else "←"
	else:
		arrow = "↓" if dir_vec.y > 0 else "↑"
	
	label.text = "%s  %s  %dm  [%ds]" % [arrow, item.item_name, dist, remaining]
