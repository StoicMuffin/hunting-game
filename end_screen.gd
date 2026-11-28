extends CanvasLayer

const MAIN_MENU := "res://GameMain/main_menu.tscn"

@onready var title_label: Label = %TitleLabel
@onready var time_label: Label = %TimeLabel
@onready var kills_label: Label = %KillsLabel
@onready var score_label: Label = %ScoreLabel
@onready var earnings_label: Label = %EarningsLabel
@onready var high_score_label: Label = %HighScoreLabel
@onready var return_button: Button = %ReturnButton

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	hide()
	return_button.pressed.connect(_on_return_pressed)
	
func show_results(results: Dictionary) -> void:
	if results["extracted"]:
		title_label.text = "EXTRACTED!"
	else:
		title_label.text = "TIME'S UP! LOADOUT LOST!"
		
	time_label.text = "Run time: %s" % _format_time(results["time"])
	kills_label.text = "Kills: %d" % results["kills"]
	score_label.text = "Score: %d" % results["score"]
	earnings_label.text = "Earnings: $%d" % results["earnings"]
	
	var high_score_text := "High score: %d" % results["high_score"]
	if results["new_high_score"]:
		high_score_text += "   (NEW BEST!)"
	high_score_label.text = high_score_text
	
	show()
	get_tree().paused = true # Freezes everything behind the screen
	
func _on_return_pressed() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(MAIN_MENU)
	
func _format_time(seconds: float) -> String:
	var total := int(seconds)
	return "%d:%02d" % [floori(total / 60.0), total % 60]
