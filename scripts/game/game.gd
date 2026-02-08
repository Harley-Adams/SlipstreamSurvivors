extends Node3D

## Game - Main 3D game scene controller. Sets up the arena and starts the run.

@onready var vehicle: CharacterBody3D = $Vehicle
@onready var enemies_container: Node3D = $Enemies
@onready var projectiles_container: Node3D = $Projectiles
@onready var pickups_container: Node3D = $Pickups
@onready var arena_decorator: Node3D = $ArenaDecorator


func _ready() -> void:
	GameManager.start_run()

	# Decorate the arena
	if arena_decorator and arena_decorator.has_method("build"):
		var theme: ArenaTheme = ArenaTheme.desert()
		arena_decorator.build(theme)
