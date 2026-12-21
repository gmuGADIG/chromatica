extends Area2D
class_name PlayerHitbox

@export var player : Player

@export var health_component : HealthComponent
@export var invuln_component : InvulnComponent
@export var paintguard_component : PaintGuardComponent

@onready var hit_particles : GPUParticles2D = $GPUParticles2D

signal player_hit(knockback: Vector2)

# Handles the player taking damage
func hit(damage_info : DamageInfo) -> void:
	if not can_take_damage():
		return
	if health_component.hp <= 0:
		return
	if player.in_state([player.State.SLAM]): return
	health_component.hurt(damage_info.damage)
	invuln_component.activate()
	
	# Time effect for damage
	hitstop(0.2) # Change the value in change time for hitstop
	
	# Set particle emitter to come from where damage was
	hit_particles.rotation = (-1 * damage_info.knockback_direction.normalized()).angle()
	# Particle effect for damage
	hit_particles.restart()
	
	player_hit.emit(damage_info.knockback_direction * damage_info.knockback_force)

func can_take_damage() -> bool:
	if invuln_component.is_invuln():
		return false
	##TODO: connect to parry code
	if paintguard_component.is_parrying():
		invuln_component.activate(paintguard_component.granted_invuln_time)
		return false
	return true

# Hitstop Implementation: Creates a timer for the game to implement hitstop
func hitstop(seconds : float) -> void:
	Engine.time_scale = 0.0
	await get_tree().create_timer(seconds, true, false, true).timeout
	Engine.time_scale = 1.0
