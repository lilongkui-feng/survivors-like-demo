extends EliteAffix
class_name AffixFrenzy

func apply(enemy: EnemyBase) -> void:
	display_name = "Frenzy"
	enemy.move_speed *= 1.6
