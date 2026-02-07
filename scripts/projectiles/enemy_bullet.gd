extends Area2D

## EnemyBullet - Projectile fired by Spitter enemies. Damages the player.

var direction: Vector2 = Vector2.UP
var speed: float = 300.0
var damage: float = 8.0
var lifetime: float = 3.0
var _age: float = 0.0


func setup(dir: Vector2, spd: float, dmg: float) -> void:
	direction = dir.normalized()
	speed = spd
	damage = dmg
	rotation = direction.angle() + PI / 2.0


func _physics_process(delta: float) -> void:
	position += direction * speed * delta
	_age += delta
	if _age >= lifetime:
		queue_free()


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player_vehicle"):
		GameManager.take_damage(damage)
		queue_free()
