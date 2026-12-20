extends Node

# Physics controller for dice simulation

# Reference to the main game logic
var main_script: Main = get_tree().root.get_node("/scenes/main")

# Physics parameters
const IMPULSE_STRENGTH: float = 15.0
const FRICTION: float = 0.8
const BOUNCE: float = 0.3

# Initialize the physics controller
func _ready() -> void:
	# Find the main script reference
	main_script = get_tree().root.get_node("/scenes/main")

	# Connect signals for physics events
	connect("physics_process", Callable(self, "_on_physics_process"))

# Handle physics updates
func _on_physics_process(delta: float) -> void:
	# Apply physics to all dice
	for die in main_script.dice:
		_apply_physics(die, delta)

# Apply physics to a single die
func _apply_physics(die: Die, delta: float) -> void:
	# Apply gravity
	die.apply_gravity(delta)

	# Check for collisions
	if _check_collision(die):
		_handle_collision(die)

	# Check if die has settled
	if _is_settled(die):
		_settle_die(die)

# Check for collision with the environment
func _check_collision(die: Die) -> bool:
	# Simple collision check (can be expanded with proper physics detection)
	return die.is_on_floor()

# Handle collision response
func _handle_collision(die: Die) -> void:
	# Apply impulse to bounce the die
	var impulse = Vector3.ZERO
	impulse.y = IMPULSE_STRENGTH * randf()
	die.apply_impulse(impulse)

	# Adjust friction and bounce parameters
	die.set_friction(FRICTION)
	die.set_bounce(BOUNCE)

# Check if the die has settled
func _is_settled(die: Die) -> bool:
	# Check if the die has stopped moving
	return die.is_settled()

# Settle the die in its final position
func _settle_die(die: Die) -> void:
	# Freeze the die's movement
	die.freeze = true

	# Notify the main script that the die has settled
	main_script.on_die_settled(die)
