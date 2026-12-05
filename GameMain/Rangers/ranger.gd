
extends CharacterBody2D

@export var speed: float = 125.0
@export var min_dist: float = 100.0
@export var max_dist: float = 100.0

const RANGER = preload("res://GameMain/Rangers/ranger.gd")


var player: CharacterBody2D = null

func game_over():
	var hunting_game = get_tree().current_scene
	hunting_game._finish_round(false)


func spawn() -> void:
	player = get_tree().get_first_node_in_group("player")

	if player == null:
		push_warning("Ranger couldn't find the player!")
		return

	var space_state = get_world_2d().direct_space_state

	for i in range(100):
		var random_angle = randf() * TAU
		var random_distance = randf_range(
			min_dist,
			max_dist
		)

		var offset = Vector2.RIGHT.rotated(random_angle) * random_distance
		var spawn_position = player.global_position + offset

		var query = PhysicsPointQueryParameters2D.new()
		query.position = spawn_position
		query.collision_mask = 3
		query.collide_with_areas = false
		query.collide_with_bodies = true

		var result = space_state.intersect_point(query)

		if result.is_empty():
			global_position = spawn_position
			return

	push_warning("Couldn't find a safe Ranger spawn position!")
	queue_free()

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	player = get_tree().get_first_node_in_group("player")
	spawn()


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _physics_process(delta: float) -> void:
	if player != null:
		var direction = global_position.direction_to(player.global_position)
		velocity = direction * speed
	else:
		velocity = Vector2.ZERO

	move_and_slide()

	for i in get_slide_collision_count():
		var collision = get_slide_collision(i)
		var body = collision.get_collider()

		if body.is_in_group("player"):
			get_tree().current_scene.ranger_collided = true
			get_tree().current_scene._finish_round(false)
			return
