extends CanvasLayer

## GameOverScreen - Styled end-of-run screen with detailed stats.

@onready var panel: PanelContainer = $Panel
@onready var title_label: Label = $Panel/VBoxContainer/Title
@onready var stats_label: Label = $Panel/VBoxContainer/Stats
@onready var upgrades_label: Label = $Panel/VBoxContainer/UpgradesSummary
@onready var restart_button: Button = $Panel/VBoxContainer/Buttons/RestartButton
@onready var menu_button: Button = $Panel/VBoxContainer/Buttons/MenuButton


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameManager.run_ended.connect(_on_run_ended)
	restart_button.pressed.connect(_on_restart)
	menu_button.pressed.connect(_on_menu)
	panel.visible = false


func _on_run_ended(stats: Dictionary) -> void:
	if stats["survived"]:
		title_label.text = "YOU SURVIVED!"
		title_label.add_theme_color_override("font_color", Color(0.3, 1.0, 0.4))
	else:
		title_label.text = "WRECKED!"
		title_label.add_theme_color_override("font_color", Color(1.0, 0.3, 0.3))

	var minutes: int = int(stats["time"]) / 60
	var seconds: int = int(stats["time"]) % 60

	var dps: float = 0.0
	if stats["time"] > 0:
		dps = stats["kills"] / stats["time"]

	stats_label.text = "Time Survived: %d:%02d\nEnemies Slain: %d\nLevel Reached: %d\nTotal XP: %d\nKills/sec: %.1f" % [
		minutes, seconds, stats["kills"], stats["level"], stats["total_xp"], dps
	]

	# Show upgrade summary
	var upgrade_text: String = ""
	for upgrade in UpgradeManager.upgrade_pool:
		var level: int = UpgradeManager.active_upgrades.get(upgrade["id"], 0)
		if level > 0:
			upgrade_text += "%s Lv%d  " % [upgrade["display_name"], level]
	if upgrade_text.is_empty():
		upgrade_text = "No upgrades collected"
	upgrades_label.text = upgrade_text

	panel.visible = true


func _on_restart() -> void:
	panel.visible = false
	get_tree().paused = false
	get_tree().reload_current_scene()


func _on_menu() -> void:
	panel.visible = false
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")
