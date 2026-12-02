class_name AlmaSofredora
extends Enemy
## Inimigo corpo a corpo. Persegue, prepara o golpe e avança com uma investida curta.

enum S { IDLE, CHASE, WINDUP, ATTACK, RECOVER }

var speed := 140.0
var aggro_range := 640.0
var attack_range := 90.0
var windup_time := 0.45
var recover_time := 0.7

var _s := S.IDLE
var _t := 0.0


func _init() -> void:
	display_name = "Alma sofredora"
	max_health = 50
	size = Vector2(44, 80)
	axe_drop = 4
	body_color = Color("6f5a7a")


func is_telegraphing() -> bool:
	return _s == S.WINDUP


func _go(s: S) -> void:
	_s = s
	_t = 0.0


func _on_staggered() -> void:
	_go(S.RECOVER)
	_t = recover_time * 0.5


func _ai(delta: float) -> void:
	var p := get_player()
	if p == null:
		return
	_t += delta
	var dx := p.global_position.x - global_position.x
	var dy := absf(p.global_position.y - global_position.y)
	match _s:
		S.IDLE:
			velocity.x = 0.0
			if absf(dx) < aggro_range and dy < 300.0:
				_go(S.CHASE)
		S.CHASE:
			face_player()
			velocity.x = facing * speed
			if absf(dx) < attack_range and dy < 120.0:
				velocity.x = 0.0
				_go(S.WINDUP)
		S.WINDUP:
			velocity.x = 0.0
			if _t >= windup_time:
				velocity.x = facing * 300.0
				spawn_attack(Vector2(72, 60), Vector2(48, -40), 12, 320.0, 0.15)
				_go(S.ATTACK)
		S.ATTACK:
			velocity.x = move_toward(velocity.x, 0.0, 1500.0 * delta)
			if _t >= 0.2:
				_go(S.RECOVER)
		S.RECOVER:
			velocity.x = 0.0
			if _t >= recover_time:
				_go(S.CHASE)
