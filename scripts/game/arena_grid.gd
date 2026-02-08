extends Node2D

## ArenaGrid - Draws a subtle grid pattern on the arena floor for visual movement feedback.
## Color can be set by arena theme at runtime via set_theme_color().

@export var grid_size: float = 100.0
@export var arena_extent: float = 1500.0
@export var grid_color: Color = Color(0.2, 0.23, 0.17, 0.4)
@export var grid_width: float = 1.0


func set_theme_color(color: Color) -> void:
	grid_color = color
	queue_redraw()


func _draw() -> void:
	# Vertical lines
	var x: float = - arena_extent
	while x <= arena_extent:
		draw_line(Vector2(x, -arena_extent), Vector2(x, arena_extent), grid_color, grid_width)
		x += grid_size

	# Horizontal lines
	var y: float = - arena_extent
	while y <= arena_extent:
		draw_line(Vector2(-arena_extent, y), Vector2(arena_extent, y), grid_color, grid_width)
		y += grid_size
