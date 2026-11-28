extends CanvasLayer
# Display score, timer, equipped weapon, and its ammo.

@onready var score_label: Label = %ScoreLabel
@onready var timer_label: Label = %TimerLabel
@onready var weapon_label: Label = %WeaponLabel
@onready var ammo_label: Label = %AmmoLabel

const LOW_TIME_WARNING := 30		# TIMER turns red at or below this many seconds

var player

func setup(p) -> void:
	player = p
	player.ammo_changed.connect(_on_ammo_changed)
	GameState.score_changed.connect(_on_score_changed)
	
	# The player gives the starting ammo before connected
	_on_score_changed(GameState.current_score)
	_on_ammo_changed(player.mag, GameState.get_ammo(player.current_weapon.ammo_type))

func _on_score_changed(new_score: int) -> void:
	score_label.text = "Score: %d" % new_score
	
# Fires on every shot, reload, and weapon swap
func _on_ammo_changed(mag: int, reserve: int) -> void:
	weapon_label.text = player.current_weapon.display_name
	ammo_label.text = ": %d / %d" % [mag, reserve]
	
# Called every frame by hunting_game.gd. Shows the time as minutes:seconds
func update_time(seconds_left: float) -> void:
	var total := ceili(maxf(seconds_left, 0.0))
	timer_label.text = "Time: %d:%02d" % [floori(total / 60.0), total % 60]
	
	# Warn the player when time is almost up
	if total <= LOW_TIME_WARNING:
		timer_label.modulate = Color.RED
	else:
		timer_label.modulate = Color.WHITE
	
