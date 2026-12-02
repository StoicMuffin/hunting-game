extends CharacterBody2D

# Emitted when ammo changes. Used to show ammo later
signal ammo_changed(mag: int, reserve: int)

# Loaded once on startup
const PROJECTILE := preload("res://projectile.tscn")

# Player's body sprite never rotates. Only the WeaponPivot turns toward the mouse
@onready var weapon_pivot: Node2D = $WeaponPivot
@onready var weapon_sprite: Sprite2D = $WeaponPivot/WeaponSprite
@onready var muzzle: Marker2D = $WeaponPivot/Muzzle
@onready var status_label: Label = $StatusLabel			# Shows "Reloading..." or "Swapping..."

const SPEED = 250.0	# Movement speed of player
const SWAP_TIME = 2	# Seconds it takes for player to swap from one weapon to another

var current_weapon: WeaponData			# The weapon that the player is currently holding
var mag: int = 0						# Bullets left in the current weapon's magazine
var cooldown: float = 0.0				# Seconds until the next shot is allowed
var reloading: bool = false				# State is True when reloading
var swapping: bool = false				# State is True when swapping weapons
var aim_direction := Vector2.RIGHT		# Direction from the player to the mouse
var muzzle_offset := Vector2.ZERO

# Rounds left in each weapon's mag: weapon_id -> int
var mags: Dictionary = {}

func _ready() -> void:
	_set_status("")
	# Start the game with weapon equipped in GameState (pistol currently)
	equip(GameState.equipped_weapon)
	add_to_group("player")

# Runs when the player exits hunting_game.tscn
func _exit_tree() -> void:
	if GameState.loadout_lost:
		return
	
	if current_weapon:
		mags[current_weapon.id] = mag # Save the weapon in hand
	for weapon_id in mags:
		var w := GameState.get_weapon(weapon_id)
		if w:
			GameState.add_ammo(w.ammo_type, mags[weapon_id])
			
	# Remove ammo stacks that ended up empty
	Inventory.remove_empty_slots(Inventory.Bag.LOADOUT)

# Handles player movement for moving around the map
func _physics_process(delta: float) -> void:
	# Movement
	var direction := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = direction * SPEED
	move_and_slide()
	
	# Points the weapon at the mouse
	_update_aim()
	
	# Count the cooldown to 0 then player can shoot
	cooldown = maxf(cooldown - delta, 0.0)
	if Input.is_action_pressed("shoot"):
		shoot()

# Turn the wapon toward mouse and flip it so its never upside down
func _update_aim() -> void:
	var to_mouse := get_global_mouse_position() - global_position
	
	# if mouse is right on top of the player, keep the previous aim
	if to_mouse.length() < 1.0:
		return
		
	aim_direction = to_mouse.normalized()
	weapon_pivot.rotation = aim_direction.angle()
	
	# The weapon PNG faces right with grip down. When aimin left, flip picture so grip always stays pointing down
	weapon_sprite.flip_v = aim_direction.x < 0.0
	_place_muzzle()

# Show the weapon's image in the player's hands and puts the muzzle at the tip of the barrel
func _update_weapon_sprite() -> void:
	weapon_sprite.texture = current_weapon.texture
	
	var texture_size := current_weapon.texture.get_size()
	var scaled_size := texture_size * weapon_sprite.scale
	
	# muzzle_point is measured from image's top left corner
	var point := current_weapon.muzzle_point
	if point == Vector2.ZERO:
		point = Vector2(texture_size.x, texture_size.y / 2.0)
	muzzle_offset = (point - texture_size / 2.0) * weapon_sprite.scale
	_place_muzzle()
	
func _place_muzzle() -> void:
	var offset := muzzle_offset
	if weapon_sprite.flip_v:
		offset.y = -offset.y
	muzzle.position = weapon_sprite.position + offset
	
# Shows reload or swap weapon status
func _set_status(text: String) -> void:
	status_label.text = text
	status_label.visible = text != ""
		
