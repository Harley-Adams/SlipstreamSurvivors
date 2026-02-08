extends Label3D

## XPPop - Floating "+X XP" text that rises and fades.


func setup(amount: int, pos: Vector3) -> void:
	global_position = pos
	text = "+%d XP" % amount
	modulate = Color(0.3, 1.0, 0.5, 1.0)
	font_size = 24
	billboard = BaseMaterial3D.BILLBOARD_ENABLED
	no_depth_test = true
	render_priority = 10
	outline_size = 6
	outline_modulate = Color(0, 0, 0, 0.6)

	var tween: Tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "global_position:y", global_position.y + 30.0, 0.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(self, "modulate:a", 0.0, 0.5).set_delay(0.15)
	tween.chain().tween_callback(queue_free)
