extends Area3D

## Bullet - Player projectile that moves in 3D on the XZ plane.

var _direction: Vector3 = Vector3.ZERO
var _speed: float = 800.0
var _damage: float = 10.0
var _pierce_count: int = 0
var _max_pierce: int = 0
var _lifetime: float = 2.0
var _scale_bonus: float = 0.0


func _ready() -> void:
	add_to_group("player_bullets")
	body_entered.connect(_on_body_entered)
	_max_pierce = int(UpgradeManager.get_stat_bonus("bullet_pierce"))
	_scale_bonus = UpgradeManager.get_stat_bonus("bullet_scale")
	if _scale_bonus > 0:
		var s: float = 1.0 + _scale_bonus
		scale = Vector3(s, s, s)


func setup(direction: Vector3, speed: float, damage: float) -> void:
	_direction = direction.normalized()
	_direction.y = 0
	_speed = speed
	_damage = damage


func _physics_process(delta: float) -> void:
	position += _direction * _speed * delta
	position.y = 0

	_lifetime -= delta
	if _lifetime <= 0:
		queue_free()

	# Out of arena bounds check
	if abs(position.x) > 1600 or abs(position.z) > 1600:
		queue_free()


func _on_body_entered(body: Node) -> void:
	if body.has_method("take_damage"):
		body.take_damage(_damage)
		_pierce_count += 1
		if _pierce_count > _max_pierce:
			queue_free()
