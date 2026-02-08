extends Node3D

## DeathEffect - Spawns small 3D cubes that fly outward and fade.

var _particles: Array[MeshInstance3D] = []
var _velocities: Array[Vector3] = []
var _lifetime: float = 0.4


func setup(pos: Vector3, color: Color, size_mult: float = 1.0) -> void:
	global_position = pos
	var count: int = int(6 * size_mult)
	var particle_size: float = 4.0 * size_mult

	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = Vector3(particle_size, particle_size, particle_size)
	mesh.material = mat

	for _i in range(count):
		var p: MeshInstance3D = MeshInstance3D.new()
		p.mesh = mesh
		add_child(p)
		_particles.append(p)

		var angle: float = randf() * TAU
		var speed: float = randf_range(80.0, 200.0) * size_mult
		var up_speed: float = randf_range(40.0, 120.0)
		_velocities.append(Vector3(cos(angle) * speed, up_speed, sin(angle) * speed))


func _process(delta: float) -> void:
	_lifetime -= delta
	if _lifetime <= 0:
		queue_free()
		return

	var alpha: float = _lifetime / 0.4
	for i in range(_particles.size()):
		var p: MeshInstance3D = _particles[i]
		_velocities[i].y -= 300.0 * delta  # Gravity
		p.position += _velocities[i] * delta
		p.scale = Vector3.ONE * alpha

		var mat: StandardMaterial3D = p.mesh.material as StandardMaterial3D
		if mat:
			mat.albedo_color.a = alpha
