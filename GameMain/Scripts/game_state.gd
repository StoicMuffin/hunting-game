extends Node



# Persistent data that is kept between hunts
var money: int = 0
var high_score: int = 0

# Currently equipped weapon that player starts a hunt with
var equipped_weapon: String = "pistol"

# Starting ammo for testing
var ammo: Dictionary = {"small": 60, "heavy": 10}

# Table for weapon IDs that point to .tres resource
var weapon_database: Dictionary = {
	"pistol": preload("res://GameMain/Weapons/pistol.tres"),
	"ruby_pistol": preload("res://GameMain/Weapons/ruby_pistol.tres"),
	"sniper": preload("res://GameMain/Weapons/sniper.tres"),
	"ruby_sniper": preload("res://GameMain/Weapons/ruby_sniper.tres")
}

# Table for powerups that point to .tres resource
var powerup_database: Dictionary = {
	"energy_drink": preload("res://GameMain/Powerups/energy_drink.tres"),
	"hashbrown": preload("res://GameMain/Powerups/hashbrown.tres")
}

# Data that is tracked each round
var current_score: int = 0
var kills: int = 0
var loadout_lost: bool = false

signal money_changed(new_amount: int)
signal weapon_equipped(weapon_id: String)
signal item_purchased(item_id: String)
signal score_changed(new_score: int)


func get_powerup(powerup_id: String) -> PowerupData:
	return powerup_database.get(powerup_id)

################################# FUNCTIONS RELATED TO MONEY
func add_money(amount: int) -> void:
	money = money + amount
	money_changed.emit(money)
	
func spend_money(amount: int) -> bool:
	if money < amount:
		return false
	money = money - amount
	money_changed.emit(money)
	return true
################################# Weapons / Inventory Functions
func owns_weapon(weapon_id: String) -> bool:
	return Inventory.has_weapon(weapon_id)

func buy_item(type: String, id: String, count: int, price: int) -> String:
	if money < price:
		return "Not enough money."
	if not Inventory.can_add(Inventory.Bag.STORAGE, type, id, count):
		return "Not enough room in storage."
	spend_money(price)
	Inventory.add_item(Inventory.Bag.STORAGE, type, id, count)
	item_purchased.emit(id)
	return ""
	
func equip_weapon(weapon_id: String) -> bool:
	if not owns_weapon(weapon_id):
		return false
	equipped_weapon = weapon_id
	weapon_equipped.emit(weapon_id)
	return true
	
func prepare_hunt() -> bool:
	var first_weapon := Inventory.first_loadout_weapon()
	if first_weapon == "":
		return false
	equipped_weapon = first_weapon
	return true
	
################################# Score / Round Functions
func start_round() -> void:
	Powerups.clear()
	current_score = 0
	kills = 0
	loadout_lost = false
	score_changed.emit(current_score)
	
func add_score(points: int) -> void:
	var boosted := roundi(points * Powerups.score_multipler())
	current_score = current_score + boosted
	score_changed.emit(current_score)
	
func register_kill(points: int) -> void:
	kills += 1
	add_score(points)
	
func end_round(extracted: bool, time_taken: float) -> Dictionary:
	Powerups.clear()
	var earnings := 0
	var new_high_score := false
	
	if extracted:
		# Only successful extraction pays out and counts for a higher score
		earnings = current_score
		add_money(earnings)
		if current_score > high_score:
			high_score = current_score
			new_high_score = true
	else:
		lost_loadout()
		
	return {
		"extracted": extracted,
		"time": time_taken,
		"kills": kills,
		"score": current_score,
		"earnings": earnings,
		"high_score": high_score,
		"new_high_score": new_high_score,
	}
	
func lost_loadout() -> void:
	loadout_lost = true
	print("Timer ran out: loadout lost!") #DEBUG PURPOSE
	Inventory.clear_loadout()
	
func get_weapon(weapon_id: String) -> WeaponData:
	return weapon_database.get(weapon_id)
	
func get_ammo(ammo_type: String) -> int:
	return Inventory.get_loadout_ammo(ammo_type)
	
func add_ammo(ammo_type: String, amount: int) -> void:
	Inventory.add_loadout_ammo(ammo_type, amount)
	
# Removes up to 'amout' from reserve and returns how many were actually taken
func take_ammo(ammo_type: String, amount: int) -> int:
	return Inventory.take_loadout_ammo(ammo_type, amount)

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
