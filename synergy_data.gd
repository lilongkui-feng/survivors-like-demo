extends Resource
class_name SynergyData

## Synergy definitions for upgrade combinations.
## Each synergy has required upgrade levels and triggers an effect.

var synergies: Array[Dictionary] = []


func _init() -> void:
	synergies = [
		{
			"id": "fire_rain",
			"name": "Fire Rain",
			"description": "Periodically strikes enemies with fire bolts",
			"required": {"attack_speed": 3, "projectile": 2},
			"interval": 3.0,
			"effect_type": "fire_rain",
		},
			{
				"id": "chain_explosion",
				"name": "Chain Explosion",
				"description": "Crit kills trigger chain explosions",
				"required": {"crit_rate": 3, "crit_damage": 2},
				"interval": 0.0,
				"effect_type": "chain_explosion",
			},
		{
			"id": "ember_shield",
			"name": "Ember Shield",
			"description": "Periodically grants a damage absorbing shield",
			"required": {"max_hp": 2, "shield": 2},
			"interval": 12.0,
			"effect_type": "ember_shield",
		},
	]


func check_unlocks(upgrade_levels: Dictionary) -> Array[Dictionary]:
	var unlocked: Array[Dictionary] = []
	for s in synergies:
		var all_met := true
		for req_id in s["required"]:
			var lv = upgrade_levels.get(req_id, 0)
			if lv < s["required"][req_id]:
				all_met = false
				break
		if all_met:
			unlocked.append(s)
	return unlocked
