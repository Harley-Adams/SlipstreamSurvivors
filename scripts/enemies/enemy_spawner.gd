extends Node2D

## EnemySpawner - Spawns multiple enemy types based on difficulty thresholds.

@export var spawn_distance: float = 600.0
@export var base_spawn_interval: float = 1.5
@export var min_spawn_interval: float = 0.2
@export var max_active_enemies: int = 500

var _spawn_timer: float = 0.0
var _enemies_container: Node2D = null
var _player: Node2D = null

# Arena bounds (set by game scene)
var arena_rect: Rect2 = Rect2(-1500, -1500, 3000, 3000)

# Enemy scenes keyed by type name
var _enemy_scenes: Dictionary = {
	"shambler": preload("res://scenes/enemies/base_enemy.tscn"),
	"runner": preload("res://scenes/enemies/runner_enemy.tscn"),
	"tank": preload("res://scenes/enemies/tank_enemy.tscn"),
	"spitter": preload("res://scenes/enemies/spitter_enemy.tscn"),
	"swarm": preload("res://scenes/enemies/swarm_enemy.tscn"),
}

# Difficulty thresholds and spawn weights for each enemy type
# { type: { "min_difficulty": X, "weight": Y, "hp_scale": Z, "speed_scale": W } }
var _type_config: Array[Dictionary] = [
	{"type": "shambler", "min_difficulty": 1, "weight": 10, "hp_scale": 5.0, "speed_scale": 3.0},
	{"type": "runner",   "min_difficulty": 2, "weight": 6,  "hp_scale": 2.0, "speed_scale": 5.0},
	{"type": "swarm",    "min_difficulty": 3, "weight": 8,  "hp_scale": 1.0, "speed_scale": 3.0},
	{"type": "spitter",  "min_difficulty": 4, "weight": 4,  "hp_scale": 3.0, "speed_scale": 2.0},
	{"type": "tank",     "min_difficulty": 5, "weight": 3,  "hp_scale": 8.0, "speed_scale": 1.0},
]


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
		var interval: float = base_spawn_interval / GameManager.difficulty
		interval = max(interval, min_spawn_interval)
		_spawn_timer = interval


func _try_spawn() -> void:
	if _enemies_container.get_child_count() >= max_active_enemies:
		return

	var count: int = int(ceil(GameManager.difficulty / 2.0))
	count = min(count, 10)

	for i in range(count):
		if _enemies_container.get_child_count() >= max_active_enemies:
			break
		var chosen_type: String = _pick_enemy_type()
		if chosen_type == "swarm":
			_spawn_swarm_pack()
		else:
			_spawn_enemy(chosen_type)


func _pick_enemy_type() -> String:
	# Build weighted list from types unlocked at current difficulty
	var available: Array[Dictionary] = []
	var total_weight: int = 0
	for cfg in _type_config:
		if GameManager.difficulty >= cfg["min_difficulty"]:
			available.append(cfg)
			total_weight += cfg["weight"] as int

	if available.is_empty():
		return "shambler"

	var roll: int = randi() % total_weight
	var cumulative: int = 0
	for cfg in available:
		cumulative += cfg["weight"] as int
		if roll < cumulative:
			return cfg["type"] as String
	return "shambler"


func _spawn_swarm_pack() -> void:
	# Swarm spawns 4-7 enemies in a cluster
	var pack_size: int = randi_range(4, 7)
	var base_angle: float = randf() * TAU
	var base_offset: Vector2 = Vector2(cos(base_angle), sin(base_angle)) * spawn_distance
	var base_pos: Vector2 = _player.global_position + base_offset

	for i in range(pack_size):
		if _enemies_container.get_child_count() >= max_active_enemies:
			break
		var scatter: Vector2 = Vector2(randf_range(-40, 40), randf_range(-40, 40))
		var pos: Vector2 = base_pos + scatter
		pos.x = clamp(pos.x, arena_rect.position.x + 20, arena_rect.end.x - 20)
		pos.y = clamp(pos.y, arena_rect.position.y + 20, arena_rect.end.y - 20)
		_spawn_enemy_at("swarm", pos)


func _spawn_enemy(type_name: String) -> void:
	var angle: float = randf() * TAU
	var offset: Vector2 = Vector2(cos(angle), sin(angle)) * spawn_distance
	var spawn_pos: Vector2 = _player.global_position + offset
	spawn_pos.x = clamp(spawn_pos.x, arena_rect.position.x + 20, arena_rect.end.x - 20)
	spawn_pos.y = clamp(spawn_pos.y, arena_rect.position.y + 20, arena_rect.end.y - 20)
	_spawn_enemy_at(type_name, spawn_pos)


func _spawn_enemy_at(type_name: String, pos: Vector2) -> void:
	var scene: PackedScene = _enemy_scenes.get(type_name) as PackedScene
	if not scene:
		return
	var enemy: CharacterBody2D = scene.instantiate() as CharacterBody2D
	enemy.global_position = pos

	# Get the config for HP/speed scaling
	var cfg: Dictionary = {}
	for c in _type_config:
		if c["type"] == type_name:
			cfg = c
			break

	# Scale stats with difficulty (additive on top of scene defaults)
	var difficulty_bonus: float = GameManager.difficulty - 1.0
	if cfg.size() > 0:
		enemy.max_hp += difficulty_bonus * (cfg["hp_scale"] as float)
		enemy.move_speed += difficulty_bonus * (cfg["speed_scale"] as float)
	enemy.hp = enemy.max_hp

	_enemies_container.add_child(enemy)
