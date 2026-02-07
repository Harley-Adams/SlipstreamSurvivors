extends CharacterBody2D

## EnemyBase - Base enemy that moves toward the player and damages on contact.

@export var move_speed: float = 80.0
@export var max_hp: float = 20.0
@export var contact_damage: float = 10.0
@export var xp_value: int = 3

var hp: float = 0.0
var _target: Node2D = null


func _ready() -> void:
	hp = max_hp
	add_to_group("enemies")
	# Find the player vehicle
	_target = get_tree().get_first_node_in_group("player_vehicle")


func _physics_process(delta: float) -> void:
	if not GameManager.is_running:
		return
	if not _target or not is_instance_valid(_target):
		_target = get_tree().get_first_node_in_group("player_vehicle")
		if not _target:
			return

	# Move toward player
	var direction: Vector2 = (_target.global_position - global_position).normalized()
	velocity = direction * move_speed
	move_and_slide()

	# Face movement direction
	rotation = direction.angle() + PI / 2.0


func take_damage(amount: float) -> void:
	hp -= amount
	# Flash white briefly
	_flash_damage()
	if hp <= 0:
		die()


func _flash_damage() -> void:
	modulate = Color(10, 10, 10, 1)  # Bright flash
	var tween: Tween = create_tween()
	tween.tween_property(self, "modulate", Color.WHITE, 0.1)


func die() -> void:
	GameManager.register_kill(global_position, xp_value)
	# Spawn XP gem
	var gem_scene: PackedScene = preload("res://scenes/pickups/xp_gem.tscn")
	var gem: Node = gem_scene.instantiate()
	gem.global_position = global_position
	gem.xp_value = xp_value
	var pickups_container: Node = get_tree().get_first_node_in_group("pickups_container")
	if pickups_container:
		pickups_container.add_child(gem)
	queue_free()


func is_alive() -> bool:
	return hp > 0


func get_contact_damage() -> float:
	return contact_damage
