extends CharacterBody3D

## VehicleController - Arcade car physics with Super Skidmarks-style drift (3D).
## Movement on the XZ ground plane, Y is always 0.

@export var player_id: int = 0

@export_group("Movement")
@export var max_speed: float = 400.0
@export var acceleration: float = 600.0
@export var brake_force: float = 800.0
@export var friction: float = 200.0
@export var turn_speed: float = 3.0
@export var drift_factor: float = 0.15

@export_group("Combat")
@export var max_hp: float = 100.0
@export var contact_damage_cooldown: float = 0.5

@export_group("Pickup")
@export var base_magnet_radius: float = 80.0

var current_speed: float = 0.0
var _damage_cooldown_timer: float = 0.0

@onready var body_mesh: MeshInstance3D = $BodyMesh
@onready var collision_shape: CollisionShape3D = $CollisionShape3D
@onready var hitbox_area: Area3D = $HitboxArea
@onready var pickup_area: Area3D = $PickupArea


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
	var throttle: float = Input.get_action_strength("accelerate")
	var brake: float = Input.get_action_strength("brake")
	var steer: float = Input.get_action_strength("steer_right") - Input.get_action_strength("steer_left")

	# Steering — rotate around Y axis
	if abs(current_speed) > 10.0:
		var effective_turn_speed: float = turn_speed + UpgradeManager.get_stat_bonus("turn_speed")
		var turn_amount: float = steer * effective_turn_speed * delta
		var speed_factor: float = clamp(current_speed / (max_speed * 0.5), 0.3, 1.0)
		rotation.y -= turn_amount * speed_factor  # negative = right in Godot 3D

	# Forward direction on XZ plane
	var forward: Vector3 = -transform.basis.z

	# Acceleration / braking
	var effective_max_speed: float = max_speed + UpgradeManager.get_stat_bonus("max_speed")

	if throttle > 0:
		current_speed += acceleration * throttle * delta
	elif brake > 0:
		current_speed -= brake_force * brake * delta
	else:
		current_speed = move_toward(current_speed, 0, friction * delta)

	current_speed = clamp(current_speed, -effective_max_speed * 0.3, effective_max_speed)

	# Drift: blend between current velocity and desired direction
	var desired_velocity: Vector3 = forward * current_speed
	if velocity.length() > 0:
		velocity = velocity.lerp(desired_velocity, 1.0 - drift_factor)
	else:
		velocity = desired_velocity

	# Stay on ground
	velocity.y = 0
	move_and_slide()
	# Clamp Y position to ground
	position.y = 0


func _handle_damage_cooldown(delta: float) -> void:
	if _damage_cooldown_timer > 0:
		_damage_cooldown_timer -= delta


func _update_magnet_radius() -> void:
	var radius: float = base_magnet_radius + UpgradeManager.get_stat_bonus("magnet_radius")
	var pickup_collision: CollisionShape3D = pickup_area.get_node("CollisionShape3D") as CollisionShape3D
	if pickup_collision and pickup_collision.shape is SphereShape3D:
		(pickup_collision.shape as SphereShape3D).radius = radius


func _on_enemy_contact(body: Node) -> void:
	if _damage_cooldown_timer > 0:
		return
	if body.has_method("get_contact_damage"):
		var damage: float = body.get_contact_damage()
		GameManager.take_damage(damage)
		SFXManager.play("player_hit", -6.0)
		VFXManager.screen_shake(0.4)
		VFXManager.spawn_damage_number(damage, global_position + Vector3(0, 15, 0), Color(1.0, 0.3, 0.3), true)
		# Red flash
		_flash_mesh(body_mesh, Color(2.0, 0.5, 0.5))
		_damage_cooldown_timer = contact_damage_cooldown
		# Knockback
		var knockback_dir: Vector3 = (global_position - body.global_position).normalized()
		knockback_dir.y = 0
		velocity += knockback_dir * 150.0


func _flash_mesh(mesh: MeshInstance3D, flash_color: Color) -> void:
	if not mesh:
		return
	var mat: StandardMaterial3D = mesh.get_active_material(0) as StandardMaterial3D
	if not mat:
		return
	var original_color: Color = mat.albedo_color
	mat.albedo_color = flash_color
	var tween: Tween = create_tween()
	tween.tween_property(mat, "albedo_color", original_color, 0.2)


func get_effective_stat(stat_name: String, base_value: float) -> float:
	return base_value + UpgradeManager.get_stat_bonus(stat_name)
