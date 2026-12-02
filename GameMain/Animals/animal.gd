
class_name Animal
extends CharacterBody2D

# Signals
signal died(animal: Node2D)

# Shared exports
@export var data: AnimalData

# Shared nodes
@onready var sprite: Sprite2D = $Sprite2D

# Movement constants
const IDLE_TIME_MIN: float = 1.0
const IDLE_TIME_MAX: float = 3.0
const WANDER_TIME_MIN: float = 1.0
const WANDER_TIME_MAX: float = 3.0

# Shared variables
enum State { IDLE, WANDER }

var state: State = State.IDLE
var state_timer: float = 0.0
var move_direction: Vector2 = Vector2.ZERO

var speed: float = 30.0
var health: int = 5
var dead: bool = false


func _ready() -> void:
	# Initialize animal properties
	if data:
		speed = data.move_speed
		health = data.max_health

	# Assign texture
	if data and data.texture:
		sprite.texture = data.texture

	# Add to animals group
	add_to_group("animals")

	# Random starting delay
	state_timer = randf_range(0.0, IDLE_TIME_MAX)

	_animal_ready()


func _physics_process(delta: float) -> void:
	if dead:
		return

	# Update state timer
	state_timer -= delta

	if state_timer <= 0.0:
		_pick_next_state()

	# Shared movement logic
	match state:
		State.IDLE:
			velocity = Vector2.ZERO

		State.WANDER:
			velocity = move_direction * data.move_speed

	# Move and handle collisions
	move_and_slide()

	# Flip sprite based on direction
	if move_direction.x != 0:
		sprite.flip_h = move_direction.x < 0

	_animal_physics_process(delta)


func _pick_next_state() -> void:
	match state:
		State.IDLE:
			# Start wandering
			state = State.WANDER
			state_timer = randf_range(
				WANDER_TIME_MIN,
				WANDER_TIME_MAX
			)

			# Pick random direction
			var angle = randf_range(0.0, TAU)
			move_direction = Vector2.RIGHT.rotated(angle)

		State.WANDER:
			# Stop moving
			state = State.IDLE
			state_timer = randf_range(
				IDLE_TIME_MIN,
				IDLE_TIME_MAX
			)

			move_direction = Vector2.ZERO


func take_damage(amount: int) -> void:
	if dead or amount <= 0:
		return

	health -= amount
	
	sprite.modulate = Color.RED
	create_tween().tween_property(sprite, "modulate", Color.WHITE, 0.15)

	if health <= 0:
		die()


func die() -> void:
	if dead:
		return

	dead = true
	velocity = Vector2.ZERO
	
	GameState.register_kill(data.points if data else 0)

	died.emit(self)
	queue_free()
	
	
func _animal_ready() -> void:
	pass


func _animal_physics_process(delta: float) -> void:
	pass
