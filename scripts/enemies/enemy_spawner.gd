extends Node2D

## EnemySpawner - Spawns enemies around the arena edges based on difficulty.

@export var spawn_distance: float = 600.0  # Distance from player to spawn
@export var base_spawn_interval: float = 1.5
@export var min_spawn_interval: float = 0.2
@export var max_active_enemies: int = 500

var _spawn_timer: float = 0.0
var _enemy_scene: PackedScene = preload("res://scenes/enemies/base_enemy.tscn")
var _enemies_container: Node2D = null
var _player: Node2D = null

# Arena bounds (set by game scene)
var arena_rect: Rect2 = Rect2(-1500, -1500, 3000, 3000)


func _ready() -> void:
	_enemies_container = get_tree().get_first_node_in_group("enemies_container")
	_player = get_tree().get_first_node_in_group("player_vehicle")


func _process(delta: float) -> void:
	if not GameManager.is_running:
		return

	if not _player or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player_vehicle")
		return

	if not _enemies_container:
		_enemies_container = get_tree().get_first_node_in_group("enemies_container")
		return

	_spawn_timer -= delta
	if _spawn_timer <= 0:
		_try_spawn()
		# Spawn interval decreases with difficulty
		var interval: float = base_spawn_interval / GameManager.difficulty
		interval = max(interval, min_spawn_interval)
		_spawn_timer = interval


func _try_spawn() -> void:
	if _enemies_container.get_child_count() >= max_active_enemies:
		return

	# How many to spawn this tick (increases with difficulty)
	var count: int = int(ceil(GameManager.difficulty / 2.0))
	count = min(count, 8)  # Cap per-tick spawn

	for i in range(count):
		if _enemies_container.get_child_count() >= max_active_enemies:
			break
		_spawn_one_enemy()


func _spawn_one_enemy() -> void:
	var enemy: CharacterBody2D = _enemy_scene.instantiate() as CharacterBody2D

	# Pick a random position around the player, outside the screen
	var angle: float = randf() * TAU
	var offset: Vector2 = Vector2(cos(angle), sin(angle)) * spawn_distance
	var spawn_pos: Vector2 = _player.global_position + offset

	# Clamp to arena bounds
	spawn_pos.x = clamp(spawn_pos.x, arena_rect.position.x + 20, arena_rect.end.x - 20)
	spawn_pos.y = clamp(spawn_pos.y, arena_rect.position.y + 20, arena_rect.end.y - 20)

	enemy.global_position = spawn_pos

	# Scale enemy stats with difficulty
	enemy.max_hp = 20.0 + (GameManager.difficulty - 1) * 5.0
	enemy.hp = enemy.max_hp
	enemy.move_speed = 80.0 + (GameManager.difficulty - 1) * 5.0

	_enemies_container.add_child(enemy)
