extends Label3D

## DamageNumber - Floating 3D text that rises and fades out.


func setup(amount: float, pos: Vector3, color: Color, is_player: bool = false) -> void:
	global_position = pos
	text = str(int(amount))
	modulate = color
	font_size = 32 if not is_player else 40
	billboard = BaseMaterial3D.BILLBOARD_ENABLED
	no_depth_test = true
	render_priority = 10
	outline_size = 8
	outline_modulate = Color(0, 0, 0, 0.8)

	# Slight random horizontal offset
	global_position.x += randf_range(-8, 8)
	global_position.z += randf_range(-8, 8)

	# Animate: float up and fade out
	var tween: Tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "global_position:y", global_position.y + 40.0, 0.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(self, "modulate:a", 0.0, 0.6).set_delay(0.2)
	tween.chain().tween_callback(queue_free)
