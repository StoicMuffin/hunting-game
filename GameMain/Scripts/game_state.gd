extends Node

# Persistent data that is kept between hunts
var money: int = 0
var high_score: int = 0

# Weapon IDs of the weapons they own
var owned_weapons: Array[String] = ["pistol", "sniper"]

# Currently equipped weapon that player starts a hunt with
var equipped_weapon: String = "pistol"

# Starting ammo for testing
var ammo: Dictionary = {"small": 60, "heavy": 10}

# Table for weapon IDs that point to .tres resource
var weapon_database: Dictionary = {
	"pistol": preload("res://GameMain/Weapons/pistol.tres"),
	"sniper": preload("res://GameMain/Weapons/sniper.tres")
}

# Data that is tracked each round
var current_score: int = 0
var kills: int = 0
var loadout_lost: bool = false

signal money_changed(new_amount: int)
signal weapon_equipped(weapon_id: String)
signal item_purchased(item_id: String)
signal score_changed(new_score: int)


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
	return weapon_id in owned_weapons

func buy_weapon(weapon_id: String, price: int) -> bool:
	if owns_weapon(weapon_id):
		return false
	if not spend_money(price):
		return false
	owned_weapons.append(weapon_id)
	item_purchased.emit(weapon_id)
	return true
	
func equip_weapon(weapon_id: String) -> bool:
	if not owns_weapon(weapon_id):
		return false
	equipped_weapon = weapon_id
	weapon_equipped.emit(weapon_id)
	return true
	
################################# Score / Round Functions
func start_round() -> void:
	current_score = 0
	kills = 0
	loadout_lost = false
	score_changed.emit(current_score)
	
func add_score(points: int) -> void:
	current_score = current_score + points
	score_changed.emit(current_score)
	
func register_kill(points: int) -> void:
	kills += 1
	add_score(points)
	
func end_round(extracted: bool, time_taken: float) -> Dictionary:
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
	# TODO (Loadout/Storage): 
	# * Delete the items that the player brought on this hunt
	# * On successful extraction, they keep everything
	
func get_weapon(weapon_id: String) -> WeaponData:
	return weapon_database.get(weapon_id)
	
func get_ammo(ammo_type: String) -> int:
	return ammo.get(ammo_type, 0)
	
func add_ammo(ammo_type: String, amount: int) -> void:
	ammo[ammo_type] = get_ammo(ammo_type) + amount
	
# Removes up to 'amout' from reserve and returns how many were actually taken
func take_ammo(ammo_type: String, amount: int) -> int:
	var taken := mini(amount, get_ammo(ammo_type))
	ammo[ammo_type] = get_ammo(ammo_type) - taken
	return taken

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
