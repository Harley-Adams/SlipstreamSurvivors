extends Node

## UpgradeManager - Autoload singleton managing the upgrade pool and selection.

signal upgrades_offered(choices: Array)
signal upgrade_selected(upgrade_id: String, new_level: int)

# Active upgrades for current run: { upgrade_id: current_level }
var active_upgrades: Dictionary = {}

# Available upgrade definitions
var upgrade_pool: Array[Dictionary] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_init_upgrade_pool()


func _init_upgrade_pool() -> void:
	# Phase 1 placeholder upgrades — will be replaced by .tres resources later
	upgrade_pool = [
		{
			"id": "bullet_damage",
			"display_name": "Armor Piercing",
			"description": "+5 bullet damage",
			"category": "weapon",
			"max_level": 5,
			"stat_modifiers": {"bullet_damage": 5},
			"weight": 1.0,
		},
		{
			"id": "fire_rate",
			"display_name": "Rapid Fire",
			"description": "Faster shooting",
			"category": "weapon",
			"max_level": 5,
			"stat_modifiers": {"shoot_interval": -0.04},
			"weight": 1.0,
		},
		{
			"id": "bullet_count",
			"display_name": "Multi Shot",
			"description": "+1 bullet per shot",
			"category": "weapon",
			"max_level": 3,
			"stat_modifiers": {"bullet_count": 1},
			"weight": 0.7,
		},
		{
			"id": "gunner_range",
			"display_name": "Eagle Eye",
			"description": "+50 gunner range",
			"category": "gunner",
			"max_level": 5,
			"stat_modifiers": {"gunner_range": 50},
			"weight": 1.0,
		},
		{
			"id": "max_speed",
			"display_name": "Turbo",
			"description": "+40 max speed",
			"category": "vehicle",
			"max_level": 5,
			"stat_modifiers": {"max_speed": 40},
			"weight": 1.0,
		},
		{
			"id": "max_hp",
			"display_name": "Reinforced",
			"description": "+20 max HP",
			"category": "vehicle",
			"max_level": 5,
			"stat_modifiers": {"max_hp": 20},
			"weight": 1.0,
		},
		{
			"id": "magnet_radius",
			"display_name": "Magnet",
			"description": "+30 pickup radius",
			"category": "utility",
			"max_level": 5,
			"stat_modifiers": {"magnet_radius": 30},
			"weight": 0.8,
		},
		{
			"id": "xp_bonus",
			"display_name": "XP Boost",
			"description": "+10% XP gain",
			"category": "utility",
			"max_level": 5,
			"stat_modifiers": {"xp_multiplier": 0.1},
			"weight": 0.8,
		},
	]


func reset_for_run() -> void:
	active_upgrades.clear()


func get_random_choices(count: int = 3) -> Array:
	var available: Array = []
	for upgrade in upgrade_pool:
		var current_level: int = active_upgrades.get(upgrade["id"], 0)
		if current_level < upgrade["max_level"]:
			available.append(upgrade)

	# Weighted random selection
	available.shuffle()
	var choices: Array = []
	for upgrade in available:
		if choices.size() >= count:
			break
		choices.append(upgrade)

	return choices


func apply_upgrade(upgrade_id: String) -> void:
	var current_level: int = active_upgrades.get(upgrade_id, 0)
	active_upgrades[upgrade_id] = current_level + 1
	upgrade_selected.emit(upgrade_id, current_level + 1)


func get_stat_bonus(stat_name: String) -> float:
	var total: float = 0.0
	for upgrade in upgrade_pool:
		var level: int = active_upgrades.get(upgrade["id"], 0)
		if level > 0 and upgrade["stat_modifiers"].has(stat_name):
			total += upgrade["stat_modifiers"][stat_name] * level
	return total
