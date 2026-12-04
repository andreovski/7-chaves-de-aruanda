class_name Hitbox
extends Area2D
## Área que causa dano enquanto está ativa.
## Golpes normais acertam cada alvo uma vez por ativação.
## Perigos (espinhos) usam repeat_interval para acertar de novo depois de um tempo.

signal hit_landed(hurtbox: Hurtbox)

var source: Node = null
var damage := 0
var knockback := 0.0
## 1 ou -1 força a direção do empurrão. 0 calcula pela posição do alvo.
var direction := 0.0
var repeat_interval := 0.0
## Tags aplicadas no alvo: [{"tag": String, "duration": float}]
var statuses: Array = []
var active := false
## Só acerta alvos cujo centro está à frente de quem ataca (golpes corpo a corpo).
var front_only := false

var _hit_this_activation: Array[Hurtbox] = []
var _cooldowns: Dictionary = {}


func _init() -> void:
	monitoring = true
	monitorable = false
	collision_layer = 0
	collision_mask = 0


func activate() -> void:
	active = true
	_hit_this_activation.clear()


func deactivate() -> void:
	active = false


func _physics_process(delta: float) -> void:
	for key in _cooldowns.keys():
		_cooldowns[key] -= delta
		if _cooldowns[key] <= 0.0:
			_cooldowns.erase(key)
	if not active:
		return
	for area in get_overlapping_areas():
		var hurtbox := area as Hurtbox
		if hurtbox == null or hurtbox.get_parent() == source:
			continue
		if front_only and _is_behind(hurtbox):
			continue
		if repeat_interval > 0.0:
			if _cooldowns.has(hurtbox):
				continue
			_cooldowns[hurtbox] = repeat_interval
		else:
			if hurtbox in _hit_this_activation:
				continue
			_hit_this_activation.append(hurtbox)
		var dir := direction
		if dir == 0.0:
			dir = signf(hurtbox.global_position.x - global_position.x)
			if dir == 0.0:
				dir = 1.0
		(
			hurtbox
			. receive(
				{
					"damage": damage,
					"knockback": knockback,
					"direction": dir,
					"source": source,
					"statuses": statuses,
				}
			)
		)
		hit_landed.emit(hurtbox)


func _is_behind(hurtbox: Hurtbox) -> bool:
	var origin := source as Node2D
	if origin == null or direction == 0.0:
		return false
	return (hurtbox.global_position.x - origin.global_position.x) * direction < 0.0
