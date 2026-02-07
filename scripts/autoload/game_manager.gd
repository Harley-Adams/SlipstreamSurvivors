extends Node

## GameManager - Autoload singleton managing the run lifecycle, waves, and difficulty.

signal run_started
signal run_ended(stats: Dictionary)
signal wave_changed(wave_number: int)
signal difficulty_changed(difficulty: float)
signal enemy_killed(enemy_position: Vector2, xp_value: int)
signal xp_collected(amount: int)
signal level_up(new_level: int)
signal player_died

# --- Run configuration ---
@export var run_duration_seconds: float = 600.0  # 10 minutes, configurable

# --- Run state ---
var is_running: bool = false
var run_time: float = 0.0
var difficulty: float = 1.0
var wave_number: int = 0
var kill_count: int = 0
var total_xp: int = 0
var current_xp: int = 0
var current_level: int = 1
var player_hp: float = 100.0
var player_max_hp: float = 100.0

# --- XP scaling ---
var base_xp_per_level: float = 20.0
var xp_growth_rate: float = 1.2

# --- Difficulty scaling ---
var difficulty_interval: float = 30.0  # seconds between difficulty ticks

# --- Player references (multiplayer-aware: keyed by player_id) ---
var players: Dictionary = {}  # player_id -> { vehicle: Node, stats: {} }


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(delta: float) -> void:
	if not is_running:
		return

	run_time += delta

	# HP regeneration from upgrades
	var regen: float = UpgradeManager.get_stat_bonus("hp_regen")
	if regen > 0 and player_hp > 0 and player_hp < player_max_hp:
		heal(regen * delta)

	# Update difficulty tier
	var new_difficulty: float = 1.0 + floor(run_time / difficulty_interval)
	if new_difficulty != difficulty:
		difficulty = new_difficulty
		difficulty_changed.emit(difficulty)

	# Check run time limit
	if run_time >= run_duration_seconds:
		end_run(true)


func start_run() -> void:
	is_running = true
	run_time = 0.0
	difficulty = 1.0
	wave_number = 0
	kill_count = 0
	total_xp = 0
	current_xp = 0
	current_level = 1
	get_tree().paused = false
	run_started.emit()


func end_run(survived: bool = false) -> void:
	is_running = false
	get_tree().paused = true
	var stats := {
		"survived": survived,
		"time": run_time,
		"kills": kill_count,
		"level": current_level,
		"total_xp": total_xp,
	}
	run_ended.emit(stats)


func register_kill(enemy_position: Vector2, xp_value: int) -> void:
	kill_count += 1
	enemy_killed.emit(enemy_position, xp_value)


func add_xp(amount: int) -> void:
	current_xp += amount
	total_xp += amount
	xp_collected.emit(amount)

	var xp_needed := get_xp_for_next_level()
	while current_xp >= xp_needed:
		current_xp -= xp_needed
		current_level += 1
		level_up.emit(current_level)
		xp_needed = get_xp_for_next_level()


func get_xp_for_next_level() -> int:
	return int(base_xp_per_level * pow(xp_growth_rate, current_level - 1))


func get_xp_progress() -> float:
	var needed := get_xp_for_next_level()
	if needed <= 0:
		return 0.0
	return float(current_xp) / float(needed)


func get_run_time_remaining() -> float:
	return max(0.0, run_duration_seconds - run_time)


func get_run_time_formatted() -> String:
	var remaining := get_run_time_remaining()
	var minutes := int(remaining) / 60
	var seconds := int(remaining) % 60
	return "%d:%02d" % [minutes, seconds]


func take_damage(amount: float) -> void:
	# Apply damage reduction from upgrades
	var reduction: float = UpgradeManager.get_stat_bonus("damage_reduction")
	reduction = clamp(reduction, 0.0, 0.8)  # Cap at 80% reduction
	var effective_damage: float = amount * (1.0 - reduction)
	player_hp -= effective_damage
	if player_hp <= 0:
		player_hp = 0
		player_died.emit()
		end_run(false)


func heal(amount: float) -> void:
	player_hp = min(player_hp + amount, player_max_hp)
