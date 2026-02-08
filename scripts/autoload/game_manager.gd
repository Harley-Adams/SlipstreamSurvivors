extends Node

## GameManager - Central autoload managing HP, XP, levels, kills, difficulty.

signal enemy_killed(enemy_position: Vector3, xp_value: int)
signal xp_collected(amount: int)
signal level_up(new_level: int)
signal run_ended(stats: Dictionary)

var is_running: bool = false
var player_hp: float = 100.0
var player_max_hp: float = 100.0
var current_xp: int = 0
var current_level: int = 1
var kill_count: int = 0
var total_xp: int = 0
var difficulty: float = 1.0
var _run_timer: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(delta: float) -> void:
	if not is_running:
		return
	_run_timer += delta
	difficulty = 1.0 + _run_timer / 60.0

	# HP regeneration from upgrades
	var regen: float = UpgradeManager.get_stat_bonus("hp_regen")
	if regen > 0 and player_hp < player_max_hp:
		player_hp = min(player_hp + regen * delta, player_max_hp)


func start_run() -> void:
	is_running = true
	player_hp = player_max_hp
	current_xp = 0
	current_level = 1
	kill_count = 0
	total_xp = 0
	difficulty = 1.0
	_run_timer = 0.0
	UpgradeManager.reset_for_run()


func take_damage(amount: float) -> void:
	if not is_running:
		return
	var reduction: float = UpgradeManager.get_stat_bonus("damage_reduction")
	var effective_damage: float = amount * (1.0 - clamp(reduction, 0.0, 0.75))
	player_hp -= effective_damage
	if player_hp <= 0:
		player_hp = 0
		end_run(false)


func heal(amount: float) -> void:
	player_hp = min(player_hp + amount, player_max_hp)


func add_xp(amount: int) -> void:
	var xp_mult: float = 1.0 + UpgradeManager.get_stat_bonus("xp_multiplier")
	var effective_amount: int = int(amount * xp_mult)
	current_xp += effective_amount
	total_xp += effective_amount
	xp_collected.emit(effective_amount)

	while current_xp >= get_xp_for_next_level():
		current_xp -= get_xp_for_next_level()
		current_level += 1
		level_up.emit(current_level)


func register_kill(enemy_position: Vector3, xp_value: int) -> void:
	kill_count += 1
	enemy_killed.emit(enemy_position, xp_value)


func get_xp_for_next_level() -> int:
	return 10 + current_level * 8


func get_run_time_formatted() -> String:
	var minutes: int = int(_run_timer) / 60
	var seconds: int = int(_run_timer) % 60
	return "%d:%02d" % [minutes, seconds]


func end_run(survived: bool) -> void:
	is_running = false
	get_tree().paused = true
	var stats: Dictionary = {
		"survived": survived,
		"time": _run_timer,
		"kills": kill_count,
		"level": current_level,
		"total_xp": total_xp,
	}
	run_ended.emit(stats)
