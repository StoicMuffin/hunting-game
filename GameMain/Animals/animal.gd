extends CharacterBody2D

signal died(animal: Node2D) # Spawner of HUD can listen to this later

@export var data: AnimalData 

@onready var sprite: Sprite2D = $Sprite2D

# Idle and walk durations (seconds). Each stop or walk picks a random time in range
const IDLE_TIME_MIN = 1.0
const IDLE_TIME_MAX = 3.0
const WANDER_TIME_MIN = 1.0
const WANDER_TIME_MAX = 3.0

enum State {IDLE, WANDER}

var state: State = State.IDLE
var state_timer: float = 0.0 # Seconds left for each state
var move_direction: Vector2 = Vector2.ZERO
var health: int = 0
var dead: bool = false

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	if data == null:
		push_error("Animal has no AnimalData assigned")
		queue_free()
		return

	add_to_group("animals") # Lets other scripts find every animal
	health = data.max_health
	if data.texture:
		sprite.texture = data.texture

	# Random starting delay so a group of animal doesn't move in SYNC
	state_timer = randf_range(0.0, IDLE_TIME_MAX)
		
func _physics_process(delta: float) -> void:
	# Switch between idle and wandering when the timer runs out
	state_timer -= delta
	if state_timer <= 0.0:
		_pick_next_state()
		
	if state == State.WANDER:
		velocity = move_direction * data.move_speed
	else:
		velocity = Vector2.ZERO
	move_and_slide()
	
	# If animal bumps into object besides player -> bounce off it and keep walking
	if state == State.WANDER and get_slide_collision_count() > 0:
		var normal := get_slide_collision(0).get_normal()
		move_direction = move_direction.bounce(normal)
		rotation = move_direction.angle()
		
func _pick_next_state() -> void:
	if state == State.WANDER:
		state = State.IDLE
		state_timer = randf_range(IDLE_TIME_MIN, IDLE_TIME_MAX)
	else:
		state = State.WANDER
		state_timer = randf_range(WANDER_TIME_MIN, WANDER_TIME_MAX)
		move_direction = Vector2.from_angle(randf_range(0.0, TAU)) # Random direction
		rotation = move_direction.angle()

func take_damage(amount: int) -> void:
	if dead:
		return
	health -= amount
	
	# Red flash that fades back to normal
	sprite.modulate = Color.RED
	create_tween().tween_property(sprite, "modulate", Color.WHITE, 0.15)
	print("Health left: ", health)
	
	if health <= 0:
		die()
		
func die() -> void:
	dead = true
	GameState.register_kill(data.points)
	print("Animal Killed")
	died.emit(self)
	queue_free()
