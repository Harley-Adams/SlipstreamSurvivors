extends Node3D

## ArenaDecorator - Builds 3D arena decorations: roads, obstacles, decorations, curbs.

const ARENA_HALF: float = 1500.0
const WALL_OFFSET: float = 1520.0


func build(theme: ArenaTheme) -> void:
	_clear_children()
	_build_ground_patches(theme)
	_build_track_paths(theme)
	_build_obstacles(theme)
	_build_decorations(theme)
	_build_curbs(theme)


func _clear_children() -> void:
	for child in get_children():
		child.queue_free()


func _build_ground_patches(theme: ArenaTheme) -> void:
	# Create dark sand patches scattered on the arena floor
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = theme.ground_color_alt

	for _i in range(20):
		var patch: MeshInstance3D = MeshInstance3D.new()
		var box: BoxMesh = BoxMesh.new()
		var sx: float = randf_range(80.0, 250.0)
		var sz: float = randf_range(80.0, 250.0)
		box.size = Vector3(sx, 0.1, sz)
		box.material = mat
		patch.mesh = box
		patch.position = Vector3(
			randf_range(-ARENA_HALF + 100, ARENA_HALF - 100),
			0.02,
			randf_range(-ARENA_HALF + 100, ARENA_HALF - 100)
		)
		patch.rotation.y = randf() * TAU
		add_child(patch)


func _build_track_paths(theme: ArenaTheme) -> void:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = theme.track_color

	for path_data: Dictionary in theme.track_paths:
		var start: Vector2 = path_data["start"]
		var end: Vector2 = path_data["end"]
		var width: float = path_data["width"]

		# Convert 2D coords to 3D (x stays x, y becomes z)
		var from_3d: Vector3 = Vector3(start.x, 0.05, start.y)
		var to_3d: Vector3 = Vector3(end.x, 0.05, end.y)
		var center: Vector3 = (from_3d + to_3d) / 2.0
		var length: float = from_3d.distance_to(to_3d)
		var dir: Vector3 = (to_3d - from_3d).normalized()

		var road: MeshInstance3D = MeshInstance3D.new()
		var box: BoxMesh = BoxMesh.new()
		box.size = Vector3(width, 0.08, length)
		box.material = mat
		road.mesh = box
		road.position = center

		# Rotate to align with direction
		if dir.length() > 0.01:
			road.rotation.y = atan2(dir.x, dir.z)

		add_child(road)


func _build_obstacles(theme: ArenaTheme) -> void:
	for obs_data: Dictionary in theme.obstacles:
		var obs_type: String = obs_data["type"]
		var count: int = obs_data["count"]
		var size_min: float = obs_data["size_min"]
		var size_max: float = obs_data["size_max"]
		var color: Color = obs_data["color"]

		for _i in range(count):
			var pos: Vector3 = _random_arena_position()
			# Don't place too close to center (player spawn)
			if pos.length() < 150.0:
				continue

			var size: float = randf_range(size_min, size_max)
			var obstacle: StaticBody3D = _create_obstacle(obs_type, size, color)
			obstacle.position = pos
			add_child(obstacle)


func _create_obstacle(type: String, size: float, color: Color) -> StaticBody3D:
	var body: StaticBody3D = StaticBody3D.new()
	body.collision_layer = 32  # Layer 6: arena_walls
	body.collision_mask = 0

	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color

	var mesh_instance: MeshInstance3D = MeshInstance3D.new()
	var col_shape: CollisionShape3D = CollisionShape3D.new()

	match type:
		"cactus":
			# Tall green cylinder
			var cyl: CylinderMesh = CylinderMesh.new()
			cyl.top_radius = size * 0.3
			cyl.bottom_radius = size * 0.4
			cyl.height = size * 1.5
			cyl.material = mat
			mesh_instance.mesh = cyl
			mesh_instance.position.y = size * 0.75

			var shape: CylinderShape3D = CylinderShape3D.new()
			shape.radius = size * 0.4
			shape.height = size * 1.5
			col_shape.shape = shape
			col_shape.position.y = size * 0.75

		"rock":
			# Irregular-ish box
			var box: BoxMesh = BoxMesh.new()
			box.size = Vector3(size, size * 0.6, size * 0.8)
			box.material = mat
			mesh_instance.mesh = box
			mesh_instance.position.y = size * 0.3
			mesh_instance.rotation.y = randf() * TAU

			var shape: BoxShape3D = BoxShape3D.new()
			shape.size = Vector3(size, size * 0.6, size * 0.8)
			col_shape.shape = shape
			col_shape.position.y = size * 0.3

		"tire_barrier":
			# Short dark stack
			var box: BoxMesh = BoxMesh.new()
			box.size = Vector3(size, size * 0.8, size)
			box.material = mat
			mesh_instance.mesh = box
			mesh_instance.position.y = size * 0.4

			var shape: BoxShape3D = BoxShape3D.new()
			shape.size = Vector3(size, size * 0.8, size)
			col_shape.shape = shape
			col_shape.position.y = size * 0.4

		"barrier", _:
			# Concrete barrier - long and low
			var box: BoxMesh = BoxMesh.new()
			box.size = Vector3(size * 1.5, size * 0.5, size * 0.6)
			box.material = mat
			mesh_instance.mesh = box
			mesh_instance.position.y = size * 0.25
			mesh_instance.rotation.y = randf() * TAU

			var shape: BoxShape3D = BoxShape3D.new()
			shape.size = Vector3(size * 1.5, size * 0.5, size * 0.6)
			col_shape.shape = shape
			col_shape.position.y = size * 0.25

	body.add_child(mesh_instance)
	body.add_child(col_shape)
	return body


