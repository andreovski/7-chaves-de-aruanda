extends Node
## Efeitos de impacto: hit stop (congelar o tempo) e tremida de câmera.

var _hitstop_until_msec := 0


func hit_stop(duration: float, time_scale: float = 0.05) -> void:
	if duration <= 0.0:
		return
	var until := Time.get_ticks_msec() + int(duration * 1000.0)
	if until <= _hitstop_until_msec:
		return
	_hitstop_until_msec = until
	Engine.time_scale = time_scale
	# ignore_time_scale = true: o timer conta em tempo real.
	await get_tree().create_timer(duration, true, false, true).timeout
	if Time.get_ticks_msec() >= _hitstop_until_msec:
		Engine.time_scale = 1.0


func shake(amount: float) -> void:
	var cam := get_tree().get_first_node_in_group("camera")
	if cam != null and cam.has_method("add_trauma"):
		cam.add_trauma(amount)


func reset() -> void:
	_hitstop_until_msec = 0
	Engine.time_scale = 1.0
