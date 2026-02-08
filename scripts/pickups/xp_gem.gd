extends Area3D

## XPGem - Collectible experience gem in 3D. Pulled toward player by magnet.

@export var xp_value: int = 3
@export var gem_color: Color = Color(0.3, 1.0, 0.4, 1)

var _magnet_target: Node3D = null
var _magnet_speed: float = 0.0
var _bob_time: float = 0.0
var _collected: bool = false

@onready var gem_mesh: MeshInstance3D = $GemMesh


func _ready() -> void:
	_bob_time = randf() * TAU
	body_entered.connect(_on_body_entered)

	# Apply gem color
	if gem_mesh:
		var mat: StandardMaterial3D = gem_mesh.get_active_material(0) as StandardMaterial3D
		if mat:
			mat = mat.duplicate() as StandardMaterial3D
			mat.albedo_color = gem_color
			mat.emission_enabled = true
			mat.emission = gem_color
			mat.emission_energy_multiplier = 0.5
			gem_mesh.set_surface_override_material(0, mat)


func _physics_process(delta: float) -> void:
	# Bobbing animation
	_bob_time += delta * 3.0
	position.y = 5.0 + sin(_bob_time) * 3.0

	# Spin
	rotation.y += delta * 2.0

	# Magnet pull
	if _magnet_target and is_instance_valid(_magnet_target):
		_magnet_speed += 800.0 * delta
		var dir: Vector3 = (_magnet_target.global_position - global_position)
		dir.y = 0
		if dir.length() > 2.0:
			position += dir.normalized() * _magnet_speed * delta
		else:
			_collect()


func start_magnet(target: Node3D) -> void:
	if _collected:
		return
	_magnet_target = target
	_magnet_speed = 100.0


func _on_body_entered(body: Node) -> void:
	if body.is_in_group("player_vehicle"):
		_collect()


func _collect() -> void:
	if _collected:
		return
	_collected = true
	var bonus_xp: int = int(UpgradeManager.get_stat_bonus("gem_bonus_xp"))
	var total: int = xp_value + bonus_xp
	GameManager.add_xp(total)
	VFXManager.spawn_xp_pop(total, global_position + Vector3(0, 10, 0))
	SFXManager.play("xp_pickup", -12.0)
	queue_free()
