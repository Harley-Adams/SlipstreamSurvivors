extends Node3D

## GunnerAI - Autonomous turret that targets and shoots nearest enemies (3D).
## Rotates around Y axis to aim at enemies on the XZ plane.

@export_group("Targeting")
@export var gunner_range: float = 300.0
@export var turret_rotation_speed: float = 5.0
@export var accuracy_threshold: float = 0.15

@export_group("Firing")
@export var shoot_interval: float = 0.3
@export var bullet_speed: float = 800.0
@export var bullet_damage: float = 10.0
@export var bullet_count: int = 1
@export var spread_angle: float = 0.08

var current_target: Node3D = null
var _shoot_timer: float = 0.0

@onready var turret_mesh: MeshInstance3D = $TurretMesh
@onready var muzzle: Marker3D = $TurretMesh/Muzzle
@onready var detection_area: Area3D = $DetectionArea

var bullet_scene: PackedScene = preload("res://scenes/projectiles/bullet.tscn")


func _ready() -> void:
	_update_detection_radius()


func _process(delta: float) -> void:
	if not GameManager.is_running:
		return
	_apply_upgrades()
	_find_target()
	_rotate_turret(delta)
	_handle_shooting(delta)


func _apply_upgrades() -> void:
	var range_bonus: float = UpgradeManager.get_stat_bonus("gunner_range")
	var effective_range: float = gunner_range + range_bonus
	var detection_collision: CollisionShape3D = detection_area.get_node("CollisionShape3D") as CollisionShape3D
	if detection_collision and detection_collision.shape is SphereShape3D:
		(detection_collision.shape as SphereShape3D).radius = effective_range


func _update_detection_radius() -> void:
	var detection_collision: CollisionShape3D = detection_area.get_node("CollisionShape3D") as CollisionShape3D
	if detection_collision and detection_collision.shape is SphereShape3D:
		(detection_collision.shape as SphereShape3D).radius = gunner_range


func _find_target() -> void:
	var bodies: Array[Node3D] = detection_area.get_overlapping_bodies()
	var nearest_dist: float = INF
	current_target = null

	for body in bodies:
		if body.is_in_group("enemies") and body.has_method("is_alive") and body.is_alive():
			var dist: float = global_position.distance_to(body.global_position)
			if dist < nearest_dist:
				nearest_dist = dist
				current_target = body


func _rotate_turret(delta: float) -> void:
	if current_target and is_instance_valid(current_target):
		# Get direction to target on XZ plane
		var to_target: Vector3 = current_target.global_position - global_position
		to_target.y = 0
		if to_target.length() < 0.1:
			return

		# Calculate target Y rotation (angle on XZ plane)
		var target_angle: float = atan2(-to_target.x, -to_target.z)
		# Convert to local rotation relative to parent vehicle
		var parent_node: Node3D = get_parent() as Node3D
		var local_target: float = target_angle - parent_node.global_rotation.y
		turret_mesh.rotation.y = lerp_angle(turret_mesh.rotation.y, local_target, turret_rotation_speed * delta)
	else:
		turret_mesh.rotation.y = lerp_angle(turret_mesh.rotation.y, 0.0, turret_rotation_speed * 0.5 * delta)


func _handle_shooting(delta: float) -> void:
	_shoot_timer -= delta
	if _shoot_timer > 0:
		return
	if not current_target or not is_instance_valid(current_target):
		return

	# Check aim accuracy
	var to_target: Vector3 = current_target.global_position - global_position
	to_target.y = 0
	if to_target.length() < 0.1:
		return
	var target_angle: float = atan2(-to_target.x, -to_target.z)
	var parent_node: Node3D = get_parent() as Node3D
	var local_target: float = target_angle - parent_node.global_rotation.y
	var angle_diff: float = abs(angle_difference(turret_mesh.rotation.y, local_target))

	if angle_diff > accuracy_threshold:
		return

	_fire()
	var effective_interval: float = shoot_interval + UpgradeManager.get_stat_bonus("shoot_interval")
	effective_interval = max(effective_interval, 0.05)
	_shoot_timer = effective_interval


func _fire() -> void:
	SFXManager.play_overlap("shoot", -14.0)
	var effective_damage: float = bullet_damage + UpgradeManager.get_stat_bonus("bullet_damage")
	var effective_count: int = bullet_count + int(UpgradeManager.get_stat_bonus("bullet_count"))

	# Fire direction: turret's forward in world space
	var base_direction: Vector3 = -turret_mesh.global_transform.basis.z
	base_direction.y = 0
	base_direction = base_direction.normalized()

	var projectiles_container: Node = get_tree().get_first_node_in_group("projectiles_container")
	if not projectiles_container:
		return

	for i in range(effective_count):
		var bullet: Node = bullet_scene.instantiate()
		bullet.global_position = muzzle.global_position

		var offset_angle: float = 0.0
		if effective_count > 1:
			offset_angle = (i - (effective_count - 1) / 2.0) * spread_angle

		var direction: Vector3 = base_direction.rotated(Vector3.UP, offset_angle)
		bullet.setup(direction, bullet_speed, effective_damage)
		projectiles_container.add_child(bullet)
