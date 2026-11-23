extends Area2D

var direction: Vector2 = Vector2.RIGHT 	# Direction of travel
var speed: float = 800.0				# Pixels per second
var damage: int = 10					# Damage to animals
var max_range: float = 600.0			# Pixels that the bullet can travel before disappearing

var distanceTravelled: float = 0.0		# How far the bullet travelled

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	# Turn sprite to face direction of travel
	rotation = direction.angle()
	body_entered.connect(_on_body_entered)
	
func _physics_process(delta: float) -> void:
	# Distance the bullet moved on a specific frame
	var frame := direction * speed * delta
	position += frame
	distanceTravelled += frame.length()
	
	# Remove the bullet once it has gone passed the max range of the specific weapon type
	if distanceTravelled >= max_range:
		queue_free()

# Called when the bullet touches an object (wall, rock, animal, etc.)
func _on_body_entered(body: Node) -> void:
	if body.has_method("take_damage"):
		body.take_damage(damage)
	queue_free()
