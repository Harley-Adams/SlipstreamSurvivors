extends Area3D

## EnemyBullet - Enemy projectile moving on XZ plane in 3D.

var _direction: Vector3 = Vector3.ZERO
var _speed: float = 300.0
var _damage: float = 8.0
var _lifetime: float = 3.0


func _ready() -> void:
	body_entered.connect(_on_body_entered)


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

	if abs(position.x) > 1600 or abs(position.z) > 1600:
		queue_free()


func _on_body_entered(body: Node) -> void:
	if body.is_in_group("player_vehicle"):
		GameManager.take_damage(_damage)
		SFXManager.play("player_hit", -6.0)
		VFXManager.screen_shake(0.25)
		VFXManager.spawn_damage_number(_damage, body.global_position + Vector3(0, 15, 0), Color(1.0, 0.3, 0.3), true)
		queue_free()
