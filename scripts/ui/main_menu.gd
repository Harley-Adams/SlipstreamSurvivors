extends Control

## MainMenu - Title screen with Play and Quit buttons.

@onready var play_button: Button = $VBoxContainer/Buttons/PlayButton
@onready var quit_button: Button = $VBoxContainer/Buttons/QuitButton
@onready var title_label: Label = $VBoxContainer/Title
@onready var subtitle_label: Label = $VBoxContainer/Subtitle


func _ready() -> void:
	play_button.pressed.connect(_on_play)
	quit_button.pressed.connect(_on_quit)
	play_button.grab_focus()

	# Animate title color
	_animate_title()


func _on_play() -> void:
	get_tree().change_scene_to_file("res://scenes/game/game.tscn")


func _on_quit() -> void:
	get_tree().quit()


func _animate_title() -> void:
	var tween: Tween = create_tween().set_loops()
	tween.tween_property(title_label, "modulate", Color(1.0, 0.85, 0.3, 1.0), 1.5)
	tween.tween_property(title_label, "modulate", Color(0.3, 0.8, 1.0, 1.0), 1.5)
	tween.tween_property(title_label, "modulate", Color(1.0, 0.4, 0.5, 1.0), 1.5)
	tween.tween_property(title_label, "modulate", Color(0.4, 1.0, 0.5, 1.0), 1.5)
