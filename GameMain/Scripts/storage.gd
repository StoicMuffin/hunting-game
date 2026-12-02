extends Control

var MAIN_MENU := "res://GameMain/main_menu.tscn"

const SLOT_SIZE := Vector2(96, 96)
const SELECTED_COLOR := Color(1.0, 0.55, 0.55)

@onready var storage_grid: GridContainer = %StorageGrid
@onready var loadout_row: HBoxContainer = %LoadoutRow
@onready var storage_count_label: Label = %StorageCountLabel
@onready var loadout_count_label: Label = %LoadoutCountLabel
@onready var item_icon: TextureRect = %ItemIcon
@onready var item_name_label: Label = %ItemName
@onready var item_info_label: Label = %ItemInfo
@onready var action_button: Button = %ActionButton
@onready var message_label: Label = %MessageLabel
@onready var back_button: Button = %BackButton

var storage_buttons: Array[Button] = []
var loadout_buttons: Array[Button] = []

# The slot the player has selected
var selected_bag: int = Inventory.Bag.STORAGE
var selected_index: int = -1 						# -1 means that nothing is currently selected

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	# Clean up any ammo stacks that were fully used up on the last hunt
	Inventory.remove_empty_slots(Inventory.Bag.LOADOUT)
	
	# Create one button per slot
	for i in Inventory.STORAGE_SLOTS:
		storage_buttons.append(_make_slot_button(Inventory.Bag.STORAGE, i, storage_grid))
	for i in Inventory.LOADOUT_SLOTS:
		loadout_buttons.append(_make_slot_button(Inventory.Bag.LOADOUT, i, loadout_row))
		
	# Redraw whenever the inventory changes
	Inventory.storage_changed.connect(_refresh)
	Inventory.loadout_changed.connect(_refresh)
	
	action_button.pressed.connect(_on_action_pressed)
	back_button.pressed.connect(_on_back_pressed)
	
	message_label.text = ""
	_refresh()
	
func _make_slot_button(bag: int, index: int, parent: Control) -> Button:
	var button := Button.new()
	button.custom_minimum_size = SLOT_SIZE
	button.add_theme_font_size_override("font_size", 14)
	# Bind() adds which slot this button is, so one function handles every slot
	button.pressed.connect(_on_slot_pressed.bind(bag, index))
	parent.add_child(button)
	return button
	
# =================== DRAWING =================== #
func _refresh() -> void:
	_update_buttons(storage_buttons, Inventory.Bag.STORAGE)
	_update_buttons(loadout_buttons, Inventory.Bag.LOADOUT)
	
	storage_count_label.text = "Slots: %d / %d" % [Inventory.slots_used(Inventory.Bag.STORAGE), Inventory.STORAGE_SLOTS]
	loadout_count_label.text = "Slots: %d / %d" % [Inventory.slots_used(Inventory.Bag.LOADOUT), Inventory.LOADOUT_SLOTS]

	_update_info_panel()
	
func _update_buttons(buttons: Array[Button], bag: int) -> void:
	for i in buttons.size():
		buttons[i].text = Inventory.slot_text(Inventory.get_slot(bag, i))
		var is_selected := (bag == selected_bag and i == selected_index)
		buttons[i].modulate = SELECTED_COLOR if is_selected else Color.WHITE

func _update_info_panel() -> void:
	var item := Inventory.get_slot(selected_bag, selected_index)
	
	# If nothing is selected (or an empty slot is selected)
	if item.is_empty():
		item_icon.texture = null
		item_name_label.text = ""
		item_info_label.text = ""
		action_button.text = "Add to loadout"
		action_button.disabled = true
		return
		
	item_icon.texture = null
	item_name_label.text = Inventory.item_name(item)
	
	match item["type"]:
		"weapon":
			_show_weapon_info(item)
		"ammo":
			_show_ammo_info(item)
		"powerup":
			_show_powerup_info(item)
		_:
			item_info_label.text = ""
			
	action_button.disabled = false
	if selected_bag == Inventory.Bag.STORAGE:
		action_button.text = "Add to Loadout"
	else: 
		action_button.text = "Move to Storage"
		
func _show_weapon_info(item: Dictionary) -> void:
	var w := GameState.get_weapon(item["id"])
	if w == null:
		item_info_label.text = "No data found for this weapon."
		return
		
	item_icon.texture = w.texture	# Blank for now because we have no textures
	item_info_label.text = "Damage: %d\nFire rate: %.1f shots/sec\nProjectile speed: %d px/sec\nRange: %d px\nMagazine: %d rounds\nReload time: %.1f sec\nAmmo: %s\nPrice: $%d" % [w.damage, w.fire_rate, int(w.projectile_speed), int(w.max_range), w.magazine_size, w.reload_time, Inventory.ammo_name(w.ammo_type), w.price]
	
func _show_ammo_info(item: Dictionary) -> void:
	var a := GameState.get_ammo(item["id"])
	
	item_info_label.text = "%d / %d rounds in this slot\n\nUsed by %s" % [
		int(item["count"]), Inventory.AMMO_STACK_SIZE, Inventory.weapons_using_ammo(item["id"])
	]
	
func _show_powerup_info(item: Dictionary) -> void:
	var p := GameState.get_powerup(item["id"])
	if p == null:
		item_info_label.text = "No data found for this powerup"
		return
	item_icon.texture = p.icon
	item_info_label.text = "%s\n\nDuration: %d sec\n%d / %d in this slot\nPrice: $%d" % [
		p.description, int(p.duration), int(item["count"]), Inventory.POWERUP_STACK_SIZE, p.price
	]
	
# =================== PLAYER INPUT =================== #
	
func _on_slot_pressed(bag: int, index: int) -> void:
	message_label.text = ""
	if Inventory.get_slot(bag, index).is_empty():
		selected_index = -1						# Clicking an empty slot clears the selection
	else:
		selected_bag = bag
		selected_index = index
		
	_refresh()

# Moves the selected stack to the other bag
func _on_action_pressed() -> void:
	if selected_index < 0:
		return
		
	var target: int = Inventory.Bag.STORAGE
	if selected_bag == Inventory.Bag.STORAGE:
		target = Inventory.Bag.LOADOUT
		
	var error := Inventory.move_slot(selected_bag, selected_index, target)
	message_label.text = error			# If error = "", then it worked
	if error == "":
		selected_index = -1
	_refresh()

func _on_back_pressed() -> void:
	get_tree().change_scene_to_file(MAIN_MENU)
