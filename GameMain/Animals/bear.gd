
class_name Bear
extends Animal

# Bear settings
@export var detection_range: float = 180.0
@export var flee_speed: float = 45.0

# Bear variables
var player: Node2D
var fleeing: bool = false


func _animal_ready() -> void:
	player = get_tree().get_first_node_in_group("player")


func _animal_physics_process(delta: float) -> void:
	# Find player
	if not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("player")
		return

	var distance := global_position.distance_to(
		player.global_position
	)

	# Run away when player gets close
	if distance <= detection_range:
		fleeing = true

		move_direction = player.global_position.direction_to(
			global_position
		)

		velocity = move_direction * flee_speed

	# Return to normal behavior when player is far away
	else:
		fleeing = false
		# Base animal wandering behavior resumes
		velocity = move_direction * speed

	# Face movement direction
	if move_direction.x != 0:
		sprite.flip_h = move_direction.x < 0
