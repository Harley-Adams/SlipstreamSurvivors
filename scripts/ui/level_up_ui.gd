extends CanvasLayer

## LevelUpUI - Shows 3 styled upgrade cards when the player levels up.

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
	_build_choice_cards()
	show_ui()


func _build_choice_cards() -> void:
	# Clear previous cards
	for child in choices_container.get_children():
		child.queue_free()

	for i in range(_choices.size()):
		var upgrade: Dictionary = _choices[i]
		var current_level: int = UpgradeManager.active_upgrades.get(upgrade["id"], 0)
		var category: String = upgrade.get("category", "weapon") as String
		var cat_color: Color = UpgradeManager.get_category_color(category)

		# Card container
		var card: PanelContainer = PanelContainer.new()
		card.custom_minimum_size = Vector2(220, 150)

		# Style the card with a StyleBoxFlat
		var style: StyleBoxFlat = StyleBoxFlat.new()
		style.bg_color = Color(0.12, 0.12, 0.18, 0.95)
		style.border_color = cat_color
		style.border_width_left = 3
		style.border_width_right = 3
		style.border_width_top = 3
		style.border_width_bottom = 3
		style.corner_radius_top_left = 8
		style.corner_radius_top_right = 8
		style.corner_radius_bottom_left = 8
		style.corner_radius_bottom_right = 8
		style.content_margin_left = 12.0
		style.content_margin_right = 12.0
		style.content_margin_top = 10.0
		style.content_margin_bottom = 10.0
		card.add_theme_stylebox_override("panel", style)

		var vbox: VBoxContainer = VBoxContainer.new()
		vbox.add_theme_constant_override("separation", 6)

		# Category label
		var cat_label: Label = Label.new()
		cat_label.text = category.to_upper()
		cat_label.add_theme_font_size_override("font_size", 11)
		cat_label.add_theme_color_override("font_color", cat_color)
		cat_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vbox.add_child(cat_label)

		# Name label
		var name_label: Label = Label.new()
		name_label.text = upgrade["display_name"]
		name_label.add_theme_font_size_override("font_size", 18)
		name_label.add_theme_color_override("font_color", Color.WHITE)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vbox.add_child(name_label)

		# Description
		var desc_label: Label = Label.new()
		desc_label.text = upgrade["description"]
		desc_label.add_theme_font_size_override("font_size", 13)
		desc_label.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7))
		desc_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vbox.add_child(desc_label)

		# Spacer
		var spacer: Control = Control.new()
		spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
		vbox.add_child(spacer)

		# Level indicator (pips)
		var level_bar: HBoxContainer = HBoxContainer.new()
		level_bar.alignment = BoxContainer.ALIGNMENT_CENTER
		level_bar.add_theme_constant_override("separation", 4)
		var max_level: int = upgrade["max_level"]
		for lv in range(max_level):
			var pip: ColorRect = ColorRect.new()
			pip.custom_minimum_size = Vector2(16, 6)
			if lv <= current_level:
				pip.color = cat_color
			else:
				pip.color = Color(0.3, 0.3, 0.3)
			level_bar.add_child(pip)
		vbox.add_child(level_bar)

		card.add_child(vbox)

		# Make the whole card clickable with a transparent button overlay
		var click_btn: Button = Button.new()
		click_btn.flat = true
		click_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		click_btn.anchors_preset = Control.PRESET_FULL_RECT
		click_btn.pressed.connect(_on_choice_selected.bind(upgrade["id"]))
		card.add_child(click_btn)

		choices_container.add_child(card)


func _on_choice_selected(upgrade_id: String) -> void:
	UpgradeManager.apply_upgrade(upgrade_id)
	hide_ui()


func show_ui() -> void:
	panel.visible = true
	get_tree().paused = true


func hide_ui() -> void:
	panel.visible = false
	get_tree().paused = false
