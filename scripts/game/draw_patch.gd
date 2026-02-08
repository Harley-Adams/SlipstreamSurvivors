extends Node2D

## DrawPatch - Draws an irregular sand patch on the ground.


func _draw() -> void:
	var size: float = get_meta("patch_size", 100.0) as float
	var color: Color = get_meta("patch_color", Color(0.7, 0.6, 0.4)) as Color
	var seed_val: int = get_meta("patch_seed", 0) as int

	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_val

	var points: PackedVector2Array = PackedVector2Array()
	var num_verts: int = rng.randi_range(8, 14)
	for i in range(num_verts):
		var angle: float = (float(i) / float(num_verts)) * TAU + rng.randf_range(-0.2, 0.2)
		var r: float = size * rng.randf_range(0.5, 1.0)
		points.append(Vector2(cos(angle), sin(angle)) * r)

	draw_colored_polygon(points, color)
