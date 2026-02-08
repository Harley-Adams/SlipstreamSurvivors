extends Node2D

## DrawDecoration - Draws a single decorative (non-physics) element on the arena.


func _draw() -> void:
	var dtype: String = get_meta("deco_type", "pebble") as String
	var size: float = get_meta("deco_size", 8.0) as float
	var color: Color = get_meta("deco_color", Color.WHITE) as Color
	var seed_val: int = get_meta("deco_seed", 0) as int

	match dtype:
		"cone":
			_draw_cone(size, color)
		"pebble":
			_draw_pebble(size, color, seed_val)
		"billboard":
			_draw_billboard(size, color)
		"spectators":
			_draw_spectators(size, color, seed_val)
		"oil_stain":
			_draw_oil_stain(size, color, seed_val)


func _draw_cone(s: float, color: Color) -> void:
	# Orange traffic cone - triangle with white stripe
	var points: PackedVector2Array = PackedVector2Array([
		Vector2(0, -s), Vector2(-s * 0.6, s * 0.3), Vector2(s * 0.6, s * 0.3)
	])
	draw_colored_polygon(points, color)
	# White stripe
	draw_line(Vector2(-s * 0.3, -s * 0.3), Vector2(s * 0.3, -s * 0.3), Color(1, 1, 1, 0.8), 2.0)
	# Base square
	draw_rect(Rect2(-s * 0.7, s * 0.3, s * 1.4, s * 0.25), color.darkened(0.3))


func _draw_pebble(s: float, color: Color, seed_val: int) -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_val
	# Small irregular shape
	var points: PackedVector2Array = PackedVector2Array()
	var verts: int = rng.randi_range(4, 6)
	for i in range(verts):
		var angle: float = (float(i) / float(verts)) * TAU
		var r: float = s * rng.randf_range(0.4, 1.0)
		points.append(Vector2(cos(angle) * r, sin(angle) * r))
	var c: Color = color
	c.r += rng.randf_range(-0.05, 0.05)
	c.g += rng.randf_range(-0.05, 0.05)
	draw_colored_polygon(points, c)


func _draw_billboard(s: float, color: Color) -> void:
	var text: String = get_meta("billboard_text", "SIGN") as String

	# Support posts
	var post_w: float = 3.0
	draw_rect(Rect2(-s * 0.35, 0, post_w, s * 0.5), Color(0.4, 0.35, 0.3))
	draw_rect(Rect2(s * 0.35 - post_w, 0, post_w, s * 0.5), Color(0.4, 0.35, 0.3))

	# Billboard background
	draw_rect(Rect2(-s * 0.5, -s * 0.5, s, s * 0.55), color)
	# Border
	draw_rect(Rect2(-s * 0.5, -s * 0.5, s, s * 0.55), Color(0.3, 0.25, 0.2), false, 2.0)

	# Text background band (colored)
	var band_colors: Array[Color] = [
		Color(0.85, 0.15, 0.15), Color(0.15, 0.45, 0.85),
		Color(0.15, 0.7, 0.25), Color(0.85, 0.65, 0.1),
	]
	var band_color: Color = band_colors[hash(text) % band_colors.size()]
	draw_rect(Rect2(-s * 0.45, -s * 0.42, s * 0.9, s * 0.35), band_color)

	# We can't draw text with _draw in Godot 2D without a font resource,
	# so we simulate text with small rectangles (pixel-art style)
	_draw_pixel_text(text, Vector2(-s * 0.38, -s * 0.35), s * 0.04)


func _draw_pixel_text(text: String, start_pos: Vector2, char_size: float) -> void:
	# Simplified pixel characters drawn as small rects
	var cursor: Vector2 = start_pos
	var text_color: Color = Color(1, 1, 1, 0.9)
	for ch in text:
		if ch == " ":
			cursor.x += char_size * 3.0
			continue
		# Each character is a 3x5 pixel block
		var pattern: Array = _get_char_pattern(ch)
		for row in range(pattern.size()):
			var row_data: int = pattern[row] as int
			for col in range(3):
				if row_data & (1 << (2 - col)):
					draw_rect(Rect2(
						cursor.x + float(col) * char_size,
						cursor.y + float(row) * char_size,
						char_size * 0.9, char_size * 0.9
					), text_color)
		cursor.x += char_size * 4.0


