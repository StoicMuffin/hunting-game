extends Node2D

const ROUND_TIME := 180.0 # Seconds per hunt

@onready var player = $Player
@onready var hud = $HUD
@onready var end_screen = $EndScreen
@onready var extraction_point = $ExtractionPoint

var time_left: float = ROUND_TIME
var round_over: bool = false

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	GameState.start_round()
	hud.setup(player)
	hud.update_time(time_left)
	extraction_point.extracted.connect(_on_extracted)

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	if round_over:
		return
		
	time_left -= delta
	hud.update_time(time_left)
	
	# If player ran out of time
	if time_left <= 0.0:
		_finish_round(false) 
		
func _on_extracted() -> void:
	_finish_round(true)
	
func _finish_round(extracted: bool) -> void:
	if round_over:
		return
	
	round_over = true
	
	var time_taken := ROUND_TIME - maxf(time_left, 0.0)
	var results := GameState.end_round(extracted, time_taken)	# Pays out and builds the stats
	end_screen.show_results(results) # Shows the screen and pauses the game
