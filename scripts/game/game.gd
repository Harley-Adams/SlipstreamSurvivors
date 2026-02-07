extends Node2D

## Game - Main game scene. Sets up the arena, spawns the player, and starts the run.

@onready var vehicle: CharacterBody2D = $YSortRoot/Vehicle
@onready var enemy_spawner: Node2D = $EnemySpawner
@onready var arena_walls: StaticBody2D = $Arena/Walls

# Arena size in pixels (bounded rectangle)
var arena_size: Vector2 = Vector2(3000, 3000)


func _ready() -> void:
	# Set arena bounds for the spawner
	enemy_spawner.arena_rect = Rect2(-arena_size / 2, arena_size)

	# Start the run
	UpgradeManager.reset_for_run()
	GameManager.start_run()
