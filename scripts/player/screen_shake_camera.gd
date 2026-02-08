extends Camera3D

## ScreenShakeCamera - Orthographic 3D camera with look-ahead and screen shake.
## Follows the vehicle from a fixed isometric angle. top_level = true so it
## doesn't inherit vehicle rotation.

@export_group("View")
@export var camera_angle_deg: float = 55.0
@export var camera_height: float = 800.0
@export var ortho_size: float = 600.0

@export_group("Look Ahead")
@export var look_ahead_distance: float = 120.0
@export var look_ahead_speed: float = 3.0
@export var drift_influence: float = 0.35
@export var min_lead: float = 50.0

@export_group("Shake")
@export var decay_rate: float = 5.0
@export var max_shake: float = 8.0

var _trauma: float = 0.0
var _shake_seed: float = 0.0
var _look_ahead: Vector3 = Vector3.ZERO


func _ready() -> void:
	add_to_group("screen_shake")
	_shake_seed = randf() * 1000.0
	top_level = true

	# Set up orthographic projection
	projection = Camera3D.PROJECTION_ORTHOGONAL
	size = ortho_size
	near = 0.05
	far = 5000.0

	# Set fixed rotation (looking down at the angle)
	rotation_degrees = Vector3(-camera_angle_deg, 0.0, 0.0)


func _process(delta: float) -> void:
	var vehicle: CharacterBody3D = get_parent() as CharacterBody3D
	if not vehicle:
		return

	# Calculate look-ahead target
	var target_lead: Vector3 = _calculate_look_ahead(vehicle)
	_look_ahead = _look_ahead.lerp(target_lead, look_ahead_speed * delta)

	# Base position: follow vehicle + look-ahead, offset above and behind
	var target_ground: Vector3 = vehicle.global_position + _look_ahead
	target_ground.y = 0

	# Position camera above and behind the target (along the camera's view direction)
	var angle_rad: float = deg_to_rad(camera_angle_deg)
	var cam_offset: Vector3 = Vector3(0, camera_height, camera_height / tan(angle_rad))
	global_position = target_ground + cam_offset

	# Apply shake
	if _trauma > 0:
		_trauma = max(_trauma - decay_rate * delta, 0.0)
		var intensity: float = _trauma * _trauma
		_shake_seed += 1.0
		var sx: float = max_shake * intensity * _noise(_shake_seed)
		var sz: float = max_shake * intensity * _noise(_shake_seed + 100.0)
		global_position += Vector3(sx, 0, sz)

	# Keep fixed rotation (don't look_at — orthographic doesn't need it)
	rotation_degrees = Vector3(-camera_angle_deg, 0.0, 0.0)


func _calculate_look_ahead(vehicle: CharacterBody3D) -> Vector3:
	var forward: Vector3 = -vehicle.transform.basis.z
	forward.y = 0
	if forward.length() > 0.01:
		forward = forward.normalized()
	else:
		forward = Vector3(0, 0, -1)

	var speed: float = vehicle.velocity.length()
	var speed_factor: float = clamp(speed / 300.0, 0.0, 1.0)

	# Blend facing direction with velocity direction for drift feel
	var vel_dir: Vector3 = forward
	if speed > 20.0:
		vel_dir = vehicle.velocity.normalized()
		vel_dir.y = 0
		if vel_dir.length() > 0.01:
			vel_dir = vel_dir.normalized()
		else:
			vel_dir = forward

	var look_dir: Vector3 = forward.lerp(vel_dir, drift_influence).normalized()
	var lead_amount: float = min_lead + (look_ahead_distance - min_lead) * speed_factor
	return look_dir * lead_amount


func shake(amount: float = 0.3) -> void:
	_trauma = min(_trauma + amount, 1.0)


func _noise(seed_val: float) -> float:
	return sin(seed_val * 127.1 + 311.7) * 2.0 - 1.0
