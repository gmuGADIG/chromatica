extends Node
class_name PlayerMovement
## Player reference and Input Reference
@export var player: Player

# Player Movmement variables
@export_group("Horizontal Movement")

## Rate player accelerates
@export var acceleration : float = 10000.0
##Rate player slows down when no left/right key is pressed
@export var deceleration : float = 4000.0
## Max Player Speed
@export var maxVelocity : float = 1000.0
## How fast player decreases when over max speed
@export var dampening : float = 11000.0



@export_group("Jump")

##The impulse applied to the p	layer when they jump

@export var jump_velocity : float = 2430.0
##The vertical & horizontal impulse applied to the player when they walljump
##(NOTE: Make sure these values remains positive, or else the player will jump into the wall, 
##aka not have any horizontal velocity!)
@export var walljump_velocity : Vector2 = Vector2(1500,2000)

##If the player lets go of jump while still ascending, their vertical velocity will be multiplied by this number
##to give them better control over the player's jump.
@export_range(0.0,1.0) var early_jump_release_multiplier : float = 0.55

##Time (in seconds) early the player can buffer a jump
@export var jump_buffer_time: float = 0.1

## Time (seconds) that the player can jump after
## falling off a platform.
@export var coyote_jump_time : float = 0.1

## Time (seconds) that the player can jump after
## not being against a wall
@export var coyote_walljump_time : float = 0.1

@export_group("Gravity")
##The default vertical acceleration of the player, in px/sec
@export var gravity : float = 4000.0
## How fast the player will descend from gravity
@export_range(0.0,3.0) var descending_gravity_multiplier : float = 1.2
## Max Player fall Speed
@export var max_falling_velocity : float = 3000.0
## How fast a player decreases there falling velocity when over max speed
@export var fall_dampening: float = 11000.0

var can_early_jump_release : bool = false
var coyote_jump_eligible : bool = false
var coyote_walljump_eligible : bool = false;

var last_horizontal_direction : float = 1.0

@onready var coyote_jump_timer : Timer = $CoyoteJumpTimer
@onready var jump_buffer_timer : Timer = $JumpBuffer
@onready var coyote_walljump_timer : Timer = $CoyoteWalljumpTimer

func _input(event: InputEvent) -> void:

	if not player.in_state([ Player.State.NONE, Player.State.BRUSH_SWING, Player.State.DEAD]):
		return

	##Jump Inputs
	if Dialogue.is_playing():
		return
	
	if event.is_action_pressed("jump"):
		##Try normal jump
		var jumped : bool = jump()
		if jumped:
			return
		
		##Try Walljump
		var walljumped : bool = walljump()
		if walljumped:
			return
			
		jump_buffer_timer.start(jump_buffer_time)
	elif event.is_action_released("jump"):
		early_release()

	

func _physics_process(delta: float) -> void:
	var lock_input : bool = (
			not player.in_state([
					Player.State.NONE,
					Player.State.BRUSH_SWING
			])
			or Dialogue.is_playing()
	)
	print(lock_input)
	if not player.is_on_floor():
		apply_gravity(delta)
	
	
	var input_value := Input.get_axis("move_left", "move_right")
	var actual_movement: float = 0. if lock_input else input_value
	
	walk(actual_movement, delta)

	##Jump Buffering
	if not jump_buffer_timer.is_stopped() and can_jump() and not lock_input:
		jump()
		jump_buffer_timer.stop()
	
	##Walljump Buffering
	if not jump_buffer_timer.is_stopped() and can_walljump() and not lock_input:
		walljump()
		jump_buffer_timer.stop()
	
	##Start Coyote Time
	if coyote_jump_conditions_met() and not lock_input:
		coyote_jump_eligible = false
		coyote_jump_timer.start(coyote_jump_time)
		
	if coyote_walljump_conditions_met() and not lock_input:
		coyote_walljump_eligible = false;
		coyote_walljump_timer.start(coyote_walljump_time)
	
	if player.in_state([
			Player.State.NONE,
			Player.State.BRUSH_SWING,
			Player.State.HEALING,
			Player.State.DAMAGED,
			Player.State.DEAD
	]):
		player.move_and_slide()
	
	if player.is_on_floor() and not lock_input:
		coyote_jump_eligible = true
		
	if player.is_on_wall_only() and not lock_input:
		coyote_walljump_eligible = true

