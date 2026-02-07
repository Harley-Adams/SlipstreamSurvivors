extends Node2D

## XPPopEffect - Quick "+XP" text that pops up when collecting gems.

var amount: int = 0
var _age: float = 0.0
var _lifetime: float = 0.5


func setup(val: int, pos: Vector2) -> void:
	amount = val
	global_position = pos + Vector2(0, -15)


func _process(delta: float) -> void:
	_age += delta
	if _age >= _lifetime:
		queue_free()
		return
	global_position.y -= 40.0 * delta
	queue_redraw()


func _draw() -> void:
	var progress: float = _age / _lifetime
	var alpha: float = 1.0 - progress
	var pop_scale: float = 1.0 + (1.0 - progress) * 0.4

	var c: Color = Color(0.3, 0.9, 1.0, alpha)
	var text: String = "+%d" % amount

	draw_string(ThemeDB.fallback_font, Vector2.ZERO, text, HORIZONTAL_ALIGNMENT_CENTER, -1, int(12 * pop_scale), c)
