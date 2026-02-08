extends Node

## VFXManager - Autoload for spawning 3D visual effects (damage numbers, death particles, etc.).

var _effects_container: Node = null
var _death_effect_script: GDScript = preload("res://scripts/effects/death_effect.gd")
var _damage_number_script: GDScript = preload("res://scripts/effects/damage_number.gd")
var _xp_pop_script: GDScript = preload("res://scripts/effects/xp_pop.gd")


func _get_effects_container() -> Node:
	if _effects_container and is_instance_valid(_effects_container):
		return _effects_container
	_effects_container = get_tree().get_first_node_in_group("projectiles_container")
	return _effects_container


func spawn_death_effect(pos: Vector3, color: Color, size_mult: float = 1.0) -> void:
	var container: Node = _get_effects_container()
	if not container:
		return
	var effect: Node3D = Node3D.new()
	effect.set_script(_death_effect_script)
	container.add_child(effect)
	effect.setup(pos, color, size_mult)


func spawn_damage_number(amount: float, pos: Vector3, color: Color, is_player: bool = false) -> void:
	var container: Node = _get_effects_container()
	if not container:
		return
	var label: Label3D = Label3D.new()
	label.set_script(_damage_number_script)
	container.add_child(label)
	label.setup(amount, pos, color, is_player)


func spawn_xp_pop(amount: int, pos: Vector3) -> void:
	var container: Node = _get_effects_container()
	if not container:
		return
	var label: Label3D = Label3D.new()
	label.set_script(_xp_pop_script)
	container.add_child(label)
	label.setup(amount, pos)


func screen_shake(amount: float = 0.3) -> void:
	var cameras: Array[Node] = get_tree().get_nodes_in_group("screen_shake")
	for cam in cameras:
		if cam.has_method("shake"):
			cam.shake(amount)
