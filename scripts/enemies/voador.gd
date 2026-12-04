class_name Voador
extends Enemy
## Inimigo voador. Paira acima de Benedito, prepara e mergulha em linha reta.

enum S { IDLE, HOVER, WINDUP, DIVE, RECOVER }

var speed := 220.0
var aggro_range := 700.0
var hover_height := 240.0
var windup_time := 0.4
var dive_speed := 900.0
var cooldown := 1.2

var _s := S.IDLE
var _t := 0.0
var _cool := 0.5
var _dive_dir := Vector2.DOWN


func _init() -> void:
	display_name = "Voador"
	max_health = 30
	size = Vector2(44, 44)
	axe_drop = 4
	uses_gravity = false
	body_color = Color("8a6a3a")


func is_telegraphing() -> bool:
	return _s == S.WINDUP


func _go(s: S) -> void:
	_s = s
	_t = 0.0


func _on_staggered() -> void:
	_go(S.RECOVER)


func _ai(delta: float) -> void:
	var p := get_player()
	if p == null:
		return
	_t += delta
	_cool = maxf(_cool - delta, 0.0)
	var target_center := p.global_position + Vector2(0, -40)
	match _s:
		S.IDLE:
			velocity = Vector2.ZERO
			if center().distance_to(target_center) < aggro_range:
				_go(S.HOVER)
		S.HOVER:
			face_player()
			var spot := p.global_position + Vector2(0, -hover_height)
			spot.y += sin(Time.get_ticks_msec() * 0.004) * 12.0
			velocity = (spot - global_position).limit_length(speed)
			var dx := absf(p.global_position.x - global_position.x)
			if _cool <= 0.0 and dx < 120.0:
				_go(S.WINDUP)
		S.WINDUP:
			velocity = Vector2(0, -60)
			if _t >= windup_time:
				_dive_dir = (target_center - center()).normalized()
				spawn_attack(Vector2(52, 52), Vector2(0, -22), 12, 260.0, 0.7)
				_go(S.DIVE)
		S.DIVE:
			velocity = _dive_dir * dive_speed
			if _t > 0.08 and (is_on_floor() or is_on_wall() or is_on_ceiling() or _t > 0.7):
				clear_attacks()
				Juice.shake(0.15)
				_go(S.RECOVER)
		S.RECOVER:
			velocity = Vector2(0, -180)
			if _t >= 0.6:
				_cool = cooldown
				_go(S.HOVER)
