extends Node2D

## GunnerAI - Autonomous turret that targets and shoots nearest enemies.

@export_group("Targeting")
@export var gunner_range: float = 300.0
@export var turret_rotation_speed: float = 5.0
@export var accuracy_threshold: float = 0.15  # radians

@export_group("Firing")
@export var shoot_interval: float = 0.3
@export var bullet_speed: float = 800.0
@export var bullet_damage: float = 10.0
@export var bullet_count: int = 1
@export var spread_angle: float = 0.08  # radians per extra bullet

# --- Runtime ---
var current_target: Node2D = null
var _shoot_timer: float = 0.0

# --- Node references ---
@onready var turret_sprite: Polygon2D = $TurretSprite
@onready var muzzle: Marker2D = $TurretSprite/Muzzle
@onready var detection_area: Area2D = $DetectionArea

# Preloaded bullet scene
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
	# Apply stat bonuses from upgrades each frame (cheap lookups)
	var range_bonus: float = UpgradeManager.get_stat_bonus("gunner_range")
	var effective_range: float = gunner_range + range_bonus
	var detection_collision: CollisionShape2D = detection_area.get_node("CollisionShape2D") as CollisionShape2D
	if detection_collision and detection_collision.shape is CircleShape2D:
		(detection_collision.shape as CircleShape2D).radius = effective_range


func _update_detection_radius() -> void:
	var detection_collision: CollisionShape2D = detection_area.get_node("CollisionShape2D") as CollisionShape2D
	if detection_collision and detection_collision.shape is CircleShape2D:
		(detection_collision.shape as CircleShape2D).radius = gunner_range


func _find_target() -> void:
	var bodies := detection_area.get_overlapping_bodies()
	var nearest_dist := INF
	current_target = null

	for body in bodies:
		if body.is_in_group("enemies") and body.has_method("is_alive") and body.is_alive():
			var dist := global_position.distance_to(body.global_position)
			if dist < nearest_dist:
				nearest_dist = dist
				current_target = body


func _rotate_turret(delta: float) -> void:
	if current_target and is_instance_valid(current_target):
		var target_angle: float = global_position.angle_to_point(current_target.global_position) - PI / 2.0
		# Convert to local rotation relative to parent vehicle
		var parent_node: Node2D = get_parent() as Node2D
		var local_target: float = target_angle - parent_node.global_rotation
		turret_sprite.rotation = lerp_angle(turret_sprite.rotation, local_target, turret_rotation_speed * delta)
	else:
		# Return to forward when no target
		turret_sprite.rotation = lerp_angle(turret_sprite.rotation, 0.0, turret_rotation_speed * 0.5 * delta)


func _handle_shooting(delta: float) -> void:
	_shoot_timer -= delta
	if _shoot_timer > 0:
		return

	if not current_target or not is_instance_valid(current_target):
		return

	# Check if turret is aimed close enough
	var target_angle: float = global_position.angle_to_point(current_target.global_position) - PI / 2.0
	var parent_node: Node2D = get_parent() as Node2D
	var local_target: float = target_angle - parent_node.global_rotation
	var angle_diff: float = abs(angle_difference(turret_sprite.rotation, local_target))

	if angle_diff > accuracy_threshold:
		return

	_fire()

	var effective_interval: float = shoot_interval + UpgradeManager.get_stat_bonus("shoot_interval")
	effective_interval = max(effective_interval, 0.05)  # Floor to prevent insane fire rate
	_shoot_timer = effective_interval


func _fire() -> void:
	SFXManager.play_overlap("shoot", -14.0)
	var effective_damage: float = bullet_damage + UpgradeManager.get_stat_bonus("bullet_damage")
	var effective_count: int = bullet_count + int(UpgradeManager.get_stat_bonus("bullet_count"))

	var parent_node: Node2D = get_parent() as Node2D
	var base_direction: Vector2 = Vector2.UP.rotated(turret_sprite.global_rotation + parent_node.global_rotation)

	# Get the projectiles container in the game scene
	var projectiles_container: Node = get_tree().get_first_node_in_group("projectiles_container")
	if not projectiles_container:
		return

	for i in range(effective_count):
		var bullet: Node = bullet_scene.instantiate()
		bullet.global_position = muzzle.global_position

		# Spread bullets evenly if multi-shot
		var offset_angle := 0.0
		if effective_count > 1:
			offset_angle = (i - (effective_count - 1) / 2.0) * spread_angle

		var direction: Vector2 = base_direction.rotated(offset_angle)
		bullet.setup(direction, bullet_speed, effective_damage)
		projectiles_container.add_child(bullet)
