extends Node

# Emitted when powerup starts or runs out
signal state_changed

# Current active powerups
var active_powerups: Dictionary = {}

# Powerup becomes active. If it is used again, it restarts the timer (Powerups do not stack)
func activate(data: PowerupData) -> void:
	active_powerups[data.id] = data.duration
	state_changed.emit()

# Removes every effect. Called when a hunt starts or ends
func clear() -> void:
	if active_powerups.is_empty():
		return
	active_powerups.clear()
	state_changed.emit()

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	if active_powerups.is_empty():
		return
	
	var expired := false
	for id in active_powerups.keys():
		active_powerups[id] = float(active_powerups[id]) - delta
		if active_powerups[id] <= 0.0:
			active_powerups.erase(id)
			expired = true
		if expired:
			state_changed.emit()

# Changes how long actions take to complete (1.0x = normal speed)
func action_time_multiplier() -> float:
	var result := 1.0
	for id in active_powerups:
		var data := GameState.get_powerup(id)
		if data:
			result *= data.action_time_multiplier
	return result

# Changes how much points are worth (1.5x = +50%)
func score_multipler() -> float:
	var result := 1.0
	for id in active_powerups:
		var data := GameState.get_powerup(id)
		if data:
			result *= data.score_multiplier
	return result
