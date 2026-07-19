extends CanvasLayer

## Rare upgrade chest. Offers 2 random upgrades on elite kill.

var all_upgrades: Array[UpgradeData] = []
var _combat_soak := false
var _offered_upgrades: Array[UpgradeData] = []

@onready var dim: ColorRect = $Dim
@onready var title: Label = $Title
@onready var container: VBoxContainer = $Container


func _ready() -> void:
	process_mode = PROCESS_MODE_WHEN_PAUSED
	_combat_soak = "--combat-soak" in OS.get_cmdline_user_args()
	_create_upgrades()
	visible = false


func _create_upgrades() -> void:
	all_upgrades = [
		_make("damage", "Rare: Damage Up", "Bullets deal +10 damage", UpgradeData.UpgradeType.DAMAGE, 10.0, 5),
		_make("attack_speed", "Rare: Attack Speed", "Fire rate +12%", UpgradeData.UpgradeType.ATTACK_SPEED, 0.12, 5),
		_make("move_speed", "Rare: Move Speed", "Move speed +25", UpgradeData.UpgradeType.MOVE_SPEED, 25.0, 5),
		_make("max_hp", "Rare: Vitality", "Max HP +30", UpgradeData.UpgradeType.MAX_HP, 30.0, 5),
		_make("pickup_range", "Rare: Magnet", "Pickup range +50px", UpgradeData.UpgradeType.PICKUP_RANGE, 50.0, 5),
		_make("penetration", "Rare: Piercing", "Bullets pierce +2", UpgradeData.UpgradeType.PENETRATION, 2.0, 3),
	]


func _make(id: String, name: String, desc: String, type: int, value: float, max_lv: int) -> UpgradeData:
	var u := UpgradeData.new()
	u.id = id; u.display_name = name; u.description = desc
	u.upgrade_type = type; u.value_per_level = value; u.max_level = max_lv
	return u


func open_chest() -> void:
	_show_chest()


func _show_chest() -> void:
	visible = true
	get_tree().paused = true
	GameState.is_chest_choice = true
	
	for child in container.get_children():
		child.queue_free()
	
	var available: Array[UpgradeData] = []
	for u in all_upgrades:
		if GameState.get_upgrade_level(u.id) < u.max_level:
			available.append(u)
	
	if available.is_empty():
		available = all_upgrades.duplicate()
	
	available.shuffle()
	_offered_upgrades = available.slice(0, 2)
	
	for upgrade in _offered_upgrades:
		var btn := Button.new()
		var lv := GameState.get_upgrade_level(upgrade.id)
		btn.text = "%s\n%s  (Lv.%d → Lv.%d)" % [upgrade.display_name, upgrade.description, lv, lv + 1]
		btn.size = Vector2(340, 70)
		btn.pressed.connect(_on_chest_chosen.bind(upgrade))
		container.add_child(btn)

	if _combat_soak:
		call_deferred("_choose_soak_upgrade")


func _choose_soak_upgrade() -> void:
	if not _offered_upgrades.is_empty() and GameState.is_chest_choice:
		_on_chest_chosen(_offered_upgrades[0])


func _on_chest_chosen(upgrade: UpgradeData) -> void:
	GameState.apply_upgrade(upgrade)
	GameState.is_chest_choice = false
	visible = false
	get_tree().paused = false