func air_check_passes() -> bool:
	return not player.is_on_floor() and not player.is_on_wall()

func coyote_jump_conditions_met() -> bool:
	var coyote_valid : bool = coyote_jump_eligible and coyote_jump_timer.is_stopped()
	return air_check_passes() and coyote_valid
	
func coyote_walljump_conditions_met() -> bool:
	var coyote_valid : bool = coyote_walljump_eligible and coyote_walljump_timer.is_stopped()
	return air_check_passes() and coyote_valid
	

##----------------------------------------------------------------------
##					HORIZONTAL PLAYER MOVEMENT
##-----------------------------------------------------------------------

# Called every frame. 'delta' is the elapsed time since the previous frame.
func walk(direction: float, delta : float) -> void:
	var velocity : Vector2 = player.velocity
	if direction:
		last_horizontal_direction = direction
		# Right
		if direction > 0:
			velocity.x += direction * (acceleration * delta)
			if velocity.x > maxVelocity:
				velocity.x = move_toward(velocity.x, maxVelocity, delta * dampening)
		# Left 
		elif direction < 0:
			velocity.x += direction * (acceleration * delta)
			if velocity.x < (maxVelocity * -1):
				velocity.x = move_toward(velocity.x, maxVelocity * -1, delta * dampening)
	# No Input
	else:
			velocity.x = move_toward(velocity.x, 0, delta * deceleration)

	#Done so the velocity is properly updated
	player.velocity = velocity

##----------------------------------------------------------------------
##					VERTICAL PLAYER MOVEMENT
##-----------------------------------------------------------------------

func apply_gravity(delta : float) -> void:
	if player.velocity.y < -1.0:
		player.velocity.y += gravity * delta
	else :
		player.velocity.y += gravity * descending_gravity_multiplier * delta
	
	## when a player is elegable slows them down from falling to fast
	if player.velocity.y > max_falling_velocity:
		player.velocity.y = move_toward(player.velocity.y, max_falling_velocity, delta * fall_dampening)

func can_jump() -> bool:
	return player.is_on_floor() or not coyote_jump_timer.is_stopped()

func can_walljump() -> bool:
	return not player.is_on_floor() and (player.is_on_wall() or not coyote_walljump_timer.is_stopped())

# Handle jump.	
func jump() -> bool:
	if not can_jump():
		return false
	player.velocity.y = - jump_velocity
	can_early_jump_release = true
	coyote_jump_eligible = false
	coyote_jump_timer.stop()
	jump_buffer_timer.stop()
	return true

# Handle walljump.	
func walljump() -> bool:
	if not can_walljump():
		return false

	player.velocity.y = - walljump_velocity.y
	player.velocity.x = - walljump_velocity.x * last_horizontal_direction #multiply by last horizontal direction to jump away from wall
	can_early_jump_release = true
	coyote_walljump_timer.stop()
	return true

func early_release() -> void:
	if can_early_jump_release and player.velocity.y < 0:
		player.velocity.y *= early_jump_release_multiplier
		can_early_jump_release = false
	
func _on_player_hitbox_player_hit(knockback: Vector2) -> void:
	
		
	print("damaged")
	player.velocity.x = knockback.x
	player.velocity.y = -1200
	
	if player.state == Player.State.DEAD:
		return
	
	player.state = Player.State.DAMAGED
	await get_tree().create_timer(0.5).timeout
	print("undamaged")
	player.state = Player.State.NONE
