extends CharacterBody2D

# Emitted when ammo changes. Used to show ammo later
signal ammo_changed(mag: int, reserve: int)

# Loaded once on startup
const PROJECTILE := preload("res://projectile.tscn")

const SPEED = 300.0	# Movement speed of player
const SWAP_TIME = 2	# Seconds it takes for player to swap from one weapon to another

@onready var muzzle: Marker2D = $Muzzle

var current_weapon: WeaponData			# The weapon that the player is currently holding
var mag: int = 0						# Bullets left in the current weapon's magazine
var cooldown: float = 0.0				# Seconds until the next shot is allowed
var reloading: bool = false				# State is True when reloading
var swapping: bool = false				# State is True when swapping weapons

# Rounds left in each weapon's mag: weapon_id -> int
var mags: Dictionary = {}

func _ready() -> void:
	# Start the game with weapon equipped in GameState (pistol currently)
	equip(GameState.equipped_weapon)
	add_to_group("player")

# Runs when the player exits hunting_game.tscn
func _exit_tree() -> void:
	if current_weapon:
		mags[current_weapon.id] = mag # Save the weapon in hand
	for weapon_id in mags:
		var w := GameState.get_weapon(weapon_id)
		if w:
			GameState.add_ammo(w.ammo_type, mags[weapon_id])
	return

# Handles player movement for moving around the map
func _physics_process(delta: float) -> void:
	# Movement
	var direction := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = direction * SPEED
	move_and_slide()
	
	# Rotates the image of the player and follows the mouse position (Used for aiming currently)
	look_at(get_global_mouse_position())
	
	# Count the cooldown to 0 then player can shoot
	cooldown = maxf(cooldown - delta, 0.0)
	if Input.is_action_pressed("shoot"):
		shoot()
		
func _unhandled_input(event: InputEvent) -> void:
	# If player presses "R" key, they reload
	if event.is_action_pressed("reload"):
		reload()
		
	#TEMP weapon switching for testing; remove once loadout is implemented
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_1: _try_swap("pistol")
			KEY_2: _try_swap("sniper")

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
	
	# Wait for swap delay
	await get_tree().create_timer(SWAP_TIME).timeout
	
	GameState.equip_weapon(weapon_id)	# Change the current weapon equiped in Game State
	equip(weapon_id)					# Put in the player's control
	swapping = false

# Equip a new weapon. Used at start of a hunt and at the end of a swap
func equip(weapon_id: String) -> void:
	current_weapon = GameState.get_weapon(weapon_id)
	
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
	cooldown = 1.0 / current_weapon.fire_rate # If fire rate = 3 -> 0.33 seconds before shots
	
	# Create a bullet and copy the weapon's stats onto it
	var p := PROJECTILE.instantiate()
	p.direction = Vector2.RIGHT.rotated(rotation)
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
	var reloading_weapon := current_weapon
	await get_tree().create_timer(current_weapon.reload_time).timeout
	
	# If a swap occurs while reloading, the reload is canceled
	if current_weapon != reloading_weapon:
		return
	
	print("Reload") #DEBUG PURPOSES
	
	# Only take what's needed from reserves to fill the mag to max capacity
	mag += GameState.take_ammo(current_weapon.ammo_type, current_weapon.magazine_size - mag)
	reloading = false
	_emit_ammo()
	
# DEBUG PURPOSE
func _emit_ammo() -> void:
	var reserve := GameState.get_ammo(current_weapon.ammo_type)
	ammo_changed.emit(mag, reserve)
	print(current_weapon.display_name, ": ", mag, " / ", reserve) #THIS CAUSES LAG ONLY USE WHEN DEBUGGING
	
