class_name Spikes
extends Node2D
## Espinhos no chão. Servem para testar os i-frames do dash: atravesse com dash e não leva dano.
## A origem é o canto esquerdo, na altura do chão.

@export var width := 128.0
@export var damage := 10


func _ready() -> void:
	var hb := Hitbox.new()
	hb.damage = damage
	hb.repeat_interval = 0.5
	hb.set_collision_mask_value(4, true)
	hb.position = Vector2(width / 2.0, -10.0)
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(width, 20.0)
	shape.shape = rect
	hb.add_child(shape)
	add_child(hb)
	hb.activate()


func _draw() -> void:
	var count := int(width / 16.0)
	for i in count:
		var x := i * 16.0
		draw_colored_polygon(
			PackedVector2Array([Vector2(x, 0), Vector2(x + 8.0, -20.0), Vector2(x + 16.0, 0)]),
			Color("c0392b")
		)
