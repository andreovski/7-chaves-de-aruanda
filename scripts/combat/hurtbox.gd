class_name Hurtbox
extends Area2D
## Área que pode receber golpes. O dono escuta o sinal `hurt`
## e decide o que fazer (ignorar durante i-frames, perder vida etc.).

signal hurt(hit: Dictionary)


func _init() -> void:
	monitoring = false
	monitorable = true
	collision_layer = 0
	collision_mask = 0


## hit = { damage: int, knockback: float, direction: float, source: Node }
func receive(hit: Dictionary) -> void:
	hurt.emit(hit)
