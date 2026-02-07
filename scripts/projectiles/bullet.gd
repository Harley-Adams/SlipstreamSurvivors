extends Area2D

## Bullet - Projectile fired by the gunner. Supports piercing and scaling.

var direction: Vector2 = Vector2.UP
var speed: float = 800.0
var damage: float = 10.0
var lifetime: float = 2.0
var pierce_remaining: int = 0 # 0 = destroy on first hit
var _age: float = 0.0
var _hit_enemies: Array[Node2D] = []


func setup(dir: Vector2, spd: float, dmg: float) -> void:
	direction = dir.normalized()
	speed = spd
	damage = dmg
	rotation = direction.angle() + PI / 2.0

	# Apply upgrade bonuses
	var speed_bonus: float = UpgradeManager.get_stat_bonus("bullet_speed")
	speed += speed_bonus

	var scale_bonus: float = UpgradeManager.get_stat_bonus("bullet_scale")
	if scale_bonus > 0:
		scale += Vector2(scale_bonus, scale_bonus)

	pierce_remaining = int(UpgradeManager.get_stat_bonus("bullet_pierce"))


func _physics_process(delta: float) -> void:
	position += direction * speed * delta
	_age += delta
	if _age >= lifetime:
		queue_free()


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("enemies") and body.has_method("take_damage"):
		# Skip enemies we already pierced through
		if body in _hit_enemies:
			return
		body.take_damage(damage)
		_hit_enemies.append(body)

		# Bullet impact shake (tiny)
		VFXManager.screen_shake(0.05)

		if pierce_remaining <= 0:
			queue_free()
		else:
			pierce_remaining -= 1
