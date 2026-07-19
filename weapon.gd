extends Node2D

@export var damage: int = 10
@export var attack_interval: float = 0.7
@export var bullet_speed: float = 420.0
@export var bullet_scene: PackedScene
@export var attack_range: float = 350.0
@export var penetration: int = 0

@onready var fire_timer: Timer = $FireTimer
@onready var player: Node2D = get_parent() as Node2D
@onready var target_scanner: TargetScanner = player.get_node("TargetScanner") as TargetScanner


func _ready() -> void:
	fire_timer.wait_time = attack_interval
	fire_timer.timeout.connect(_on_fire)
	fire_timer.start()


func _on_fire() -> void:
	var target := target_scanner.lock_target(player.global_position, attack_range)
	if target and player.has_method("request_attack"):
		if player.debug_combat:
			print("combat: target selected ", target.name)
		player.request_attack(self, target)


func emit_attack_projectile() -> void:
	if bullet_scene == null or not is_inside_tree():
		return
	
	var count := 1 + GameState.projectile_count
	var spread := deg_to_rad(8.0)
	var target := target_scanner.current_target
	if not target_scanner.is_locked_target_valid(player.global_position, attack_range):
		return
	var muzzle := player.get_node_or_null("Muzzle") as Marker2D
	if not muzzle:
		return
	
	for i in range(count):
		var target_position: Vector2 = target.get_target_point() if target.has_method("get_target_point") else target.global_position
		var direction := muzzle.global_position.direction_to(target_position).normalized()
		
		# Spread for extra projectiles
		if count > 1:
			var offset: float = (float(i) / max(1, count - 1) - 0.5) * spread * 2
			direction = direction.rotated(offset)
		
		var bullet: Node2D = bullet_scene.instantiate()
		bullet.global_position = muzzle.global_position
		bullet.set("direction", direction)
		bullet.set("speed", bullet_speed)
		bullet.set("penetration", penetration)
		bullet.set("owner_node", player)
		bullet.set("debug_combat", player.debug_combat)
		if player.debug_combat:
			print("combat: projectile spawned ", muzzle.global_position, " -> ", target_position)
		
		# Crit roll
		var is_crit := randf() < GameState.crit_rate
		if is_crit:
			bullet.set("damage", int(damage * GameState.crit_damage_mult))
		else:
			bullet.set("damage", damage)
		bullet.set("is_crit", is_crit)
		
		get_tree().current_scene.add_child(bullet)
