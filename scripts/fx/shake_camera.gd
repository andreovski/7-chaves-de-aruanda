class_name ShakeCamera
extends Camera2D
## Câmera que treme com "trauma" (0 a 1). O tremor cresce com trauma².

@export var max_offset := Vector2(12, 8)
@export var decay := 2.5

var trauma := 0.0


func _ready() -> void:
	add_to_group("camera")


func add_trauma(amount: float) -> void:
	trauma = minf(trauma + amount, 1.0)


func _process(delta: float) -> void:
	trauma = maxf(trauma - decay * delta, 0.0)
	var s := trauma * trauma
	offset = Vector2(
		randf_range(-1.0, 1.0) * max_offset.x * s, randf_range(-1.0, 1.0) * max_offset.y * s
	)
