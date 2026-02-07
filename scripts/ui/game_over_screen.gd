extends CanvasLayer

## GameOverScreen - Shown when the player dies or survives the full run.

@onready var panel: PanelContainer = $Panel
@onready var title_label: Label = $Panel/VBoxContainer/Title
@onready var stats_label: Label = $Panel/VBoxContainer/Stats
@onready var restart_button: Button = $Panel/VBoxContainer/RestartButton


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameManager.run_ended.connect(_on_run_ended)
	restart_button.pressed.connect(_on_restart)
	panel.visible = false


func _on_run_ended(stats: Dictionary) -> void:
	if stats["survived"]:
		title_label.text = "YOU SURVIVED!"
	else:
		title_label.text = "WRECKED!"

	var minutes := int(stats["time"]) / 60
	var seconds := int(stats["time"]) % 60
	stats_label.text = "Time: %d:%02d\nKills: %d\nLevel: %d" % [
		minutes, seconds, stats["kills"], stats["level"]
	]
	panel.visible = true


func _on_restart() -> void:
	panel.visible = false
	get_tree().paused = false
	get_tree().reload_current_scene()
