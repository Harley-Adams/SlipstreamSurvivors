extends Node

## VFXManager - Autoload for spawning visual effects (particles, numbers, etc.)

var _death_effect_script: GDScript = preload("res://scripts/effects/death_effect.gd")
var _damage_number_script: GDScript = preload("res://scripts/effects/damage_number.gd")
var _xp_pop_script: GDScript = preload("res://scripts/effects/xp_pop.gd")


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func spawn_death_effect(pos: Vector2, color: Color, size: float = 1.0) -> void:
	var effect: Node2D = Node2D.new()
	effect.set_script(_death_effect_script)
	_get_effects_container().add_child(effect)
	effect.setup(pos, color, size)


func spawn_damage_number(value: float, pos: Vector2, color: Color = Color.WHITE, big: bool = false) -> void:
	var num: Node2D = Node2D.new()
	num.set_script(_damage_number_script)
	_get_effects_container().add_child(num)
	num.setup(value, pos, color, big)


func spawn_xp_pop(amount: int, pos: Vector2) -> void:
	var pop: Node2D = Node2D.new()
	pop.set_script(_xp_pop_script)
	_get_effects_container().add_child(pop)
	pop.setup(amount, pos)


func screen_shake(amount: float = 0.3) -> void:
	var cameras: Array[Node] = get_tree().get_nodes_in_group("screen_shake")
	for cam in cameras:
		if cam.has_method("shake"):
			cam.shake(amount)


func _get_effects_container() -> Node:
	# Try to use the projectiles container (exists in game scene, not paused)
	var container: Node = get_tree().get_first_node_in_group("projectiles_container")
	if container:
		return container
	# Fallback to current scene
	return get_tree().current_scene
