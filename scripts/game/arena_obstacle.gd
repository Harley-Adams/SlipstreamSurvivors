extends StaticBody2D

## ArenaObstacle - A physics obstacle that blocks the player vehicle.
## Enemies walk through these (they don't mask layer 6).
## Drawn procedurally as colored shapes.

var obstacle_type: String = "rock"
var obstacle_size: float = 25.0
var obstacle_color: Color = Color(0.55, 0.45, 0.35, 1)
var _rng_seed: int = 0


func setup(type: String, size: float, color: Color, pos: Vector2) -> void:
	obstacle_type = type
	obstacle_size = size
	obstacle_color = color
	global_position = pos
	_rng_seed = hash(pos)

	# Set collision - same layer as arena walls
	collision_layer = 32 # Layer 6 = arena_walls
	collision_mask = 0 # Obstacles don't move, no need to detect

	_build_collision()
	queue_redraw()


func _build_collision() -> void:
	var shape: CollisionShape2D = CollisionShape2D.new()

	match obstacle_type:
		"cactus":
			var circle: CircleShape2D = CircleShape2D.new()
			circle.radius = obstacle_size * 0.4
			shape.shape = circle
		"rock":
			var circle: CircleShape2D = CircleShape2D.new()
			circle.radius = obstacle_size * 0.45
			shape.shape = circle
		"tire_barrier":
			var rect: RectangleShape2D = RectangleShape2D.new()
			rect.size = Vector2(obstacle_size * 1.8, obstacle_size * 0.8)
			shape.shape = rect
		"barrier":
			var rect: RectangleShape2D = RectangleShape2D.new()
			rect.size = Vector2(obstacle_size * 2.0, obstacle_size * 0.6)
			shape.shape = rect
		_:
			var circle: CircleShape2D = CircleShape2D.new()
			circle.radius = obstacle_size * 0.4
			shape.shape = circle

	add_child(shape)


func _draw() -> void:
	match obstacle_type:
		"cactus":
			_draw_cactus()
		"rock":
			_draw_rock()
		"tire_barrier":
			_draw_tire_barrier()
		"barrier":
			_draw_concrete_barrier()


func _draw_cactus() -> void:
	var s: float = obstacle_size
	var green: Color = obstacle_color
	var dark_green: Color = green.darkened(0.3)
	var highlight: Color = green.lightened(0.2)

	# Main trunk
	draw_rect(Rect2(-s * 0.15, -s * 0.8, s * 0.3, s * 0.9), green)
	# Left arm
	draw_rect(Rect2(-s * 0.5, -s * 0.6, s * 0.35, s * 0.15), green)
	draw_rect(Rect2(-s * 0.5, -s * 0.6, s * 0.15, s * 0.4), green)
	# Right arm
	draw_rect(Rect2(s * 0.15, -s * 0.35, s * 0.35, s * 0.15), green)
	draw_rect(Rect2(s * 0.35, -s * 0.65, s * 0.15, s * 0.45), green)
	# Outlines
	draw_rect(Rect2(-s * 0.15, -s * 0.8, s * 0.3, s * 0.9), dark_green, false, 1.5)
	# Highlight stripe on trunk
	draw_line(Vector2(s * 0.05, -s * 0.75), Vector2(s * 0.05, s * 0.05), highlight, 1.0)
	# Shadow at base
	_draw_oval(Vector2(s * 0.1, s * 0.15), Vector2(s * 0.4, s * 0.12), Color(0, 0, 0, 0.2))


func _draw_rock() -> void:
	var s: float = obstacle_size
	var base: Color = obstacle_color
	var dark: Color = base.darkened(0.25)
	var light: Color = base.lightened(0.2)

	# Irregular rock shape using polygon
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = _rng_seed
	var points: PackedVector2Array = PackedVector2Array()
	var num_verts: int = rng.randi_range(6, 9)
	for i in range(num_verts):
		var angle: float = (float(i) / float(num_verts)) * TAU
		var radius: float = s * 0.5 * rng.randf_range(0.6, 1.0)
		points.append(Vector2(cos(angle), sin(angle)) * radius)

	draw_colored_polygon(points, base)
	draw_polyline(points, dark, 2.0)
	# Close the outline
	if points.size() > 1:
		draw_line(points[points.size() - 1], points[0], dark, 2.0)

	# Highlight on top-left
	if points.size() > 2:
		draw_line(points[0], points[1], light, 1.5)

	# Shadow
	_draw_oval(Vector2(s * 0.1, s * 0.35), Vector2(s * 0.45, s * 0.12), Color(0, 0, 0, 0.15))


func _draw_tire_barrier() -> void:
	var s: float = obstacle_size
	var tire_color: Color = obstacle_color
	var rim_color: Color = Color(0.3, 0.3, 0.3, 1)
	var highlight: Color = Color(0.25, 0.25, 0.25, 1)

	# Draw multiple tires stacked horizontally
	var count: int = 3
	var tire_r: float = s * 0.3
	var spacing: float = tire_r * 1.6
	var start_x: float = - spacing * float(count - 1) * 0.5

	for i in range(count):
		var cx: float = start_x + float(i) * spacing
		# Outer tire
		draw_circle(Vector2(cx, 0), tire_r, tire_color)
		# Inner rim
		draw_circle(Vector2(cx, 0), tire_r * 0.45, rim_color)
		# Highlight arc
		draw_arc(Vector2(cx, 0), tire_r * 0.7, -PI * 0.8, -PI * 0.3, 8, highlight, 1.5)

	# Shadow underneath
	_draw_oval(Vector2(0, tire_r * 0.8), Vector2(spacing * 1.5, tire_r * 0.3), Color(0, 0, 0, 0.15))


func _draw_concrete_barrier() -> void:
	var s: float = obstacle_size
	var base: Color = obstacle_color
	var dark: Color = base.darkened(0.2)
	var stripe_color: Color = Color(0.9, 0.3, 0.1, 1) # Orange-red warning stripe

	# Main barrier body (jersey barrier shape)
	var w: float = s * 1.0
	var h: float = s * 0.35

	# Base (wider)
	draw_rect(Rect2(-w, -h * 0.3, w * 2.0, h * 0.8), base)
	# Top (narrower)
	draw_rect(Rect2(-w * 0.8, -h, w * 1.6, h * 0.7), base)
	# Red/white warning stripes
	var stripe_w: float = w * 0.3
	var stripe_count: int = 4
	for i in range(stripe_count):
		var sx: float = -w + float(i) * (w * 2.0 / float(stripe_count))
		if i % 2 == 0:
			draw_rect(Rect2(sx, -h * 0.25, stripe_w, h * 0.5), stripe_color)

	# Outline
	draw_rect(Rect2(-w, -h * 0.3, w * 2.0, h * 0.8), dark, false, 1.5)
	draw_rect(Rect2(-w * 0.8, -h, w * 1.6, h * 0.7), dark, false, 1.5)


## Helper: draw oval via polygon approximation (renamed to avoid Godot 4.6 built-in conflict)
func _draw_oval(center: Vector2, radii: Vector2, color: Color) -> void:
	var points: PackedVector2Array = PackedVector2Array()
	var segments: int = 16
	for i in range(segments + 1):
		var angle: float = (float(i) / float(segments)) * TAU
		points.append(center + Vector2(cos(angle) * radii.x, sin(angle) * radii.y))
	draw_colored_polygon(points, color)
