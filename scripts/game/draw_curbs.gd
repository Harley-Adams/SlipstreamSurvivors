extends Node2D

## DrawCurbs - Draws blue/white striped curb pattern around the arena edges.


func _draw() -> void:
	var extent: float = get_meta("extent", 1500.0) as float
	var color_a: Color = get_meta("wall_color_a", Color(0.2, 0.45, 0.85)) as Color
	var color_b: Color = get_meta("wall_color_b", Color(0.95, 0.95, 0.95)) as Color
	var stripe_w: float = get_meta("stripe_width", 30.0) as float

	var wall_thickness: float = 40.0
	var outer: float = extent + wall_thickness

	# Draw all four walls with alternating stripes
	_draw_curb_wall_h(Vector2(-outer, -outer), Vector2(outer, -extent), stripe_w, color_a, color_b, true)
	_draw_curb_wall_h(Vector2(-outer, extent), Vector2(outer, outer), stripe_w, color_a, color_b, false)
	_draw_curb_wall_v(Vector2(-outer, -outer), Vector2(-extent, outer), stripe_w, color_a, color_b, true)
	_draw_curb_wall_v(Vector2(extent, -outer), Vector2(outer, outer), stripe_w, color_a, color_b, false)

	# Corner fills
	draw_rect(Rect2(-outer, -outer, wall_thickness, wall_thickness), color_a)
	draw_rect(Rect2(extent, -outer, wall_thickness, wall_thickness), color_a)
	draw_rect(Rect2(-outer, extent, wall_thickness, wall_thickness), color_a)
	draw_rect(Rect2(extent, extent, wall_thickness, wall_thickness), color_a)


func _draw_curb_wall_h(top_left: Vector2, bottom_right: Vector2, stripe_w: float, color_a: Color, color_b: Color, _top: bool) -> void:
	# Horizontal wall with vertical stripes
	var full_width: float = bottom_right.x - top_left.x
	var height: float = bottom_right.y - top_left.y
	var num_stripes: int = int(ceil(full_width / stripe_w))

	for i in range(num_stripes):
		var sx: float = top_left.x + float(i) * stripe_w
		var sw: float = min(stripe_w, bottom_right.x - sx)
		var color: Color = color_a if i % 2 == 0 else color_b
		draw_rect(Rect2(sx, top_left.y, sw, height), color)

	# Thin dark border on inner edge
	if _top:
		draw_line(Vector2(top_left.x, bottom_right.y), Vector2(bottom_right.x, bottom_right.y), Color(0.1, 0.1, 0.3, 0.8), 2.0)
	else:
		draw_line(Vector2(top_left.x, top_left.y), Vector2(bottom_right.x, top_left.y), Color(0.1, 0.1, 0.3, 0.8), 2.0)


func _draw_curb_wall_v(top_left: Vector2, bottom_right: Vector2, stripe_w: float, color_a: Color, color_b: Color, _left: bool) -> void:
	# Vertical wall with horizontal stripes
	var width: float = bottom_right.x - top_left.x
	var full_height: float = bottom_right.y - top_left.y
	var num_stripes: int = int(ceil(full_height / stripe_w))

	for i in range(num_stripes):
		var sy: float = top_left.y + float(i) * stripe_w
		var sh: float = min(stripe_w, bottom_right.y - sy)
		var color: Color = color_a if i % 2 == 0 else color_b
		draw_rect(Rect2(top_left.x, sy, width, sh), color)

	# Thin dark border on inner edge
	if _left:
		draw_line(Vector2(bottom_right.x, top_left.y), Vector2(bottom_right.x, bottom_right.y), Color(0.1, 0.1, 0.3, 0.8), 2.0)
	else:
		draw_line(Vector2(top_left.x, top_left.y), Vector2(top_left.x, bottom_right.y), Color(0.1, 0.1, 0.3, 0.8), 2.0)
