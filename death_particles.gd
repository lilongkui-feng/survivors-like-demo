extends GPUParticles2D
class_name DeathParticle

## Simple burst particle on enemy death. Caps at 30 active.

const MAX_PARTICLES := 30


func _ready() -> void:
	add_to_group("death_particle")
	# Cap
	var count := 0
	for p in get_tree().get_nodes_in_group("death_particle"):
		count += 1
		if count > MAX_PARTICLES:
			p.queue_free()
	
	emitting = true
	# Auto-remove when finished
	get_tree().create_timer(lifetime).timeout.connect(queue_free)
