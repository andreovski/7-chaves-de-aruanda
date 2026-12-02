class_name Obsessor
extends Enemy
## Inimigo à distância. Mantém distância de Benedito e atira projéteis mirados.

enum S { IDLE, POSITION, WINDUP }

var speed := 110.0
var aggro_range := 760.0
var keep_min := 260.0
var keep_max := 460.0
var windup_time := 0.55
var cooldown := 1.8

var _s := S.IDLE
var _t := 0.0
var _cool := 0.6


func _init() -> void:
	display_name = "Obsessor"
	max_health = 40
	size = Vector2(40, 76)
	axe_drop = 5
	body_color = Color("4a5f8a")


func is_telegraphing() -> bool:
	return _s == S.WINDUP


func _on_staggered() -> void:
	_s = S.POSITION
	_cool = maxf(_cool, 0.6)


func _ai(delta: float) -> void:
	var p := get_player()
	if p == null:
		return
	_t += delta
	_cool = maxf(_cool - delta, 0.0)
	var to := p.global_position - global_position
	var dist := to.length()
	match _s:
		S.IDLE:
			velocity.x = 0.0
			if dist < aggro_range:
				_s = S.POSITION
		S.POSITION:
			face_player()
			var dx := absf(to.x)
			if dx > keep_max:
				velocity.x = facing * speed
			elif dx < keep_min:
				velocity.x = -facing * speed
			else:
				velocity.x = 0.0
			if is_on_wall():
				velocity.x = 0.0
			if _cool <= 0.0 and dist < aggro_range:
				_s = S.WINDUP
				_t = 0.0
		S.WINDUP:
			velocity.x = 0.0
			face_player()
			if _t >= windup_time:
				var target := p.global_position + Vector2(0, -40)
				shoot(center(), target - center(), 520.0, 10)
				_cool = cooldown
				_s = S.POSITION
