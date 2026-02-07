extends CanvasLayer

## HUD - Displays HP, XP progress, kill count, timer, and difficulty during gameplay.

@onready var hp_bar: ProgressBar = $MarginContainer/VBoxContainer/TopBar/HPBar
@onready var xp_bar: ProgressBar = $MarginContainer/VBoxContainer/BottomBar/XPBar
@onready var kill_label: Label = $MarginContainer/VBoxContainer/TopBar/KillLabel
@onready var timer_label: Label = $MarginContainer/VBoxContainer/TopBar/TimerLabel
@onready var level_label: Label = $MarginContainer/VBoxContainer/BottomBar/LevelLabel
@onready var difficulty_label: Label = $MarginContainer/VBoxContainer/TopBar/DifficultyLabel

var _hp_flash_timer: float = 0.0


func _ready() -> void:
	GameManager.xp_collected.connect(_on_xp_changed)
	GameManager.level_up.connect(_on_level_up)

	# Style HP bar
	var hp_fill: StyleBoxFlat = StyleBoxFlat.new()
	hp_fill.bg_color = Color(0.9, 0.2, 0.2)
	hp_fill.corner_radius_top_left = 3
	hp_fill.corner_radius_top_right = 3
	hp_fill.corner_radius_bottom_left = 3
	hp_fill.corner_radius_bottom_right = 3
	hp_bar.add_theme_stylebox_override("fill", hp_fill)

	var hp_bg: StyleBoxFlat = StyleBoxFlat.new()
	hp_bg.bg_color = Color(0.2, 0.1, 0.1)
	hp_bg.corner_radius_top_left = 3
	hp_bg.corner_radius_top_right = 3
	hp_bg.corner_radius_bottom_left = 3
	hp_bg.corner_radius_bottom_right = 3
	hp_bar.add_theme_stylebox_override("background", hp_bg)

	# Style XP bar
	var xp_fill: StyleBoxFlat = StyleBoxFlat.new()
	xp_fill.bg_color = Color(0.2, 0.7, 1.0)
	xp_fill.corner_radius_top_left = 2
	xp_fill.corner_radius_top_right = 2
	xp_fill.corner_radius_bottom_left = 2
	xp_fill.corner_radius_bottom_right = 2
	xp_bar.add_theme_stylebox_override("fill", xp_fill)

	var xp_bg: StyleBoxFlat = StyleBoxFlat.new()
	xp_bg.bg_color = Color(0.1, 0.1, 0.2)
	xp_bg.corner_radius_top_left = 2
	xp_bg.corner_radius_top_right = 2
	xp_bg.corner_radius_bottom_left = 2
	xp_bg.corner_radius_bottom_right = 2
	xp_bar.add_theme_stylebox_override("background", xp_bg)


func _process(delta: float) -> void:
	if not GameManager.is_running:
		return

	# HP
	hp_bar.max_value = GameManager.player_max_hp
	hp_bar.value = GameManager.player_hp

	# Flash HP bar red when low
	if GameManager.player_hp < GameManager.player_max_hp * 0.3:
		_hp_flash_timer += delta * 4.0
		var flash_alpha: float = (sin(_hp_flash_timer) + 1.0) * 0.5
		hp_bar.modulate = Color(1.0, flash_alpha * 0.5 + 0.5, flash_alpha * 0.5 + 0.5)
	else:
		hp_bar.modulate = Color.WHITE
		_hp_flash_timer = 0.0

	# XP
	xp_bar.max_value = GameManager.get_xp_for_next_level()
	xp_bar.value = GameManager.current_xp

	# Kills
	kill_label.text = "Kills: %d" % GameManager.kill_count

	# Timer
	timer_label.text = GameManager.get_run_time_formatted()

	# Level
	level_label.text = "Lv %d" % GameManager.current_level

	# Difficulty
	difficulty_label.text = "Danger %d" % int(GameManager.difficulty)


func _on_xp_changed(_amount: int) -> void:
	# Quick flash the XP bar
	var tween: Tween = create_tween()
	tween.tween_property(xp_bar, "modulate", Color(1.5, 1.5, 2.0), 0.05)
	tween.tween_property(xp_bar, "modulate", Color.WHITE, 0.15)


func _on_level_up(_new_level: int) -> void:
	# Flash the level label
	var tween: Tween = create_tween()
	tween.tween_property(level_label, "modulate", Color(1.0, 1.0, 0.2), 0.1)
	tween.tween_property(level_label, "scale", Vector2(1.3, 1.3), 0.1)
	tween.tween_property(level_label, "scale", Vector2(1.0, 1.0), 0.2)
	tween.tween_property(level_label, "modulate", Color.WHITE, 0.3)