func _build_decorations(theme: ArenaTheme) -> void:
	for dec_data: Dictionary in theme.decorations:
		var dec_type: String = dec_data["type"]
		var count: int = dec_data["count"]
		var size_min: float = dec_data["size_min"]
		var size_max: float = dec_data["size_max"]
		var color: Color = dec_data["color"]

		for _i in range(count):
			var pos: Vector3 = _random_arena_position()
			var size: float = randf_range(size_min, size_max)
			var decoration: MeshInstance3D = _create_decoration(dec_type, size, color)
			decoration.position = pos
			add_child(decoration)


func _create_decoration(type: String, size: float, color: Color) -> MeshInstance3D:
	var mesh_instance: MeshInstance3D = MeshInstance3D.new()
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color

	match type:
		"cone":
			# Traffic cone
			var cyl: CylinderMesh = CylinderMesh.new()
			cyl.top_radius = size * 0.15
			cyl.bottom_radius = size * 0.4
			cyl.height = size
			cyl.material = mat
			mesh_instance.mesh = cyl
			mesh_instance.position.y = size * 0.5

		"pebble":
			var box: BoxMesh = BoxMesh.new()
			box.size = Vector3(size, size * 0.4, size * 0.8)
			box.material = mat
			mesh_instance.mesh = box
			mesh_instance.position.y = size * 0.2

		"billboard":
			var box: BoxMesh = BoxMesh.new()
			box.size = Vector3(size * 1.5, size, 3.0)
			box.material = mat
			mesh_instance.mesh = box
			mesh_instance.position.y = size * 0.8
			# Place near walls
			mesh_instance.position = _random_wall_position()
			mesh_instance.position.y = size * 0.8

		"spectators":
			# Small cluster of colored boxes
			var box: BoxMesh = BoxMesh.new()
			box.size = Vector3(size, size * 0.5, size * 0.3)
			box.material = mat
			mesh_instance.mesh = box
			mesh_instance.position.y = size * 0.25

		"oil_stain", _:
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			var box: BoxMesh = BoxMesh.new()
			box.size = Vector3(size, 0.05, size)
			box.material = mat
			mesh_instance.mesh = box
			mesh_instance.position.y = 0.03

	return mesh_instance


func _build_curbs(theme: ArenaTheme) -> void:
	var stripe_width: float = theme.wall_stripe_width
	var num_stripes: int = int(ARENA_HALF * 2.0 / stripe_width)

	for side in range(4):
		for i in range(num_stripes):
			var color: Color = theme.wall_color_a if i % 2 == 0 else theme.wall_color_b
			var mat: StandardMaterial3D = StandardMaterial3D.new()
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.albedo_color = color

			var curb: MeshInstance3D = MeshInstance3D.new()
			var box: BoxMesh = BoxMesh.new()
			box.size = Vector3(stripe_width, 6.0, 20.0)
			box.material = mat
			curb.mesh = box

			var offset: float = -ARENA_HALF + i * stripe_width + stripe_width * 0.5

			match side:
				0:  # Top (-Z)
					curb.position = Vector3(offset, 3.0, -WALL_OFFSET)
				1:  # Bottom (+Z)
					curb.position = Vector3(offset, 3.0, WALL_OFFSET)
				2:  # Left (-X)
					curb.position = Vector3(-WALL_OFFSET, 3.0, offset)
					curb.rotation.y = PI / 2.0
				3:  # Right (+X)
					curb.position = Vector3(WALL_OFFSET, 3.0, offset)
					curb.rotation.y = PI / 2.0

			add_child(curb)


func _random_arena_position() -> Vector3:
	return Vector3(
		randf_range(-ARENA_HALF + 80, ARENA_HALF - 80),
		0,
		randf_range(-ARENA_HALF + 80, ARENA_HALF - 80)
	)


func _random_wall_position() -> Vector3:
	var side: int = randi() % 4
	match side:
		0:
			return Vector3(randf_range(-ARENA_HALF, ARENA_HALF), 0, -ARENA_HALF + 30)
		1:
			return Vector3(randf_range(-ARENA_HALF, ARENA_HALF), 0, ARENA_HALF - 30)
		2:
			return Vector3(-ARENA_HALF + 30, 0, randf_range(-ARENA_HALF, ARENA_HALF))
		_:
			return Vector3(ARENA_HALF - 30, 0, randf_range(-ARENA_HALF, ARENA_HALF))
