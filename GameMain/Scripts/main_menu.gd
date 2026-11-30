extends Control

var Hunting_Game := "res://GameMain/hunt_ready.tscn"
var Item_Shop := "res://GameMain/item_shop.tscn"
var Storage := "res://GameMain/storage.tscn"

@onready var balance_label: Label = %BalanceLabel
@onready var high_score_label: Label = %HighScoreLabel

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	balance_label.text = "Balance: $%d" % GameState.money
	high_score_label.text = "High Score: %d" % GameState.high_score


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass


func _on_enter_forest_button_pressed() -> void:
	get_tree().change_scene_to_file(Hunting_Game)

func _on_enter_storage_button_pressed() -> void:
	get_tree().change_scene_to_file(Storage)

func _on_enter_item_shop_button_pressed() -> void:
	get_tree().change_scene_to_file(Item_Shop)
