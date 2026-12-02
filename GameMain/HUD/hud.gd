extends CanvasLayer
# Display score, timer, equipped weapon, and its ammo.

@onready var score_label: Label = %ScoreLabel
@onready var timer_label: Label = %TimerLabel
@onready var weapon_label: Label = %WeaponLabel
@onready var ammo_label: Label = %AmmoLabel
@onready var loadout_row: HBoxContainer = %LoadoutRow
@onready var effects_label: Label = %EffectsLabel

const ACTIVE_COLOR := Color(1.0, 0.9, 0.4)

const LOW_TIME_WARNING := 30		# TIMER turns red at or below this many seconds
const SLOT_SIZE := Vector2(84, 84)
const EQUIPPED_COLOR := Color(1.0, 0.55, 0.55)

var player
var slot_buttons: Array[Button] = []

func _ready() -> void:
	for i in Inventory.LOADOUT_SLOTS:
		var slot := Button.new()
		slot.custom_minimum_size = SLOT_SIZE
		slot.add_theme_font_size_override("font_size", 13)
		slot.focus_mode = Control.FOCUS_NONE
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		loadout_row.add_child(slot)
		slot_buttons.append(slot)

func setup(p) -> void:
	player = p
	player.ammo_changed.connect(_on_ammo_changed)
	GameState.score_changed.connect(_on_score_changed)
	Powerups.state_changed.connect(_refresh_loadout)
	
	# The player gives the starting ammo before connected
	_on_score_changed(GameState.current_score)
	_on_ammo_changed(player.mag, GameState.get_ammo(player.current_weapon.ammo_type))

func _on_score_changed(new_score: int) -> void:
	score_label.text = "Score: %d" % new_score
	
# Fires on every shot, reload, and weapon swap
func _on_ammo_changed(mag: int, reserve: int) -> void:
	weapon_label.text = player.current_weapon.display_name
	ammo_label.text = ": %d / %d" % [mag, reserve]
	_refresh_loadout()

# Updates the loadout row: weapon slots show the key to press, the equipped weapon is highlighted
func _refresh_loadout() -> void:
	for i in slot_buttons.size():
		var item := Inventory.get_slot(Inventory.Bag.LOADOUT, i)
		var text := Inventory.slot_text(item)
		var equipped := false
		var active := false
		
		if not item.is_empty() and item["type"] == "weapon":
			text = "[%d]\n%s" % [i+1, text]
			equipped = player != null and player.current_weapon != null and item["id"] == player.current_weapon.id
		elif not item.is_empty() and item["type"] == "powerup":
			text = "[%d]\n%s" % [i + 1, text]
			active = Powerups.active_powerups.has(item["id"])
			
		slot_buttons[i].text = text
		if equipped:
			slot_buttons[i].modulate = EQUIPPED_COLOR
		elif active:
			slot_buttons[i].modulate = ACTIVE_COLOR
		else:
			slot_buttons[i].modulate = Color.WHITE
		
# Called every frame by hunting_game.gd. Shows the time as minutes:seconds
func update_time(seconds_left: float) -> void:
	var total := ceili(maxf(seconds_left, 0.0))
	timer_label.text = "Time: %d:%02d" % [floori(total / 60.0), total % 60]
	
	# Warn the player when time is almost up
	if total <= LOW_TIME_WARNING:
		timer_label.modulate = Color.RED
	else:
		timer_label.modulate = Color.WHITE
	
func _process(_delta: float) -> void:
	var lines := PackedStringArray()
	for id in Powerups.active_powerups:
		var data := GameState.get_powerup(id)
		if data:
			lines.append("%s: %ds" % [data.display_name, ceili(Powerups.active_powerups[id])])
		effects_label.text = "\n".join(lines)
