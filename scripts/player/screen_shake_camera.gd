extends Camera2D

## ScreenShakeCamera - Replaces the default Camera2D with screen shake support.
## Call shake() from anywhere via the "screen_shake" group.

@export var decay_rate: float = 5.0
@export var max_offset: Vector2 = Vector2(12, 8)

var _trauma: float = 0.0  # 0 to 1
var _shake_seed: float = 0.0


func _ready() -> void:
	add_to_group("screen_shake")
	_shake_seed = randf() * 1000.0


func _process(delta: float) -> void:
	if _trauma > 0:
		_trauma = max(_trauma - decay_rate * delta, 0.0)
		_apply_shake()
	else:
		offset = Vector2.ZERO


func shake(amount: float = 0.3) -> void:
	_trauma = min(_trauma + amount, 1.0)


func _apply_shake() -> void:
	var shake_intensity: float = _trauma * _trauma  # Quadratic for nice falloff
	_shake_seed += 1.0
	var offset_x: float = max_offset.x * shake_intensity * _noise(_shake_seed)
	var offset_y: float = max_offset.y * shake_intensity * _noise(_shake_seed + 100.0)
	offset = Vector2(offset_x, offset_y)


func _noise(seed_val: float) -> float:
	# Simple pseudo-random using sin
	return sin(seed_val * 127.1 + 311.7) * 2.0 - 1.0
