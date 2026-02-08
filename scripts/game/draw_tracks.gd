extends Node2D

## DrawTracks - Draws dark asphalt road strips across the arena.


func _draw() -> void:
	var paths: Array = get_meta("paths", []) as Array
	var track_color: Color = get_meta("track_color", Color(0.3, 0.28, 0.25)) as Color
	var edge_color: Color = track_color.lightened(0.15)

	for path_data in paths:
		var start: Vector2 = path_data["start"] as Vector2
		var end_pt: Vector2 = path_data["end"] as Vector2
		var width: float = path_data["width"] as float

		# Main road surface
		draw_line(start, end_pt, track_color, width)
		# Road edges (lighter)
		draw_line(start, end_pt, edge_color, width + 6.0)
		# Re-draw main on top of edges
		draw_line(start, end_pt, track_color, width - 2.0)

		# Center line dashes (yellow)
		_draw_dashed_line(start, end_pt, Color(0.85, 0.75, 0.2, 0.5), 2.0, 20.0, 15.0)


func _draw_dashed_line(from: Vector2, to: Vector2, color: Color, width: float, dash_length: float, gap_length: float) -> void:
	var dir: Vector2 = (to - from)
	var total_length: float = dir.length()
	if total_length < 1.0:
		return
	var unit: Vector2 = dir / total_length
	var traveled: float = 0.0
	var drawing: bool = true

	while traveled < total_length:
		var segment_length: float = dash_length if drawing else gap_length
		segment_length = min(segment_length, total_length - traveled)

		if drawing:
			var seg_start: Vector2 = from + unit * traveled
			var seg_end: Vector2 = from + unit * (traveled + segment_length)
			draw_line(seg_start, seg_end, color, width)

		traveled += segment_length
		drawing = not drawing
