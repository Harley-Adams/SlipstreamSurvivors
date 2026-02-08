extends Node2D

## Game - Main game scene. Sets up the themed arena, spawns the player, and starts the run.

@onready var vehicle: CharacterBody2D = $YSortRoot/Vehicle
@onready var enemy_spawner: Node2D = $EnemySpawner
@onready var arena_walls: StaticBody2D = $Arena/Walls
@onready var arena_grid: Node2D = $ArenaGrid
@onready var arena_decorator: Node2D = $ArenaDecorator
@onready var background: ColorRect = $Background

# Arena size in pixels (bounded rectangle)
var arena_size: Vector2 = Vector2(3000, 3000)


func _ready() -> void:
	# Load arena theme
	var theme: ArenaTheme = ArenaTheme.desert()
	_apply_theme(theme)

	# Set arena bounds for the spawner
	enemy_spawner.arena_rect = Rect2(-arena_size / 2, arena_size)

	# Start the run
	UpgradeManager.reset_for_run()
	GameManager.start_run()


func _apply_theme(theme: ArenaTheme) -> void:
	var extent: float = arena_size.x * 0.5

	# Set background color to match theme ground
	background.color = theme.ground_color

	# Update grid color
	arena_grid.set_theme_color(theme.grid_color)

	# Build the decorated arena (tracks, obstacles, decorations, curbs)
	arena_decorator.build(theme, extent)
