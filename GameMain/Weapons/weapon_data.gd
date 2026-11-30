extends Resource
class_name WeaponData

@export var texture : Texture2D # Image shown for weapon
@export var id: String = "" # Unique key for weapon
@export var display_name: String = "" # Display name for UI
@export var damage: int = 10 
@export var fire_rate: float = 2.0 # shots per second
@export var projectile_speed: float = 800.0 # pixels per second
@export var max_range: float = 600.0 # pixels
@export var magazine_size: int = 10
@export var reload_time: float = 1.5 # seconds
@export_enum("small", "heavy") var ammo_type: String = "small"
@export var price: int = 0

@export var muzzle_point: Vector2 = Vector2.ZERO
