extends CharacterBody2D

## VehicleController - Arcade car physics with Super Skidmarks-style drift.
## Multiplayer-aware: reads from player_id input prefix (default 0 = single player).

@export var player_id: int = 0

# --- Tunable stats (base values, modified by upgrades) ---
@export_group("Movement")
@export var max_speed: float = 400.0
@export var acceleration: float = 600.0
@export var brake_force: float = 800.0
@export var friction: float = 200.0
@export var turn_speed: float = 3.0
@export var drift_factor: float = 0.15 # 0 = full grip, 1 = full ice

@export_group("Combat")
@export var max_hp: float = 100.0
@export var contact_damage_cooldown: float = 0.5

@export_group("Pickup")
@export var base_magnet_radius: float = 80.0

# --- Runtime state ---
var current_speed: float = 0.0
var forward_velocity: Vector2 = Vector2.ZERO
var _damage_cooldown_timer: float = 0.0

# --- Node references ---
@onready var gunner: Node2D = $Gunner
@onready var sprite: Polygon2D = $Sprite
@onready var collision_shape: CollisionShape2D = $CollisionShape
@onready var hitbox_area: Area2D = $HitboxArea
@onready var pickup_area: Area2D = $PickupArea


func _ready() -> void:
	GameManager.player_hp = max_hp
	GameManager.player_max_hp = max_hp
	_update_magnet_radius()

	hitbox_area.body_entered.connect(_on_enemy_contact)


func _physics_process(delta: float) -> void:
	if not GameManager.is_running:
		return

	_handle_damage_cooldown(delta)
	_handle_movement(delta)
	_update_magnet_radius()


func _handle_movement(delta: float) -> void:
	# Read input
	var throttle: float = Input.get_action_strength("accelerate")
	var brake: float = Input.get_action_strength("brake")
	var steer: float = Input.get_action_strength("steer_right") - Input.get_action_strength("steer_left")

	# Steering: only rotate when moving
	if abs(current_speed) > 10.0:
		var effective_turn_speed: float = turn_speed + UpgradeManager.get_stat_bonus("turn_speed")
		var turn_amount: float = steer * effective_turn_speed * delta
		# Reduce turning at very low speeds, increase slightly when fast
		var speed_factor: float = clamp(current_speed / (max_speed * 0.5), 0.3, 1.0)
		rotation += turn_amount * speed_factor

	# Forward direction
	var forward: Vector2 = Vector2.UP.rotated(rotation)

	# Acceleration / braking
	var effective_max_speed: float = max_speed + UpgradeManager.get_stat_bonus("max_speed")

	if throttle > 0:
		current_speed += acceleration * throttle * delta
	elif brake > 0:
		current_speed -= brake_force * brake * delta
	else:
		# Friction deceleration
		current_speed = move_toward(current_speed, 0, friction * delta)

	# Clamp speed
	current_speed = clamp(current_speed, -effective_max_speed * 0.3, effective_max_speed)

	# Calculate velocity with drift
	var desired_velocity: Vector2 = forward * current_speed

	# Drift: blend between current velocity direction and desired direction
	# drift_factor=0 → instant snap to forward (grippy)
	# drift_factor=1 → keep old lateral velocity (ice)
	if velocity.length() > 0:
		velocity = velocity.lerp(desired_velocity, 1.0 - drift_factor)
	else:
		velocity = desired_velocity

	move_and_slide()


func _handle_damage_cooldown(delta: float) -> void:
	if _damage_cooldown_timer > 0:
		_damage_cooldown_timer -= delta


func _update_magnet_radius() -> void:
	var radius: float = base_magnet_radius + UpgradeManager.get_stat_bonus("magnet_radius")
	var pickup_collision: CollisionShape2D = pickup_area.get_node("CollisionShape2D") as CollisionShape2D
	if pickup_collision and pickup_collision.shape is CircleShape2D:
		(pickup_collision.shape as CircleShape2D).radius = radius


func _on_enemy_contact(body: Node2D) -> void:
	if _damage_cooldown_timer > 0:
		return
	if body.has_method("get_contact_damage"):
		var damage: float = body.get_contact_damage()
		GameManager.take_damage(damage)
		SFXManager.play("player_hit", -6.0)
		VFXManager.screen_shake(0.4)
		VFXManager.spawn_damage_number(damage, global_position, Color(1.0, 0.3, 0.3), true)
		# Red flash on vehicle
		modulate = Color(2.0, 0.5, 0.5)
		var hit_tween: Tween = create_tween()
		hit_tween.tween_property(self , "modulate", Color.WHITE, 0.2)
		_damage_cooldown_timer = contact_damage_cooldown
		# Knockback: push vehicle away from enemy
		var knockback_dir: Vector2 = (global_position - body.global_position).normalized()
		velocity += knockback_dir * 150.0


func get_effective_stat(stat_name: String, base_value: float) -> float:
	return base_value + UpgradeManager.get_stat_bonus(stat_name)
