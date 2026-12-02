extends Node

signal storage_changed
signal loadout_changed

enum Bag {STORAGE, LOADOUT}

const STORAGE_SLOTS := 15
const LOADOUT_SLOTS := 8
const AMMO_STACK_SIZE := 100
const POWERUP_STACK_SIZE := 5

# Names shown in the UI
const AMMO_NAMES := {"small": "Light Ammo", "heavy": "Heavy Ammo"}

var storage: Array[Dictionary] = []
var loadout: Array[Dictionary] = []

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	# Starting items (matches the storage mockup)
	add_item(Bag.STORAGE, "weapon", "pistol", 1)
	add_item(Bag.STORAGE, "weapon", "sniper", 1)
	add_item(Bag.STORAGE, "ammo", "small", 100)
	add_item(Bag.STORAGE, "ammo", "heavy", 25)
	#add_item(Bag.STORAGE, "powerup", "energy_drink", 1)
	#add_item(Bag.STORAGE, "powerup", "hashbrown", 1)
	
	# DEV PURPOSE OF TESTINGTING hunting_game.tcsn
	#add_item(Bag.LOADOUT, "weapon", "pistol", 1)
	#add_item(Bag.LOADOUT, "weapon", "sniper", 1)
	#add_item(Bag.LOADOUT, "ammo", "small", 100)
	#add_item(Bag.LOADOUT, "ammo", "heavy", 25)
	#add_item(Bag.LOADOUT, "powerup", "energy_drink", 2)
	#add_item(Bag.LOADOUT, "powerup", "hashbrown", 3)
	
# =================== BASIC HELPERS =================== #
func _list(bag: int) -> Array[Dictionary]:
	return storage if bag == Bag.STORAGE else loadout
	
func _changed(bag: int) -> void:
	if bag == Bag.STORAGE:
		storage_changed.emit()
	else:
		loadout_changed.emit()
		
func capacity(bag: int) -> int:
	return STORAGE_SLOTS if bag == Bag.STORAGE else LOADOUT_SLOTS
	
func slots_used(bag: int) -> int:
	return _list(bag).size()
	
func free_slots(bag: int) -> int:
	return capacity(bag) - slots_used(bag)
	
func bag_name(bag: int) -> String:
	return "storage" if bag == Bag.STORAGE else "loadout"
	
# How many of an item fits into one slot
func stack_limit(type: String) -> int:
	match type:
		"ammo":
			return AMMO_STACK_SIZE
		"powerup":
			return POWERUP_STACK_SIZE
	return 1

# Returns a copy of the stack in a slot, or an empty Dictionary if the slot is empty
func get_slot(bag: int, index: int) -> Dictionary:
	var list := _list(bag)
	if index < 0  or index >= list.size():
		return {}
	if int(list[index]["count"]) <= 0:
		return {}
	return list[index].duplicate()
	
# =================== ADDING / COUNTING / MOVING =================== #
# This function is true if "count" items can fit within the bag
func can_add(bag: int, type: String, id: String, count: int) -> bool:
	var limit := stack_limit(type)
	var room := free_slots(bag) * limit
	for slot in _list(bag):
		if slot["type"] == type and slot["id"] == id:
			room += limit - int(slot["count"])
	return room >= count

# Adds items to a bag
func add_item(bag: int, type: String, id: String, count: int) -> int:
	var list := _list(bag)
	var limit := stack_limit(type)
	var remaining := count
	
	# Top up existing stacks of the same item that aren't full yet
	for slot in list:
		if remaining <= 0:
			break
		if slot["type"] == type and slot["id"] == id and int(slot["count"]) < limit:
			var added := mini(limit - int(slot["count"]), remaining)
			slot["count"] = int(slot["count"]) + added
			remaining -= added
			
	# Put whatever is left into new slots, while the bag has free slots
	while remaining > 0 and list.size() < capacity(bag):
		var added := mini(limit, remaining)
		list.append({"type": type, "id": id, "count": added})
		remaining -= added
		
	_changed(bag)
	return remaining
	
# Total numbe of items across all slots of a bag
func count_items(bag: int, type: String, id: String) -> int:
	var total := 0
	for slot in _list(bag):
		if slot["type"] == type and slot["id"] == id:
			total += int(slot["count"])
	return total
	
