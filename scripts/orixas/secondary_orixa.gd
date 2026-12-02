class_name SecondaryOrixa
extends RefCounted
## Base do Orixá secundário: até 2 skills ativas com recarga.

var display_name := ""
var skill_names: Array[String] = []
var cooldowns: Array[float] = []

var _timers: Array[float] = []


func setup() -> void:
	_timers.resize(cooldowns.size())
	_timers.fill(0.0)


func skill_count() -> int:
	return cooldowns.size()


func tick(delta: float) -> void:
	for i in _timers.size():
		_timers[i] = maxf(_timers[i] - delta, 0.0)


## 1 = pronta, 0 = acabou de ser usada.
func ready_ratio(i: int) -> float:
	if i >= cooldowns.size() or cooldowns[i] <= 0.0:
		return 1.0
	return 1.0 - _timers[i] / cooldowns[i]


func can_use(i: int) -> bool:
	return i < cooldowns.size() and _timers[i] <= 0.0


func try_use(i: int, player: Player) -> bool:
	if not can_use(i):
		return false
	_timers[i] = cooldowns[i]
	_use(i, player)
	return true


func _use(_i: int, _player: Player) -> void:
	pass
