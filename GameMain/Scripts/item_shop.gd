extends Control

const MAIN_MENU := "res://GameMain/main_menu.tscn"
const SLOT_SIZE := Vector2(96, 96)
const SELECTED_COLOR := Color(1.0, 0.55, 0.55) 	# Color for selected item
const LOCKED_COLOR := Color(0.6, 0.6, 0.6)		# Color when the item is locked

# Things that the shop sells
const ITEMS := [
	{"type": "weapon", "id": "ruby_sniper", "count": 1, "unlock_high_score": 1000},
	{"type": "weapon", "id": "ruby_pistol", "count": 1},
	{"type": "ammo", "id": "small", "count": 50, "price": 100},
	{"type": "ammo", "id": "heavy", "count": 25, "price": 100},
	{"type": "weapon", "id": "sniper", "count": 1},
	{"type": "weapon", "id": "pistol", "count": 1},
	{"type": "powerup", "id": "energy_drink", "count": 1},
	{"type": "powerup", "id": "hashbrown", "count": 1},
]

# For UI
@onready var balance_label: Label = %BalanceLabel
@onready var high_score_label: Label = %HighScoreLabel
@onready var item_grid: GridContainer = %ItemGrid
@onready var item_icon: TextureRect = %ItemIcon
@onready var item_name_label: Label = %ItemName
@onready var item_info_label: Label = %ItemInfo
@onready var message_label: Label = %MessageLabel
@onready var buy_button: Button = %BuyButton
@onready var back_button: Button = %BackButton

var item_buttons: Array[Button] = []
var price_labels: Array[Label] = []

# -1 means that nothing was selected
var selected: int = -1

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	#GameState.add_money(1000) # DEV MODE
	
	for i in ITEMS.size():
		_make_cell(i)
		
	buy_button.pressed.connect(_on_buy_pressed)
	back_button.pressed.connect(_on_back_pressed)
	
	message_label.text = ""
	_refresh()
	
# Builds on grid cell with the item in it
func _make_cell(index: int) -> void:
	var cell := VBoxContainer.new()
	cell.add_theme_constant_override("separation", 6)
	
	var button := Button.new()
	button.custom_minimum_size = SLOT_SIZE
	button.add_theme_font_size_override("font_size", 14)
	button.text = _slot_text(ITEMS[index])
	
	# bind() tells the function which item was clicked
	button.pressed.connect(_on_item_pressed.bind(index))
	cell.add_child(button)
	
	var price_label := Label.new()
	price_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	price_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	price_label.custom_minimum_size = Vector2(SLOT_SIZE.x, 0)
	cell.add_child(price_label)
	
	item_grid.add_child(cell)
	item_buttons.append(button)
	price_labels.append(price_label)
	
################################# Item Helpers

# Turns a shop entry into the same Dictionary that the Inventory uses
func _item_dict(entry: Dictionary) -> Dictionary:
	return {"type": entry["type"], "id": entry["id"], "count": entry.get("count", 1)}
	
# Text on the item button
func _slot_text(entry: Dictionary) -> String:
	var text := Inventory.item_name(_item_dict(entry))
	if entry["type"] == "ammo":
		text += "\nx%d" % int(entry.get("count", 1))
	return text

# The shop entry's own price
func _price(entry: Dictionary) -> int:
	# If entry has price, use that.
	if entry.has("price"):
		return int(entry["price"])
		
	match entry["type"]:
		"weapon":
			var w:= GameState.get_weapon(entry["id"])
			return w.price if w else 0
		"powerup":
			var p := GameState.get_powerup(entry["id"])
			return p.price if p else 0
	return 0
	
# Check if the item is locked (Used for the milestone item that requires a certain high score)
func _is_locked(entry: Dictionary) -> bool:
	return GameState.high_score < int(entry.get("unlock_high_score", 0))

# used for the icon
func _icon(entry: Dictionary) -> Texture2D:
	match entry["type"]:
		"weapon":
			var w := GameState.get_weapon(entry["id"])
			return w.texture if w else null
		"powerup":
			var p := GameState.get_powerup(entry["id"])
			return p.icon if p else null
	return null

func _info_text(entry: Dictionary) -> String:
	var text := ""
	match entry["type"]:
		"weapon":
			var w := GameState.get_weapon(entry["id"])
			if w:
				text = "Damage: %d\nFire rate: %.1f shots/sec\nProjectile speed: %d px/sec\nRange: %d px\nMagazine: %d rounds\nReload time: %.1f sec\nAmmo: %s" % [w.damage, w.fire_rate, int(w.projectile_speed), int(w.max_range), w.magazine_size, w.reload_time, Inventory.ammo_name(w.ammo_type)]
		"ammo":
			text = "%d rounds.\n\nUsed by: %s\n\nEvery %d rounds takes up one storage slot." % [int(entry.get("count", 1)), Inventory.weapons_using_ammo(entry["id"]), Inventory.AMMO_STACK_SIZE]
		"powerup":
			var p := GameState.get_powerup(entry["id"])
			if p: 
				text = "%s\n\nLasts %d seconds." % [p.description, int(p.duration)]
		
	if _is_locked(entry):
		text += "\n\nLOCKED: Reach a high score of %d to unlock this. Your current high score is %d." % [int(entry["unlock_high_score"]), GameState.high_score]
	
	return text
	
################################# Drawing
func _refresh() -> void:
	balance_label.text = "Balance: %d" % GameState.money
	high_score_label.text = "High Score: %d" % GameState.high_score
	
	for i in ITEMS.size():
		var entry: Dictionary = ITEMS[i]
		if _is_locked(entry): 
			price_labels[i].text = "High Score of %d" % int(entry["unlock_high_score"])
			item_buttons[i].modulate = LOCKED_COLOR
		else:
			price_labels[i].text = "$%d" % _price(entry)
			item_buttons[i].modulate = Color.WHITE
		if i == selected:
			item_buttons[i].modulate = SELECTED_COLOR
			
	_update_info_panel()
		
func _update_info_panel() -> void:
	if selected < 0:
		item_icon.texture = null
		item_name_label.text = ""
		item_info_label.text = ""
		buy_button.text = "Buy"
		buy_button.disabled = true
		return
		
	var entry: Dictionary = ITEMS[selected]
	item_name_label.text = Inventory.item_name(_item_dict(entry))
	item_icon.texture = _icon(entry)
	item_info_label.text = _info_text(entry)
	
	if _is_locked(entry):
		buy_button.text = "Locked"
		buy_button.disabled = true
	else:
		buy_button.text = "Buy ($%d)" % _price(entry)
		buy_button.disabled = false
		
################################# Input
func _on_item_pressed(index: int) -> void:
	selected = index
	message_label.text = ""
	_refresh()
	
func _on_buy_pressed() -> void:
	if selected < 0:
		return
	var entry: Dictionary = ITEMS[selected]
	if _is_locked(entry):
		return
		
	# buy_item() returns "" if the purchase was valid
	var error := GameState.buy_item(entry["type"], entry["id"], int(entry.get("count", 1)), _price(entry))
	if error == "":
		message_label.text = "The Purchase was successful! Item is located in your storage."
	else:
		message_label.text = error
	_refresh()

func _on_back_pressed() -> void:
	get_tree().change_scene_to_file(MAIN_MENU)
