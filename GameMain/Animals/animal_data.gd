class_name AnimalData
extends Resource

@export var texture : Texture2D # Image shown for animal
@export var animal_name: String = "" # Display name for UI
@export var max_health: int = 50
@export var move_speed: float = 30.0 # Pixels per second while wandering
@export var points: int = 4 # Score that player gets when animal is killed
