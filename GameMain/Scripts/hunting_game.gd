extends Node2D

var Main_Menu := "res://GameMain/main_menu.tscn"

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	GameState.start_round()
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass


func _on_test_back_button_pressed() -> void:
	get_tree().change_scene_to_file(Main_Menu)
