extends Area2D

## PickupMagnet - Detects XP gems entering the magnet radius and pulls them in.


func _ready() -> void:
	area_entered.connect(_on_area_entered)


func _on_area_entered(area: Area2D) -> void:
	if area.is_in_group("pickups") and area.has_method("start_magnet"):
		area.start_magnet(get_parent())
