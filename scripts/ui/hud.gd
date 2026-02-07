extends CanvasLayer

## HUD - Displays HP, XP progress, kill count, and timer during gameplay.

@onready var hp_bar: ProgressBar = $MarginContainer/VBoxContainer/TopBar/HPBar
@onready var xp_bar: ProgressBar = $MarginContainer/VBoxContainer/BottomBar/XPBar
@onready var kill_label: Label = $MarginContainer/VBoxContainer/TopBar/KillLabel
@onready var timer_label: Label = $MarginContainer/VBoxContainer/TopBar/TimerLabel
@onready var level_label: Label = $MarginContainer/VBoxContainer/BottomBar/LevelLabel


func _ready() -> void:
	GameManager.xp_collected.connect(_on_xp_changed)
	GameManager.level_up.connect(_on_level_up)


func _process(_delta: float) -> void:
	if not GameManager.is_running:
		return

	# HP
	hp_bar.max_value = GameManager.player_max_hp
	hp_bar.value = GameManager.player_hp

	# XP
	xp_bar.max_value = GameManager.get_xp_for_next_level()
	xp_bar.value = GameManager.current_xp

	# Kills
	kill_label.text = "Kills: %d" % GameManager.kill_count

	# Timer
	timer_label.text = GameManager.get_run_time_formatted()

	# Level
	level_label.text = "Lv %d" % GameManager.current_level


func _on_xp_changed(_amount: int) -> void:
	pass  # Could add a flash effect later


func _on_level_up(_new_level: int) -> void:
	pass  # Could add a level-up animation later
