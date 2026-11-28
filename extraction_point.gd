extends Area2D

signal extracted # hunting_game.gd listens for this to end the round

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node) -> void:
	# Only the player counts, not animals, bullets, or other objects
	if body.is_in_group("player"):
		extracted.emit()
