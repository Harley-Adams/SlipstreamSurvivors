extends Node

## UpgradeManager - Autoload singleton managing the upgrade pool and selection.

signal upgrades_offered(choices: Array)
signal upgrade_selected(upgrade_id: String, new_level: int)

# Active upgrades for current run: { upgrade_id: current_level }
var active_upgrades: Dictionary = {}

# Available upgrade definitions
var upgrade_pool: Array[Dictionary] = []

# Category colors for UI
const CATEGORY_COLORS: Dictionary = {
	"weapon": Color(1.0, 0.4, 0.3),
	"gunner": Color(0.9, 0.7, 0.2),
	"vehicle": Color(0.3, 0.7, 1.0),
	"utility": Color(0.4, 0.9, 0.5),
}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_init_upgrade_pool()


func _init_upgrade_pool() -> void:
	upgrade_pool = [
		# === WEAPON (red) ===
		{
			"id": "bullet_damage",
			"display_name": "Armor Piercing",
			"description": "+5 bullet damage per level",
			"category": "weapon",
			"max_level": 5,
			"stat_modifiers": {"bullet_damage": 5},
			"weight": 1.0,
		},
		{
			"id": "fire_rate",
			"display_name": "Rapid Fire",
			"description": "Shoot 15% faster",
			"category": "weapon",
			"max_level": 5,
			"stat_modifiers": {"shoot_interval": - 0.04},
			"weight": 1.0,
		},
		{
			"id": "bullet_count",
			"display_name": "Multi Shot",
			"description": "+1 bullet per volley",
			"category": "weapon",
			"max_level": 3,
			"stat_modifiers": {"bullet_count": 1},
			"weight": 0.6,
		},
		{
			"id": "piercing",
			"display_name": "Piercing Rounds",
			"description": "Bullets pierce +1 enemy",
			"category": "weapon",
			"max_level": 3,
			"stat_modifiers": {"bullet_pierce": 1},
			"weight": 0.5,
		},
		{
			"id": "bullet_size",
			"display_name": "Heavy Caliber",
			"description": "Bigger bullets, larger hitbox",
			"category": "weapon",
			"max_level": 3,
			"stat_modifiers": {"bullet_scale": 0.3},
			"weight": 0.7,
		},
		{
			"id": "bullet_speed",
			"display_name": "Velocity Rounds",
			"description": "+100 bullet speed",
			"category": "weapon",
			"max_level": 3,
			"stat_modifiers": {"bullet_speed": 100},
			"weight": 0.8,
		},
		# === GUNNER (yellow) ===
		{
			"id": "gunner_range",
			"display_name": "Eagle Eye",
			"description": "+50 targeting range",
			"category": "gunner",
			"max_level": 5,
			"stat_modifiers": {"gunner_range": 50},
			"weight": 1.0,
		},
		{
			"id": "turret_speed",
			"display_name": "Quick Aim",
			"description": "Turret rotates 20% faster",
			"category": "gunner",
			"max_level": 3,
			"stat_modifiers": {"turret_rotation_speed": 1.0},
			"weight": 0.8,
		},
		{
			"id": "accuracy",
			"display_name": "Sharpshooter",
			"description": "Tighter aim tolerance",
			"category": "gunner",
			"max_level": 3,
			"stat_modifiers": {"accuracy_bonus": - 0.03},
			"weight": 0.7,
		},
		# === VEHICLE (blue) ===
		{
			"id": "max_speed",
			"display_name": "Turbo",
			"description": "+40 top speed",
			"category": "vehicle",
			"max_level": 5,
			"stat_modifiers": {"max_speed": 40},
			"weight": 1.0,
		},
		{
			"id": "max_hp",
			"display_name": "Reinforced",
			"description": "+25 max HP (heals too)",
			"category": "vehicle",
			"max_level": 5,
			"stat_modifiers": {"max_hp": 25},
			"weight": 1.0,
		},
		{
			"id": "handling",
			"display_name": "Power Steering",
			"description": "+0.4 turn speed",
			"category": "vehicle",
			"max_level": 3,
			"stat_modifiers": {"turn_speed": 0.4},
			"weight": 0.8,
		},
		{
			"id": "armor",
			"display_name": "Plated Armor",
			"description": "Reduce damage taken by 8%",
			"category": "vehicle",
			"max_level": 5,
			"stat_modifiers": {"damage_reduction": 0.08},
			"weight": 0.7,
		},
		{
			"id": "regen",
			"display_name": "Repair Nanites",
			"description": "Regenerate 1 HP/sec",
			"category": "vehicle",
			"max_level": 3,
			"stat_modifiers": {"hp_regen": 1.0},
			"weight": 0.5,
		},
		# === UTILITY (green) ===
		{
			"id": "magnet_radius",
			"display_name": "Magnet",
			"description": "+30 pickup radius",
			"category": "utility",
			"max_level": 5,
			"stat_modifiers": {"magnet_radius": 30},
			"weight": 0.9,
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
		{
			"id": "gem_value",
			"display_name": "Gem Appraiser",
			"description": "+1 base XP from gems",
			"category": "utility",
			"max_level": 3,
			"stat_modifiers": {"gem_bonus_xp": 1},
			"weight": 0.6,
		},
	]


func reset_for_run() -> void:
	active_upgrades.clear()


func get_random_choices(count: int = 3) -> Array:
	# Build list of available (not maxed) upgrades
	var available: Array = []
	var total_weight: float = 0.0
	for upgrade in upgrade_pool:
		var current_level: int = active_upgrades.get(upgrade["id"], 0)
		if current_level < upgrade["max_level"]:
			available.append(upgrade)
			total_weight += upgrade["weight"]

	if available.is_empty():
		return []

	# Weighted random selection without replacement
	var choices: Array = []
	var remaining: Array = available.duplicate()
	var remaining_weight: float = total_weight

	for _i in range(min(count, remaining.size())):
		var roll: float = randf() * remaining_weight
		var cumulative: float = 0.0
		for j in range(remaining.size()):
			cumulative += remaining[j]["weight"]
			if roll <= cumulative:
				choices.append(remaining[j])
				remaining_weight -= remaining[j]["weight"]
				remaining.remove_at(j)
				break

	return choices


func apply_upgrade(upgrade_id: String) -> void:
	var current_level: int = active_upgrades.get(upgrade_id, 0)
	active_upgrades[upgrade_id] = current_level + 1
	upgrade_selected.emit(upgrade_id, current_level + 1)

	# Handle special upgrade effects
	if upgrade_id == "max_hp":
		# Heal when picking up max HP
		var bonus: float = 25.0
		GameManager.player_max_hp += bonus
		GameManager.heal(bonus)


func get_stat_bonus(stat_name: String) -> float:
	var total: float = 0.0
	for upgrade in upgrade_pool:
		var level: int = active_upgrades.get(upgrade["id"], 0)
		if level > 0 and upgrade["stat_modifiers"].has(stat_name):
			total += upgrade["stat_modifiers"][stat_name] * level
	return total


func get_category_color(category: String) -> Color:
	return CATEGORY_COLORS.get(category, Color.WHITE)
