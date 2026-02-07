extends CharacterBody2D

## EnemyBase - Base enemy that moves toward the player and damages on contact.
## Subclassed by specific enemy types or configured via exported vars.

enum EnemyType {SHAMBLER, RUNNER, TANK, SPITTER, SWARM}

@export var enemy_type: EnemyType = EnemyType.SHAMBLER
@export var move_speed: float = 80.0
@export var max_hp: float = 20.0
@export var contact_damage: float = 10.0
@export var xp_value: int = 3
@export var enemy_color: Color = Color(0.9, 0.2, 0.2, 1)

var hp: float = 0.0
var _target: Node2D = null
var _knockback_velocity: Vector2 = Vector2.ZERO

# Spitter-specific
var _shoot_timer: float = 0.0
@export var shoot_interval: float = 2.0
@export var preferred_distance: float = 250.0
@export var bullet_speed: float = 300.0
@export var bullet_damage: float = 8.0

var _gem_scene: PackedScene = preload("res://scenes/pickups/xp_gem.tscn")


func _ready() -> void:
	hp = max_hp
	add_to_group("enemies")
	_target = get_tree().get_first_node_in_group("player_vehicle")

	# Set sprite color
	var sprite_node: Polygon2D = get_node_or_null("Sprite") as Polygon2D
	if sprite_node:
		sprite_node.color = enemy_color


func _physics_process(delta: float) -> void:
	if not GameManager.is_running:
		return
	if not _target or not is_instance_valid(_target):
		_target = get_tree().get_first_node_in_group("player_vehicle")
		if not _target:
			return

	# Apply and decay knockback
	if _knockback_velocity.length() > 5.0:
		_knockback_velocity = _knockback_velocity.lerp(Vector2.ZERO, 5.0 * delta)

	match enemy_type:
		EnemyType.SHAMBLER, EnemyType.RUNNER, EnemyType.TANK, EnemyType.SWARM:
			_move_toward_player(delta)
		EnemyType.SPITTER:
			_spitter_behavior(delta)

	# Face movement direction
	if velocity.length() > 5.0:
		rotation = velocity.angle() + PI / 2.0


func _move_toward_player(_delta: float) -> void:
	var direction: Vector2 = (_target.global_position - global_position).normalized()
	velocity = direction * move_speed + _knockback_velocity
	move_and_slide()


func _spitter_behavior(delta: float) -> void:
	var to_player: Vector2 = _target.global_position - global_position
	var dist: float = to_player.length()
	var direction: Vector2 = to_player.normalized()

	# Move toward player but try to maintain preferred distance
	if dist > preferred_distance + 30.0:
		velocity = direction * move_speed + _knockback_velocity
	elif dist < preferred_distance - 30.0:
		velocity = - direction * move_speed * 0.6 + _knockback_velocity
	else:
		# Strafe slightly
		var strafe: Vector2 = direction.rotated(PI / 2.0) * move_speed * 0.3
		velocity = strafe + _knockback_velocity

	move_and_slide()

	# Shooting
	_shoot_timer -= delta
	if _shoot_timer <= 0.0 and dist < preferred_distance + 100.0:
		_shoot_at_player(direction)
		_shoot_timer = shoot_interval


func _shoot_at_player(direction: Vector2) -> void:
	var projectiles_container: Node = get_tree().get_first_node_in_group("projectiles_container")
	if not projectiles_container:
		return

	var bullet_scene: PackedScene = preload("res://scenes/projectiles/enemy_bullet.tscn")
	var bullet: Node = bullet_scene.instantiate()
	bullet.global_position = global_position + direction * 20.0
	bullet.setup(direction, bullet_speed, bullet_damage)
	projectiles_container.add_child(bullet)


func take_damage(amount: float) -> void:
	hp -= amount
	_flash_damage()

	# Floating damage number
	VFXManager.spawn_damage_number(amount, global_position, Color(1.0, 0.9, 0.3))

	if hp <= 0:
		die()
	else:
		# Small knockback away from bullet direction
		if _target and is_instance_valid(_target):
			var away: Vector2 = (global_position - _target.global_position).normalized()
			_knockback_velocity += away * 60.0


func _flash_damage() -> void:
	modulate = Color(10, 10, 10, 1)
	scale = Vector2(1.2, 0.8) # Squash on hit
	var tween: Tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(self , "modulate", Color.WHITE, 0.12)
	tween.tween_property(self , "scale", Vector2(1.0, 1.0), 0.15).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_ELASTIC)


func die() -> void:
	# Death explosion particles
	var size_mult: float = 1.0
	if enemy_type == EnemyType.TANK:
		size_mult = 1.8
	elif enemy_type == EnemyType.SWARM:
		size_mult = 0.5
	VFXManager.spawn_death_effect(global_position, enemy_color, size_mult)
	VFXManager.screen_shake(0.15 * size_mult)

	GameManager.register_kill(global_position, xp_value)
	# Spawn XP gem(s)
	var gem_count: int = 1
	var gem_xp: int = xp_value
	if xp_value >= 10:
		gem_count = 2
		gem_xp = xp_value / 2
	if xp_value >= 25:
		gem_count = 3
		gem_xp = xp_value / 3

	var pickups_container: Node = get_tree().get_first_node_in_group("pickups_container")
	if pickups_container:
		for i in range(gem_count):
			var gem: Node = _gem_scene.instantiate()
			var scatter: Vector2 = Vector2(randf_range(-15, 15), randf_range(-15, 15))
			gem.global_position = global_position + scatter
			gem.xp_value = gem_xp
			# Color gems based on value
			if gem_xp >= 8:
				gem.gem_color = Color(1.0, 0.85, 0.1) # Gold
			elif gem_xp >= 4:
				gem.gem_color = Color(0.3, 1.0, 0.4) # Green
			# else default cyan
			pickups_container.add_child(gem)
	queue_free()


func is_alive() -> bool:
	return hp > 0


func get_contact_damage() -> float:
	return contact_damage
