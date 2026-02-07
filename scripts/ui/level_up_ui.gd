extends CanvasLayer

## LevelUpUI - Shows 3 upgrade choices when the player levels up.

@onready var panel: PanelContainer = $Panel
@onready var choices_container: HBoxContainer = $Panel/VBoxContainer/Choices
@onready var title_label: Label = $Panel/VBoxContainer/Title

var _choices: Array = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameManager.level_up.connect(_on_level_up)
	hide_ui()


func _on_level_up(new_level: int) -> void:
	title_label.text = "LEVEL %d — Choose an Upgrade!" % new_level
	_choices = UpgradeManager.get_random_choices(3)
	_build_choice_buttons()
	show_ui()


func _build_choice_buttons() -> void:
	# Clear previous buttons
	for child in choices_container.get_children():
		child.queue_free()

	for i in range(_choices.size()):
		var upgrade: Dictionary = _choices[i]
		var current_level: int = UpgradeManager.active_upgrades.get(upgrade["id"], 0)

		var button := Button.new()
		button.custom_minimum_size = Vector2(200, 120)
		button.text = "%s\n%s\nLevel %d/%d" % [
			upgrade["display_name"],
			upgrade["description"],
			current_level + 1,
			upgrade["max_level"],
		]
		button.pressed.connect(_on_choice_selected.bind(upgrade["id"]))
		choices_container.add_child(button)


func _on_choice_selected(upgrade_id: String) -> void:
	UpgradeManager.apply_upgrade(upgrade_id)
	hide_ui()


func show_ui() -> void:
	panel.visible = true
	get_tree().paused = true


func hide_ui() -> void:
	panel.visible = false
	get_tree().paused = false
