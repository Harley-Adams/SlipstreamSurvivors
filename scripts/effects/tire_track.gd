extends Node2D

## TireTrack - Leaves fading tire marks behind the vehicle when drifting.

@export var track_interval: float = 0.03  # Seconds between track marks
@export var track_lifetime: float = 2.0
@export var track_color: Color = Color(0.1, 0.12, 0.08, 0.3)
@export var min_drift_threshold: float = 0.3  # Min lateral velocity ratio to leave marks

var _timer: float = 0.0
var _marks: Array[Dictionary] = []  # { pos, rot, age }


func _process(delta: float) -> void:
	if not GameManager.is_running:
		return

	var vehicle: CharacterBody2D = get_parent() as CharacterBody2D
	if not vehicle:
		return

	# Clean expired marks
	var i: int = _marks.size() - 1
	while i >= 0:
		_marks[i]["age"] += delta
		if _marks[i]["age"] >= track_lifetime:
			_marks.remove_at(i)
		i -= 1

	# Check if vehicle is drifting
	var forward: Vector2 = Vector2.UP.rotated(vehicle.rotation)
	var speed: float = vehicle.velocity.length()
	if speed < 30.0:
		return

	var vel_dir: Vector2 = vehicle.velocity.normalized()
	var lateral: float = abs(forward.cross(vel_dir))

	_timer -= delta
	if lateral > min_drift_threshold and _timer <= 0.0:
		# Add marks at wheel positions (rear left and rear right)
		var rear_left: Vector2 = vehicle.global_position + Vector2(-10, 20).rotated(vehicle.rotation)
		var rear_right: Vector2 = vehicle.global_position + Vector2(10, 20).rotated(vehicle.rotation)
		_marks.append({"pos": rear_left, "rot": vehicle.rotation, "age": 0.0})
		_marks.append({"pos": rear_right, "rot": vehicle.rotation, "age": 0.0})
		_timer = track_interval

	queue_redraw()


func _draw() -> void:
	for mark in _marks:
		var alpha: float = (1.0 - mark["age"] / track_lifetime) * track_color.a
		var c: Color = track_color
		c.a = alpha
		# Draw small rectangle rotated at the mark position (in local coords relative to this node)
		var local_pos: Vector2 = mark["pos"] - global_position
		var rot: float = mark["rot"]
		# Draw a small dash
		var half: Vector2 = Vector2(2, 4)
		var points: PackedVector2Array = PackedVector2Array([
			local_pos + Vector2(-half.x, -half.y).rotated(rot),
			local_pos + Vector2(half.x, -half.y).rotated(rot),
			local_pos + Vector2(half.x, half.y).rotated(rot),
			local_pos + Vector2(-half.x, half.y).rotated(rot),
		])
		draw_colored_polygon(points, c)