# If only part of an ammo stack fits, the rest stays where it was
func move_slot(from_bag: int, index: int, to_bag: int) -> String:
	var source := _list(from_bag)
	if index < 0 or index >= source.size():
		return ""
		
	var item: Dictionary = source[index]
	var amount := int(item["count"])
	var leftover := add_item(to_bag, item["type"], item["id"], amount)
	
	if leftover == amount:
		return "Not enough room in the %s." % bag_name(to_bag)
		
	if leftover == 0:
		source.remove_at(index)
	else:
		item["count"] = leftover # only part of the stack fits
	
	_changed(from_bag)
	return ""
	
# Removes slots whose stack has dropped to 0 (All ammo was used up on a hunt)
func remove_empty_slots(bag: int) -> void:
	var list := _list(bag)
	for i in range(list.size() - 1, -1, -1):
		if int(list[i]["count"]) <= 0:
			list.remove_at(i)
	_changed(bag)

# =================== WEAPON QUERIES =================== #

# True if the player has the weapon anywhere (storage or loadout)
func has_weapon(weapon_id: String) -> bool:
	return count_items(Bag.STORAGE, "weapon", weapon_id) > 0 or count_items(Bag.LOADOUT, "weapon", weapon_id) > 0

func loadout_has_weapon(weapon_id: String) -> bool:
	return count_items(Bag.LOADOUT, "weapon", weapon_id) > 0
	
# ID of the first weapon in the loadout (lowestr slot), or "" if there is none
func first_loadout_weapon() -> String:
	for slot in loadout:
		if slot["type"] == "weapon":
			return slot["id"]
	return ""
	
# =================== HUNT HELPERS (Used by GameState during a hunt) =================== #
# Ammo carried in the loadout for an ammo type
func get_loadout_ammo(ammo_type: String) -> int:
	return count_items(Bag.LOADOUT, "ammo", ammo_type)

# Takes up to the max value of rounds from the loadout. Returns how many were taken.
# Emptied stacks stay in their slot until remove_empty_slots() runs
func take_loadout_ammo(ammo_type: String, amount: int) -> int:
	var remaining := amount
	for slot in loadout:
		if remaining <= 0:
			break
		if slot["type"] == "ammo" and slot["id"] == ammo_type:
			var taken := mini(int(slot["count"]), remaining)
			slot["count"] = int(slot["count"]) - taken
			remaining -= taken
	_changed(Bag.LOADOUT)
	return amount - remaining

# Puts rounds back into the loadout. Returns how many did not fit
func add_loadout_ammo(ammo_type: String, amount: int) -> int:
	return add_item(Bag.LOADOUT, "ammo", ammo_type, amount)
	
# If the timer ran out, then the loadout is gone for good
func clear_loadout() -> void:
	loadout.clear()
	_changed(Bag.LOADOUT)
	
# =================== Display Helpers (For the UI) =================== #
func ammo_name(ammo_type: String) -> String:
	return AMMO_NAMES.get(ammo_type, ammo_type)
	
# Readable name of the item in a slot ("" for an empty slot)
func item_name(item: Dictionary) -> String:
	if item.is_empty():
		return ""
	match item["type"]:
		"weapon":
			var w := GameState.get_weapon(item["id"])
			return w.display_name if w else item["id"]
		"ammo":
			return ammo_name(item["id"])
		"powerup":
			var p := GameState.get_powerup(item["id"])
			return p.display_name if p else item["id"]
	return item["id"]
	
# Text shown on a slot button: the name, plus "x100" for ammo
func slot_text(item: Dictionary) -> String:
	if item.is_empty():
		return ""
	if item["type"] == "ammo" or item["type"] == "powerup":
		return "%s\nx%d" % [item_name(item), int(item["count"])]
	return item_name(item)
	
# shows name of the weapon that uses an ammo type
func weapons_using_ammo(ammo_type: String) -> String:
	var names := PackedStringArray()
	for weapon_id in GameState.weapon_database:
		var w: WeaponData = GameState.weapon_database[weapon_id]
		if w.ammo_type == ammo_type:
			names.append(w.display_name)
	return ", ".join(names) if names.size() > 0 else "nothing yet"
	
# Uses up one item from LOADOUT slot (powerup for now)
func use_loadout_item(index: int) -> bool:
	if index < 0 or index >= loadout.size():
		return false
	if int(loadout[index]["count"]) <= 0:
		return false
	loadout[index]["count"] = int(loadout[index]["count"]) - 1
	_changed(Bag.LOADOUT)
	return true

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
