extends Node2D

## DeathEffect - Burst of colored particles when an enemy dies.
## Instantiate at enemy position, auto-frees after animation.

var color: Color = Color(1, 0.3, 0.3)
var particle_count: int = 8
var _particles: Array[Dictionary] = []
var _lifetime: float = 0.4
var _age: float = 0.0


func setup(pos: Vector2, col: Color, size: float = 1.0) -> void:
	global_position = pos
	color = col
	particle_count = int(8 * size)

	for i in range(particle_count):
		var angle: float = randf() * TAU
		var spd: float = randf_range(80.0, 200.0) * size
		var sz: float = randf_range(2.0, 5.0) * size
		_particles.append({
			"pos": Vector2.ZERO,
			"vel": Vector2(cos(angle), sin(angle)) * spd,
			"size": sz,
			"alpha": 1.0,
		})


func _process(delta: float) -> void:
	_age += delta
	if _age >= _lifetime:
		queue_free()
		return

	var progress: float = _age / _lifetime
	for p in _particles:
		p["pos"] += p["vel"] * delta
		p["vel"] *= 0.92  # Drag
		p["alpha"] = 1.0 - progress
		p["size"] = p["size"] * (1.0 - progress * 0.5)

	queue_redraw()


func _draw() -> void:
	for p in _particles:
		var c: Color = color
		c.a = p["alpha"]
		draw_rect(Rect2(p["pos"] - Vector2(p["size"], p["size"]) * 0.5, Vector2(p["size"], p["size"])), c)
