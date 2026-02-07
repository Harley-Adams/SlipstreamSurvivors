extends Area2D

## XP Gem - Collectible that gives XP when the player drives over it.

@export var xp_value: int = 3
@export var magnet_speed: float = 400.0
@export var base_float_speed: float = 30.0
@export var gem_color: Color = Color(0.2, 0.8, 1.0, 1)

var _being_magnetized: bool = false
var _target: Node2D = null

# Visual bobbing
var _bob_offset: float = 0.0


func _ready() -> void:
	add_to_group("pickups")
	_bob_offset = randf() * TAU # Random start phase for bobbing

	# Apply gem color
	var sprite_node: Polygon2D = get_node_or_null("Sprite") as Polygon2D
	if sprite_node:
		sprite_node.color = gem_color

	# Scale gem size based on value
	if xp_value >= 8:
		scale = Vector2(1.5, 1.5)
	elif xp_value >= 4:
		scale = Vector2(1.2, 1.2)


func _process(delta: float) -> void:
	# Bob up and down slightly
	_bob_offset += delta * 3.0
	var child_sprite = get_node_or_null("Sprite")
	if child_sprite:
		child_sprite.position.y = sin(_bob_offset) * 3.0

	# If being pulled toward player
	if _being_magnetized and _target and is_instance_valid(_target):
		var direction: Vector2 = (_target.global_position - global_position).normalized()
		var dist: float = global_position.distance_to(_target.global_position)
		# Speed up as we get closer
		var pull_speed: float = magnet_speed * (1.0 + (100.0 / max(dist, 1.0)))
		global_position += direction * pull_speed * delta

		if dist < 20.0:
			_collect()


func start_magnet(target: Node2D) -> void:
	_being_magnetized = true
	_target = target


func _collect() -> void:
	var xp_multiplier: float = 1.0 + UpgradeManager.get_stat_bonus("xp_multiplier")
	var bonus_xp: int = int(UpgradeManager.get_stat_bonus("gem_bonus_xp"))
	var effective_xp: int = int(ceil((xp_value + bonus_xp) * xp_multiplier))
	VFXManager.spawn_xp_pop(effective_xp, global_position)
	GameManager.add_xp(effective_xp)
	queue_free()


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player_vehicle"):
		_collect()
