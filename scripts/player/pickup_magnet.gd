extends Area3D

## PickupMagnet - Detects XP gems entering the magnet radius and pulls them in (3D).


func _ready() -> void:
	area_entered.connect(_on_area_entered)


func _on_area_entered(area: Area3D) -> void:
	if area.is_in_group("pickups") and area.has_method("start_magnet"):
		area.start_magnet(get_parent())
