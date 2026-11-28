extends Resource
class_name AnimalData

@export var texture : Texture2D # Image shown for animal
@export var display_name: String = "" # Display name for UI
@export var max_health: int = 50
@export var move_speed: float = 80.0 # Pixels per second while wandering
@export var points: int = 100 # Score that player gets when animal is killed
