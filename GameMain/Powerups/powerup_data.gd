extends Resource
class_name PowerupData

@export var id: String = ""
@export var display_name: String = ""				# Display name
@export_multiline var description: String = ""		# Description of item
@export var icon: Texture2D							# Optional picture for the storage info panel
@export var price: int = 0							# Cost of item
@export var duration: float = 20.0					# Seconds the effect lasts after it is used

@export_group("Effects")
# 1.0 = no change && 0.5 = reloading, swapping, delay between shots take half the time
@export var action_time_multiplier: float = 1.0
# 1.0 = no change && 1.5 = points earned are multiplied by 1.5x
@export var score_multiplier: float = 1.0
