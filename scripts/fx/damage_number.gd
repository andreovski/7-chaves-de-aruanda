class_name DamageNumber
extends Label
## Número de dano que sobe e some.

var color := Color.WHITE


static func spawn(
	parent: Node, world_position: Vector2, amount: int, tint: Color = Color.WHITE
) -> void:
	var n := DamageNumber.new()
	n.text = str(amount)
	n.color = tint
	# O pai é a sala, que fica na origem: posição local = posição no mundo.
	n.position = world_position + Vector2(-40, -16) + Vector2(randf_range(-8, 8), 0)
	parent.add_child(n)


func _ready() -> void:
	z_index = 10
	size = Vector2(80, 28)
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_theme_font_size_override("font_size", 22)
	add_theme_color_override("font_color", color)
	add_theme_color_override("font_outline_color", Color.BLACK)
	add_theme_constant_override("outline_size", 6)
	var tw := create_tween()
	(
		tw
		. tween_property(self, "position:y", position.y - 36.0, 0.5)
		. set_trans(Tween.TRANS_QUAD)
		. set_ease(Tween.EASE_OUT)
	)
	tw.parallel().tween_property(self, "modulate:a", 0.0, 0.3).set_delay(0.25)
	tw.tween_callback(queue_free)
