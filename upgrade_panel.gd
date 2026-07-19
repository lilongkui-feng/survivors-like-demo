extends CanvasLayer

## Upgrade selection panel. Shows 3 random non-duplicate upgrades on level-up.
## process_mode set to WHEN_PAUSED so buttons remain interactive during combat pause.

var all_upgrades: Array[UpgradeData] = []
var _combat_soak := false
var _offered_upgrades: Array[UpgradeData] = []

@onready var dim: ColorRect = $Dim
@onready var title_label: Label = $TitleLabel
@onready var options_container: VBoxContainer = $OptionsContainer


func _ready() -> void:
	process_mode = PROCESS_MODE_WHEN_PAUSED
	_combat_soak = "--combat-soak" in OS.get_cmdline_user_args()
	_create_upgrades()
	GameState.combat_paused_for_upgrade.connect(_on_combat_paused_for_upgrade)
	visible = false


func _create_upgrades() -> void:
	all_upgrades = [
		_make_upgrade("damage", "Damage Up", "Bullets deal +5 damage", UpgradeData.UpgradeType.DAMAGE, 5.0, 5),
		_make_upgrade("attack_speed", "Attack Speed", "Fire rate +8%", UpgradeData.UpgradeType.ATTACK_SPEED, 0.08, 5),
		_make_upgrade("move_speed", "Move Speed", "Move speed +15", UpgradeData.UpgradeType.MOVE_SPEED, 15.0, 5),
		_make_upgrade("max_hp", "Vitality", "Max HP +20", UpgradeData.UpgradeType.MAX_HP, 20.0, 5),
		_make_upgrade("pickup_range", "Magnet", "Pickup range +30px", UpgradeData.UpgradeType.PICKUP_RANGE, 30.0, 5),
		_make_upgrade("penetration", "Piercing", "Bullets pierce +1 enemy", UpgradeData.UpgradeType.PENETRATION, 1.0, 3),
		_make_upgrade("projectile", "Twin Spark", "+1 bullet per volley", UpgradeData.UpgradeType.PROJECTILE, 1.0, 3),
		_make_upgrade("crit_rate", "Crit Training", "+5% crit chance", UpgradeData.UpgradeType.CRIT_RATE, 0.05, 5),
		_make_upgrade("crit_damage", "Burst Ember", "+50% crit damage", UpgradeData.UpgradeType.CRIT_DAMAGE, 0.5, 3),
		_make_upgrade("regen", "Ember Vitality", "Heal 2 HP every 8s", UpgradeData.UpgradeType.REGEN, 2.0, 5),
		_make_upgrade("shield", "Emergency Shield", "Absorb 30 dmg every 20s", UpgradeData.UpgradeType.SHIELD, 30.0, 3),
	]


func _make_upgrade(id: String, name: String, desc: String, type: int, value: float, max_lv: int) -> UpgradeData:
	var u := UpgradeData.new()
	u.id = id
	u.display_name = name
	u.description = desc
	u.upgrade_type = type
	u.value_per_level = value
	u.max_level = max_lv
	return u


func _on_combat_paused_for_upgrade() -> void:
	_show_upgrades()


func _show_upgrades() -> void:
	visible = true
	get_tree().paused = true
	
	for child in options_container.get_children():
		child.queue_free()
	
	var available: Array[UpgradeData] = []
	for u in all_upgrades:
		if GameState.get_upgrade_level(u.id) < u.max_level:
			available.append(u)
	
	if available.is_empty():
		visible = false
		get_tree().paused = false
		return
	
	available.shuffle()
	_offered_upgrades = available.slice(0, 3)
	
	for upgrade in _offered_upgrades:
		var btn := Button.new()
		var lv := GameState.get_upgrade_level(upgrade.id)
		btn.text = "%s\n%s  (Lv.%d → Lv.%d)" % [upgrade.display_name, upgrade.description, lv, lv + 1]
		btn.size = Vector2(340, 70)
		btn.pressed.connect(_on_upgrade_chosen.bind(upgrade))
		options_container.add_child(btn)

	if _combat_soak:
		call_deferred("_choose_soak_upgrade")


func _choose_soak_upgrade() -> void:
	if not _offered_upgrades.is_empty() and GameState.is_level_up_choice:
		_on_upgrade_chosen(_offered_upgrades[0])


func _on_upgrade_chosen(upgrade: UpgradeData) -> void:
	GameState.apply_upgrade(upgrade)
	GameState.pending_level_ups -= 1
	GameState.is_level_up_choice = false
	
	if GameState.pending_level_ups > 0:
		GameState.is_level_up_choice = true
		_show_upgrades()
	else:
		visible = false
		get_tree().paused = false
