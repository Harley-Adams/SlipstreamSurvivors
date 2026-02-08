extends Node3D

## EnemySpawner - Spawns waves of enemies around the player in 3D.

@export var arena_size: float = 1500.0
@export var spawn_margin: float = 50.0
@export var base_spawn_interval: float = 1.5
@export var min_spawn_distance: float = 350.0
@export var max_spawn_distance: float = 600.0

var _spawn_timer: float = 0.0
var _wave_timer: float = 0.0
var _player: Node3D = null

var _enemy_scenes: Dictionary = {
	"shambler": preload("res://scenes/enemies/base_enemy.tscn"),
	"runner": preload("res://scenes/enemies/runner_enemy.tscn"),
	"tank": preload("res://scenes/enemies/tank_enemy.tscn"),
	"spitter": preload("res://scenes/enemies/spitter_enemy.tscn"),
	"swarm": preload("res://scenes/enemies/swarm_enemy.tscn"),
}


func _ready() -> void:
	_player = get_tree().get_first_node_in_group("player_vehicle")


func _process(delta: float) -> void:
	if not GameManager.is_running:
		return

	if not _player or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player_vehicle")
		if not _player:
			return

	_wave_timer += delta
	_spawn_timer -= delta

	if _spawn_timer <= 0:
		_spawn_wave()
		var interval: float = base_spawn_interval / GameManager.difficulty
		_spawn_timer = max(interval, 0.3)


func _spawn_wave() -> void:
	var enemies_container: Node = get_tree().get_first_node_in_group("enemies_container")
	if not enemies_container:
		return

	var current_enemy_count: int = get_tree().get_nodes_in_group("enemies").size()
	var max_enemies: int = 80 + int(GameManager.difficulty * 20)
	if current_enemy_count >= max_enemies:
		return

	var diff: float = GameManager.difficulty
	var count: int = int(2 + diff * 1.5)
	count = min(count, max_enemies - current_enemy_count)

	for _i in range(count):
		var spawn_pos: Vector3 = _get_spawn_position()
		var enemy_type: String = _pick_enemy_type(diff)
		var scene: PackedScene = _enemy_scenes[enemy_type]
		var enemy: Node = scene.instantiate()
		enemies_container.add_child(enemy)
		enemy.global_position = spawn_pos


func _get_spawn_position() -> Vector3:
	var angle: float = randf() * TAU
	var dist: float = randf_range(min_spawn_distance, max_spawn_distance)
	var offset: Vector3 = Vector3(cos(angle) * dist, 0, sin(angle) * dist)
	var pos: Vector3 = _player.global_position + offset

	# Clamp to arena bounds
	var limit: float = arena_size - spawn_margin
	pos.x = clamp(pos.x, -limit, limit)
	pos.z = clamp(pos.z, -limit, limit)
	pos.y = 0
	return pos


func _pick_enemy_type(diff: float) -> String:
	var roll: float = randf() * 100.0

	if diff < 2.0:
		# Early game: mostly shamblers, some runners
		if roll < 70:
			return "shambler"
		elif roll < 90:
			return "runner"
		else:
			return "swarm"
	elif diff < 4.0:
		# Mid game: mix of all types
		if roll < 35:
			return "shambler"
		elif roll < 55:
			return "runner"
		elif roll < 70:
			return "swarm"
		elif roll < 85:
			return "spitter"
		else:
			return "tank"
	else:
		# Late game: more dangerous types
		if roll < 20:
			return "shambler"
		elif roll < 35:
			return "runner"
		elif roll < 55:
			return "swarm"
		elif roll < 75:
			return "spitter"
		else:
			return "tank"
