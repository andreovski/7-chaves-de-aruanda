class_name BossObsessorCalunga
extends Enemy
## Chefe do slice: o Obsessor da Calunga, um espírito obsessor que tomou a primeira chave.
## Fase 1: investida, salto com onda de choque e rajada de projéteis.
## Fase 2 (abaixo de 50% da vida): mais rápido, onda dupla e rajada maior.

signal phase_changed(phase: int)

enum S { DORMANT, DECIDE, CHARGE_WINDUP, CHARGE, SLAM_WINDUP, SLAM_AIR, VOLLEY_WINDUP, REST }

const KEY_ID := "calunga"

var phase := 1

var _s := S.DORMANT
var _t := 0.0
var _rest_time := 0.8
var _last_attack := S.DECIDE
var _landed_wave := false


func _init() -> void:
	display_name = "Obsessor da Calunga"
	max_health = 700
	size = Vector2(120, 160)
	axe_drop = 40
	stagger_resist = 1.0
	body_color = Color("4b2a3a")


func activate() -> void:
	if _s == S.DORMANT:
		_go(S.REST)
		_rest_time = 1.0


func is_active() -> bool:
	return _s != S.DORMANT


func is_telegraphing() -> bool:
	return _s in [S.CHARGE_WINDUP, S.SLAM_WINDUP, S.VOLLEY_WINDUP]


func _go(s: S) -> void:
	_s = s
	_t = 0.0


func _speed_mult() -> float:
	return 1.3 if phase == 2 else 1.0


func take_damage(amount: int, tint: Color) -> void:
	super(amount, tint)
	if not dead and phase == 1 and health * 2 <= max_health:
		phase = 2
		Juice.flash(Color(0.8, 0.1, 0.2, 0.4))
		Juice.shake(0.7)
		phase_changed.emit(phase)


func _ai(delta: float) -> void:
	var p := get_player()
	if p == null:
		return
	_t += delta * _speed_mult()
	match _s:
		S.DORMANT:
			velocity.x = 0.0
		S.REST:
			velocity.x = move_toward(velocity.x, 0.0, 2400.0 * delta)
			if _t >= _rest_time:
				_go(S.DECIDE)
		S.DECIDE:
			face_player()
			var options := [S.CHARGE_WINDUP, S.SLAM_WINDUP, S.VOLLEY_WINDUP]
			options.erase(_last_attack)
			var pick: S = options.pick_random()
			_last_attack = pick
			_go(pick)
		S.CHARGE_WINDUP:
			velocity.x = 0.0
			face_player()
			if _t >= 0.65:
				spawn_attack(Vector2(110, 140), Vector2(40, -80), 18, 520.0, 1.4)
				_go(S.CHARGE)
		S.CHARGE:
			velocity.x = facing * 640.0 * _speed_mult()
			if (_t > 0.15 and is_on_wall()) or _t >= 1.3:
				clear_attacks()
				Juice.shake(0.4)
				velocity.x = -facing * 200.0
				_rest(0.9)
		S.SLAM_WINDUP:
			velocity.x = 0.0
			face_player()
			if _t >= 0.45:
				var air_time := 0.75
				var dx := clampf(p.global_position.x - global_position.x, -700.0, 700.0)
				velocity = Vector2(dx / air_time, -900.0)
				_landed_wave = false
				_go(S.SLAM_AIR)
		S.SLAM_AIR:
			if _t > 0.15 and is_on_floor() and not _landed_wave:
				_landed_wave = true
				velocity.x = 0.0
				spawn_attack(Vector2(200, 40), Vector2(0, -20), 16, 420.0, 0.12)
				_shockwave()
				if phase == 2:
					get_tree().create_timer(0.35, false).timeout.connect(_shockwave)
				Juice.shake(0.6)
				_rest(0.8)
		S.VOLLEY_WINDUP:
			velocity.x = 0.0
			face_player()
			if _t >= 0.55:
				_volley(p)
				_rest(0.9)


func _rest(time: float) -> void:
	_rest_time = time / _speed_mult()
	_go(S.REST)


## Duas ondas pelo chão, uma para cada lado.
func _shockwave() -> void:
	if dead:
		return
	for d in [-1.0, 1.0]:
		var wave := shoot(
			global_position + Vector2(d * 70.0, -24.0), Vector2(d, 0.0), 560.0, 12, Vector2(40, 40)
		)
		wave.color = Color("c46bff")


## Leque de projéteis mirados em Benedito.
func _volley(p: Player) -> void:
	var count := 5 if phase == 2 else 3
	var base_dir := (p.global_position + Vector2(0, -40) - center()).normalized()
	for i in count:
		var spread := deg_to_rad(12.0) * (i - (count - 1) / 2.0)
		shoot(center(), base_dir.rotated(spread), 540.0, 10)


func _on_died() -> void:
	Juice.flash(Color(1.0, 0.95, 0.8, 0.8), 0.6)
	Juice.shake(0.8)


func _draw_body(col: Color) -> void:
	draw_rect(Rect2(-size.x / 2.0, -size.y, size.x, size.y), col)
	# "Chifres" de palha queimada para diferenciar do resto.
	draw_colored_polygon(
		PackedVector2Array(
			[Vector2(-50, -size.y), Vector2(-36, -size.y - 30), Vector2(-24, -size.y)]
		),
		col.darkened(0.3)
	)
	draw_colored_polygon(
		PackedVector2Array([Vector2(24, -size.y), Vector2(36, -size.y - 30), Vector2(50, -size.y)]),
		col.darkened(0.3)
	)
	draw_rect(Rect2(facing * 30.0 - 8.0, -size.y + 30.0, 16.0, 10.0), Color("ff3b3b"))
