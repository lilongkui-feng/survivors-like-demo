extends CanvasLayer
const ITEM_SCENES = [
	preload("res://scenes/items/event_item_heal.tscn"),
	preload("res://scenes/items/event_item_xp.tscn"),
	preload("res://scenes/items/event_item_frenzy.tscn"),
	preload("res://scenes/items/event_item_bomb.tscn"),
]


## Debug overlay showing enemy count, budget, time. Toggle with F3.

@onready var label: Label = $Label
var visible_debug: bool = false


func _ready() -> void:
	visible = false


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.physical_keycode == 60 and event.pressed and not event.echo:
		visible_debug = not visible_debug
		visible = visible_debug
		get_viewport().set_input_as_handled()
	# Debug forced item spawn (F4, only when debug visible)
	if event is InputEventKey and event.physical_keycode == 61 and event.pressed and not event.echo:
		if visible_debug:
			_force_spawn_item()
			get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	if not visible_debug:
		return
	
	var director := get_node("/root/Main/SpawnDirector") as SpawnDirector
	if not director:
		label.text = "Debug: SpawnDirector not found"
		return
	
	var elapsed := director.elapsed_time
	var budget := director.spawn_budget
	var enemies := director.get_active_count()
	
	label.text = "Time: %.1f  Enemies: %d  Budget: %.1f" % [elapsed, enemies, budget]


func _force_spawn_item() -> void:
	var main := get_node("/root/Main")
	if not main:
		return
	# Don't spawn if one already exists
	if not get_tree().get_nodes_in_group("event_item").is_empty():
		if is_inside_tree():
			label.text = "Debug: item exists, kill it first"
		return
	var scene = ITEM_SCENES[randi() % ITEM_SCENES.size()]
	var item = scene.instantiate()
	var player := get_tree().get_first_node_in_group("player")
	var pos = player.global_position + Vector2(randf_range(200, 300), randf_range(-50, 50)) if player else Vector2(640, 360)
	item.global_position = pos.clamp(Vector2(30, 30), Vector2(1250, 690))
	main.add_child(item)
	if is_inside_tree():
		label.text = "Debug: spawned " + item.item_name if item else "Debug: spawned item"
