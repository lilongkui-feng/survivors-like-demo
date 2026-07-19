extends Area2D

var opened := false
var debug_pickup := false


func _ready() -> void:
	debug_pickup = "--debug-combat" in OS.get_cmdline_user_args()
	add_to_group("chest_pickup")
	monitoring = true
	monitorable = true
	body_entered.connect(_on_body_entered)
	if debug_pickup:
		print("chest: ready")


func _physics_process(_delta: float) -> void:
	if opened:
		return
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player and global_position.distance_squared_to(player.global_position) <= 24.0 * 24.0:
		_collect(player)


func _on_body_entered(body: Node2D) -> void:
	if opened or not body.is_in_group("player"):
		return
	_collect(body)


func _collect(_player: Node2D) -> void:
	if opened:
		return
	opened = true
	set_deferred("monitoring", false)
	if debug_pickup:
		print("chest: player entered; pickup triggered")
	var panel := get_node_or_null("/root/Main/ChestPanel")
	if panel and panel.has_method("open_chest"):
		panel.open_chest()
		if debug_pickup:
			print("chest: reward granted")
	if debug_pickup:
		print("chest: removed")
	queue_free()
