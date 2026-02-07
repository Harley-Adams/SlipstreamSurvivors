extends Node2D

## DamageNumber - Floating number that pops up and fades out.

var value: float = 0.0
var text_color: Color = Color(1, 1, 1)
var _velocity: Vector2 = Vector2(0, -60)
var _lifetime: float = 0.6
var _age: float = 0.0
var _font_size: int = 14


func setup(val: float, pos: Vector2, col: Color = Color.WHITE, big: bool = false) -> void:
	value = val
	global_position = pos + Vector2(randf_range(-10, 10), randf_range(-5, 5))
	text_color = col
	_velocity = Vector2(randf_range(-20, 20), randf_range(-70, -40))
	if big:
		_font_size = 20
		_velocity.y = -90.0
		_lifetime = 0.8


func _process(delta: float) -> void:
	_age += delta
	if _age >= _lifetime:
		queue_free()
		return

	global_position += _velocity * delta
	_velocity.y += 60.0 * delta  # Slight gravity
	_velocity.x *= 0.95

	queue_redraw()


func _draw() -> void:
	var progress: float = _age / _lifetime
	var alpha: float = 1.0 - progress
	var scale_pop: float = 1.0 + (1.0 - progress) * 0.3  # Start bigger

	var c: Color = text_color
	c.a = alpha

	var text: String = str(int(value))

	# Draw shadow
	var shadow_color: Color = Color(0, 0, 0, alpha * 0.5)
	draw_string(ThemeDB.fallback_font, Vector2(1, 1) * scale_pop, text, HORIZONTAL_ALIGNMENT_CENTER, -1, int(_font_size * scale_pop), shadow_color)

	# Draw text
	draw_string(ThemeDB.fallback_font, Vector2.ZERO, text, HORIZONTAL_ALIGNMENT_CENTER, -1, int(_font_size * scale_pop), c)