func _get_char_pattern(ch: String) -> Array:
	# 3-wide x 5-tall bitmap patterns (MSB = left)
	# Each int = 3 bits representing one row
	match ch:
		"A": return [0b010, 0b101, 0b111, 0b101, 0b101]
		"B": return [0b110, 0b101, 0b110, 0b101, 0b110]
		"C": return [0b011, 0b100, 0b100, 0b100, 0b011]
		"D": return [0b110, 0b101, 0b101, 0b101, 0b110]
		"E": return [0b111, 0b100, 0b110, 0b100, 0b111]
		"F": return [0b111, 0b100, 0b110, 0b100, 0b100]
		"G": return [0b011, 0b100, 0b101, 0b101, 0b011]
		"H": return [0b101, 0b101, 0b111, 0b101, 0b101]
		"I": return [0b111, 0b010, 0b010, 0b010, 0b111]
		"J": return [0b001, 0b001, 0b001, 0b101, 0b010]
		"K": return [0b101, 0b101, 0b110, 0b101, 0b101]
		"L": return [0b100, 0b100, 0b100, 0b100, 0b111]
		"M": return [0b101, 0b111, 0b111, 0b101, 0b101]
		"N": return [0b101, 0b111, 0b111, 0b101, 0b101]
		"O": return [0b010, 0b101, 0b101, 0b101, 0b010]
		"P": return [0b110, 0b101, 0b110, 0b100, 0b100]
		"Q": return [0b010, 0b101, 0b101, 0b110, 0b011]
		"R": return [0b110, 0b101, 0b110, 0b101, 0b101]
		"S": return [0b011, 0b100, 0b010, 0b001, 0b110]
		"T": return [0b111, 0b010, 0b010, 0b010, 0b010]
		"U": return [0b101, 0b101, 0b101, 0b101, 0b010]
		"V": return [0b101, 0b101, 0b101, 0b010, 0b010]
		"W": return [0b101, 0b101, 0b111, 0b111, 0b101]
		"X": return [0b101, 0b101, 0b010, 0b101, 0b101]
		"Y": return [0b101, 0b101, 0b010, 0b010, 0b010]
		"Z": return [0b111, 0b001, 0b010, 0b100, 0b111]
		"0": return [0b010, 0b101, 0b101, 0b101, 0b010]
		"1": return [0b010, 0b110, 0b010, 0b010, 0b111]
		"6": return [0b011, 0b100, 0b111, 0b101, 0b010]
		_: return [0b000, 0b000, 0b010, 0b000, 0b000]


func _draw_spectators(s: float, color: Color, seed_val: int) -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_val

	# Bleacher / grandstand base
	draw_rect(Rect2(-s * 0.6, -s * 0.1, s * 1.2, s * 0.4), Color(0.45, 0.42, 0.38))

	# Individual spectators as small colored circles
	var crowd_count: int = rng.randi_range(6, 12)
	var crowd_colors: Array[Color] = [
		Color(0.9, 0.2, 0.2), Color(0.2, 0.5, 0.9), Color(0.9, 0.9, 0.2),
		Color(0.2, 0.8, 0.3), Color(0.9, 0.5, 0.1), Color(0.8, 0.2, 0.8),
		Color(1, 1, 1), Color(0.1, 0.1, 0.1),
	]

	for i in range(crowd_count):
		var cx: float = rng.randf_range(-s * 0.5, s * 0.5)
		var cy: float = rng.randf_range(-s * 0.3, -s * 0.05)
		var person_color: Color = crowd_colors[rng.randi() % crowd_colors.size()]
		# Head
		draw_circle(Vector2(cx, cy - 4), 3.0, Color(0.85, 0.7, 0.55))
		# Body (shirt)
		draw_rect(Rect2(cx - 3, cy - 1, 6, 8), person_color)


func _draw_oil_stain(s: float, color: Color, seed_val: int) -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_val

	# Irregular dark splatter
	var points: PackedVector2Array = PackedVector2Array()
	var verts: int = rng.randi_range(8, 14)
	for i in range(verts):
		var angle: float = (float(i) / float(verts)) * TAU + rng.randf_range(-0.3, 0.3)
		var r: float = s * rng.randf_range(0.3, 1.0)
		points.append(Vector2(cos(angle) * r, sin(angle) * r))
	draw_colored_polygon(points, color)