func _unhandled_input(event: InputEvent) -> void:
	# If player presses "R" key, they reload
	if event.is_action_pressed("reload"):
		reload()
		
	#TEMP weapon switching for testing; remove once loadout is implemented
	if event is InputEventKey and event.pressed and not event.echo:
		var slot_index: int = int(event.keycode) - KEY_1
		if slot_index >= 0 and slot_index < Inventory.LOADOUT_SLOTS:
			var item := Inventory.get_slot(Inventory.Bag.LOADOUT, slot_index)
			if not item.is_empty() and item["type"] == "weapon":
				_try_swap(item["id"])
			elif not item.is_empty() and item["type"] == "powerup":
				_use_powerup(slot_index, item["id"])

# Try swapping to new weapon
func _try_swap(weapon_id: String) -> void:
	# If player is currently swapping or they are trying to swap to the same weapon, nothing happens
	if swapping or weapon_id == current_weapon.id:
		return
	# If player attempts to swap to invalid/unowned weapon, nothing happens
	if not GameState.owns_weapon(weapon_id):
		return
	
	# Set swapping state to true and don't allow reloads
	swapping = true
	reloading = false
	mags[current_weapon.id] = mag	# Remember how many bullets are left in current weapon
	_set_status("Swapping...")
	
	# Wait for swap delay
	await get_tree().create_timer(SWAP_TIME * Powerups.action_time_multiplier()).timeout
	
	GameState.equip_weapon(weapon_id)	# Change the current weapon equiped in Game State
	equip(weapon_id)					# Put in the player's control
	swapping = false
	_set_status("")
	
# Use one powerup from the loadout slot
func _use_powerup(slot_index: int, powerup_id: String) -> void:
	var data := GameState.get_powerup(powerup_id)
	if data == null:
		return
	if Inventory.use_loadout_item(slot_index):
		Powerups.activate(data)

# Equip a new weapon. Used at start of a hunt and at the end of a swap
func equip(weapon_id: String) -> void:
	current_weapon = GameState.get_weapon(weapon_id)
	_update_weapon_sprite()
	
	if mags.has(weapon_id): # If the weapon was used earlier, bring back whatever was left
		mag = mags[weapon_id]
	else: # If first time the weapon is used, load a full mag from reserves
		mag = GameState.take_ammo(current_weapon.ammo_type, current_weapon.magazine_size)
	
	reloading = false
	cooldown = 0.0
	_emit_ammo()

# Fires one bullet if allowed, called every frame while the shoot button is held
func shoot() -> void:
	# Do not shoot if reloading, swapping, or still getting through fire delay (cooldown)
	if reloading or swapping or cooldown > 0.0:
		return
	# If mag is empty, reload automatically (Might remove)
	if mag <= 0:
		reload()
		return
	
	mag -= 1
	cooldown = (1.0 / current_weapon.fire_rate) * Powerups.action_time_multiplier() # If fire rate = 3 -> 0.33 seconds before shots
	
	# Create a bullet and copy the weapon's stats onto it
	var p := PROJECTILE.instantiate()
	p.direction = aim_direction
	p.speed = current_weapon.projectile_speed
	p.damage = current_weapon.damage
	p.max_range = current_weapon.max_range
	get_tree().current_scene.add_child(p)
	p.global_position = muzzle.global_position
	_emit_ammo()

# Starts reload action. After the reload_time passes, the mag is filled to max capacity from the reserves
func reload() -> void:
	# Ignore if currently reloading, swapping, or mag is already full
	if reloading or swapping or mag >= current_weapon.magazine_size:
		return
	# Nothing left in reserve
	if GameState.get_ammo(current_weapon.ammo_type) <= 0:
		return
	
	reloading = true
	_set_status("Reloading...")
	var reloading_weapon := current_weapon
	await get_tree().create_timer(current_weapon.reload_time * Powerups.action_time_multiplier()).timeout
	
	# If a swap occurs while reloading, the reload is canceled
	if current_weapon != reloading_weapon:
		return
	
	print("Reload") #DEBUG PURPOSES
	
	# Only take what's needed from reserves to fill the mag to max capacity
	mag += GameState.take_ammo(current_weapon.ammo_type, current_weapon.magazine_size - mag)
	reloading = false
	_set_status("")
	_emit_ammo()
	
# DEBUG PURPOSE
func _emit_ammo() -> void:
	var reserve := GameState.get_ammo(current_weapon.ammo_type)
	ammo_changed.emit(mag, reserve)
#	print(current_weapon.display_name, ": ", mag, " / ", reserve) #THIS CAUSES LAG ONLY USE WHEN DEBUGGING
	
