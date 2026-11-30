extends Control

const HUNTING_GAME := "res://GameMain/hunting_game.tscn"
const MAIN_MENU := "res://GameMain/main_menu.tscn"

const SLOT_SIZE := Vector2(96, 96)

# "%Name" used for labels and buttons
@onready var loadout_row: HBoxContainer = %LoadoutRow
@onready var warning_label: Label = %WarningLabel
@onready var yes_button: Button = %YesButton
@onready var no_button: Button = %NoButton

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	# Remove ammo stacks that were fully used up on the last hunt
	Inventory.remove_empty_slots(Inventory.Bag.LOADOUT)
	
	# Draw the 8 loadout slots (display only)
	for i in Inventory.LOADOUT_SLOTS:
		var slot := Button.new()
		slot.custom_minimum_size = SLOT_SIZE
		slot.add_theme_font_size_override("font_size", 14)
		slot.text = Inventory.slot_text(Inventory.get_slot(Inventory.Bag.LOADOUT, i))
		slot.focus_mode = Control.FOCUS_NONE
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE # Looks like a slot but it can't be clicked
		loadout_row.add_child(slot)
		
	# The player needs at least one weapon to hunt
	var has_weapon := Inventory.first_loadout_weapon() != ""
	warning_label.visible = not has_weapon
	yes_button.disabled = not has_weapon
	
	yes_button.pressed.connect(_on_yes_pressed)
	no_button.pressed.connect(_on_no_pressed)
	
func _on_yes_pressed() -> void:
	# Prepare the hunting game scene and piucks the starting weapon from the loadout
	if GameState.prepare_hunt():
		get_tree().change_scene_to_file(HUNTING_GAME)

func _on_no_pressed() -> void:
	get_tree().change_scene_to_file(MAIN_MENU)
