class_name Player
extends CharacterBody2D
## Benedito. Etapa 1 do MVP: andar, pular, dash com i-frames e combo de 3 golpes.
## A origem do nó fica nos pés. Todos os valores de ajuste aparecem no Inspector.

signal health_changed(current: int, maximum: int)
signal dash_charges_changed(current: int, maximum: int)
signal died

enum State { NORMAL, DASH, ATTACK, HURT, DEAD }

const BODY_SIZE := Vector2(14, 40)

## Combo de 3 golpes (placeholder até entrar a arma do Omolu).
## Tempos em segundos: startup (preparo), active (hitbox ligada), recovery (fim do golpe).
const COMBO := [
	{
		"damage": 10,
		"startup": 0.06,
		"active": 0.08,
		"recovery": 0.16,
		"size": Vector2(34, 22),
		"offset": Vector2(22, -22),
		"knockback": 120.0,
		"hitstop": 0.05,
		"shake": 0.15,
		"lunge": 60.0
	},
	{
		"damage": 10,
		"startup": 0.06,
		"active": 0.08,
		"recovery": 0.16,
		"size": Vector2(34, 22),
		"offset": Vector2(22, -18),
		"knockback": 120.0,
		"hitstop": 0.05,
		"shake": 0.15,
		"lunge": 60.0
	},
	{
		"damage": 18,
		"startup": 0.10,
		"active": 0.10,
		"recovery": 0.28,
		"size": Vector2(44, 30),
		"offset": Vector2(26, -20),
		"knockback": 260.0,
		"hitstop": 0.09,
		"shake": 0.35,
		"lunge": 120.0
	},
]

@export_group("Movimento")
@export var run_speed := 150.0
@export var ground_accel := 1400.0
@export var ground_friction := 1800.0
@export var air_accel := 900.0
@export var air_friction := 500.0

@export_group("Pulo")
## Altura máxima do pulo em pixels.
@export var jump_height := 64.0
## Tempo até o topo do pulo, em segundos.
@export var time_to_apex := 0.35
@export var fall_gravity_multiplier := 1.6
## Quanto da velocidade sobra ao soltar o pulo cedo.
@export var jump_cut_multiplier := 0.45
@export var max_fall_speed := 420.0
@export var coyote_time := 0.1
@export var jump_buffer_time := 0.12

@export_group("Dash")
@export var dash_speed := 380.0
@export var dash_duration := 0.16
## Invulnerabilidade a partir do início do dash. Um pouco maior que o dash perdoa erros por pouco.
@export var dash_iframes := 0.2
@export var max_dash_charges := 2
@export var dash_recharge_time := 0.9

@export_group("Combate")
## Janela, depois que um golpe termina, para continuar o combo.
@export var combo_grace_time := 0.2

@export_group("Vida")
@export var max_health := 100
@export var hurt_stun_time := 0.25
@export var hurt_iframes := 0.8
@export var hurt_knockback := Vector2(160, -140)

var state: State = State.NORMAL
var facing := 1.0
var health := 0
var dash_charges := 0

var hitbox: Hitbox
var hurtbox: Hurtbox

var _gravity := 0.0
var _jump_velocity := 0.0
var _state_time := 0.0
var _coyote := 0.0
var _jump_buffer := 0.0
var _invuln := 0.0
var _flicker := 0.0
var _dash_recharge := 0.0
var _dash_dir := 1.0
var _ghost_timer := 0.0
var _combo_index := 0
var _combo_grace := 0.0
var _attack_queued := false
var _hitbox_shape: RectangleShape2D


func _ready() -> void:
	add_to_group("player")
	z_index = 1
	_gravity = 2.0 * jump_height / (time_to_apex * time_to_apex)
	_jump_velocity = -2.0 * jump_height / time_to_apex

	collision_layer = 0
	collision_mask = 0
	set_collision_layer_value(2, true)
	set_collision_mask_value(1, true)
	floor_snap_length = 4.0

	var body_shape := CollisionShape2D.new()
	var body_rect := RectangleShape2D.new()
	body_rect.size = BODY_SIZE
	body_shape.shape = body_rect
	body_shape.position = Vector2(0, -BODY_SIZE.y / 2.0)
	add_child(body_shape)

	hurtbox = Hurtbox.new()
	hurtbox.set_collision_layer_value(4, true)
	var hurt_shape := CollisionShape2D.new()
	var hurt_rect := RectangleShape2D.new()
	hurt_rect.size = BODY_SIZE - Vector2(2, 4)
	hurt_shape.shape = hurt_rect
	hurt_shape.position = Vector2(0, -BODY_SIZE.y / 2.0)
	hurtbox.add_child(hurt_shape)
	add_child(hurtbox)
	hurtbox.hurt.connect(_on_hurt)

	hitbox = Hitbox.new()
	hitbox.source = self
	hitbox.set_collision_mask_value(5, true)
	var hit_shape := CollisionShape2D.new()
	_hitbox_shape = RectangleShape2D.new()
	hit_shape.shape = _hitbox_shape
	hitbox.add_child(hit_shape)
	add_child(hitbox)
	hitbox.hit_landed.connect(_on_hit_landed)

	health = max_health
	dash_charges = max_dash_charges


func _physics_process(delta: float) -> void:
	_state_time += delta
	_tick_timers(delta)

	match state:
		State.NORMAL:
			_state_normal(delta)
		State.DASH:
			_state_dash(delta)
		State.ATTACK:
			_state_attack(delta)
		State.HURT:
			_state_hurt(delta)
		State.DEAD:
			_apply_gravity(delta)
			velocity.x = move_toward(velocity.x, 0.0, ground_friction * delta)

	move_and_slide()
	if is_on_floor():
		_coyote = coyote_time
	queue_redraw()


func _process(_delta: float) -> void:
	if _flicker > 0.0:
		modulate.a = 0.35 if int(_flicker * 20.0) % 2 == 0 else 1.0
	else:
		modulate.a = 1.0


# --- Estados -----------------------------------------------------------------


func _state_normal(delta: float) -> void:
	var dir := Input.get_axis("move_left", "move_right")
	if dir != 0.0:
		facing = signf(dir)

	var accel: float
	if is_on_floor():
		accel = ground_accel if dir != 0.0 else ground_friction
	else:
		accel = air_accel if dir != 0.0 else air_friction
	velocity.x = move_toward(velocity.x, dir * run_speed, accel * delta)
	_apply_gravity(delta)

	if _jump_buffer > 0.0 and (is_on_floor() or _coyote > 0.0):
		_jump()
	if Input.is_action_just_released("jump") and velocity.y < 0.0:
		velocity.y *= jump_cut_multiplier

	if Input.is_action_just_pressed("dash") and dash_charges > 0:
		_start_dash(dir)
		return
	if Input.is_action_just_pressed("attack"):
		_start_attack()


func _state_dash(delta: float) -> void:
	velocity = Vector2(_dash_dir * dash_speed, 0.0)
	_ghost_timer -= delta
	if _ghost_timer <= 0.0:
		_ghost_timer = 0.03
		_spawn_ghost()
	if _state_time >= dash_duration:
		velocity.x = _dash_dir * run_speed
		_change_state(State.NORMAL)


func _state_attack(delta: float) -> void:
	var step: Dictionary = COMBO[_combo_index]
	var active_start: float = step["startup"]
	var active_end: float = active_start + float(step["active"])
	var total: float = active_end + float(step["recovery"])

	velocity.x = move_toward(velocity.x, 0.0, ground_friction * 0.5 * delta)
	_apply_gravity(delta)

	if _state_time >= active_start and _state_time < active_end:
		if not hitbox.active:
			var offset: Vector2 = step["offset"]
			hitbox.position = Vector2(offset.x * facing, offset.y)
			hitbox.direction = facing
			hitbox.activate()
	elif hitbox.active:
		hitbox.deactivate()

	if Input.is_action_just_pressed("attack"):
		_attack_queued = true

	if _state_time >= active_end:
		# Depois do golpe sair, o dash cancela a recuperação.
		if Input.is_action_just_pressed("dash") and dash_charges > 0:
			_start_dash(Input.get_axis("move_left", "move_right"))
			return
		if _attack_queued and _combo_index < COMBO.size() - 1:
			_face_input()
			_begin_combo_step(_combo_index + 1)
			return

	if _state_time >= total:
		if _combo_index < COMBO.size() - 1:
			_combo_index += 1
			_combo_grace = combo_grace_time
		else:
			_combo_index = 0
			_combo_grace = 0.0
		_change_state(State.NORMAL)


func _state_hurt(delta: float) -> void:
	_apply_gravity(delta)
	velocity.x = move_toward(velocity.x, 0.0, ground_friction * 0.5 * delta)
	if _state_time >= hurt_stun_time:
		_change_state(State.NORMAL)


# --- Ações -------------------------------------------------------------------


func _jump() -> void:
	velocity.y = _jump_velocity
	_jump_buffer = 0.0
	_coyote = 0.0


func _start_dash(dir: float) -> void:
	dash_charges -= 1
	dash_charges_changed.emit(dash_charges, max_dash_charges)
	_dash_dir = signf(dir) if dir != 0.0 else facing
	facing = _dash_dir
	_invuln = maxf(_invuln, dash_iframes)
	_ghost_timer = 0.0
	_change_state(State.DASH)
	velocity = Vector2(_dash_dir * dash_speed, 0.0)


func _start_attack() -> void:
	_face_input()
	var idx := _combo_index if _combo_grace > 0.0 else 0
	_begin_combo_step(idx)


func _begin_combo_step(idx: int) -> void:
	_combo_index = idx
	_combo_grace = 0.0
	_attack_queued = false
	_change_state(State.ATTACK)
	var step: Dictionary = COMBO[idx]
	_hitbox_shape.size = step["size"]
	hitbox.damage = step["damage"]
	hitbox.knockback = step["knockback"]
	if is_on_floor():
		velocity.x = facing * float(step["lunge"])


func _face_input() -> void:
	var dir := Input.get_axis("move_left", "move_right")
	if dir != 0.0:
		facing = signf(dir)


func _change_state(new_state: State) -> void:
	state = new_state
	_state_time = 0.0
	hitbox.deactivate()


func _apply_gravity(delta: float) -> void:
	var g := _gravity
	if velocity.y > 0.0 or not Input.is_action_pressed("jump"):
		g *= fall_gravity_multiplier
	velocity.y = minf(velocity.y + g * delta, max_fall_speed)


func _tick_timers(delta: float) -> void:
	_coyote = maxf(_coyote - delta, 0.0)
	_jump_buffer = maxf(_jump_buffer - delta, 0.0)
	_invuln = maxf(_invuln - delta, 0.0)
	_flicker = maxf(_flicker - delta, 0.0)
	_combo_grace = maxf(_combo_grace - delta, 0.0)
	if _combo_grace <= 0.0 and state != State.ATTACK:
		_combo_index = 0
	if Input.is_action_just_pressed("jump"):
		_jump_buffer = jump_buffer_time
	if dash_charges < max_dash_charges:
		_dash_recharge += delta
		if _dash_recharge >= dash_recharge_time:
			_dash_recharge = 0.0
			dash_charges += 1
			dash_charges_changed.emit(dash_charges, max_dash_charges)


func is_invulnerable() -> bool:
	return _invuln > 0.0


# --- Dano --------------------------------------------------------------------


func _on_hit_landed(_target: Hurtbox) -> void:
	var step: Dictionary = COMBO[_combo_index]
	Juice.hit_stop(step["hitstop"])
	Juice.shake(step["shake"])


func _on_hurt(hit: Dictionary) -> void:
	if state == State.DEAD or _invuln > 0.0:
		return
	var amount: int = hit["damage"]
	var dir: float = hit["direction"]
	health = maxi(health - amount, 0)
	health_changed.emit(health, max_health)
	DamageNumber.spawn(
		get_parent(), global_position + Vector2(0, -BODY_SIZE.y - 6), amount, Color(1.0, 0.45, 0.45)
	)
	velocity = Vector2(dir * hurt_knockback.x, hurt_knockback.y)
	_invuln = hurt_iframes
	_flicker = hurt_iframes
	Juice.hit_stop(0.08)
	Juice.shake(0.4)
	if health <= 0:
		_change_state(State.DEAD)
		died.emit()
	else:
		_change_state(State.HURT)


# --- Visual (graybox) --------------------------------------------------------


func _draw() -> void:
	var col := Color("e8dcc0")
	match state:
		State.DASH:
			col = Color("5ee7e0")
		State.HURT:
			col = Color("ff6b6b")
		State.DEAD:
			col = Color(0.4, 0.4, 0.4)
	draw_rect(Rect2(-BODY_SIZE.x / 2.0, -BODY_SIZE.y, BODY_SIZE.x, BODY_SIZE.y), col)
	# "Olho" indica para onde Benedito está virado.
	draw_rect(Rect2(facing * 3.0 - 1.5, -34.0, 3.0, 3.0), Color("1b2a30"))
	if hitbox.active:
		var s := _hitbox_shape.size
		draw_rect(Rect2(hitbox.position - s / 2.0, s), Color(1.0, 0.8, 0.3, 0.45))


func _spawn_ghost() -> void:
	var g := Ghost.new()
	g.size = BODY_SIZE
	g.position = global_position
	get_parent().add_child(g)


## Rastro do dash.
class Ghost:
	extends Node2D
	var size := Vector2.ZERO

	func _ready() -> void:
		z_index = 0
		var tw := create_tween()
		tw.tween_property(self, "modulate:a", 0.0, 0.18)
		tw.tween_callback(queue_free)

	func _draw() -> void:
		draw_rect(Rect2(-size.x / 2.0, -size.y, size.x, size.y), Color(0.37, 0.9, 0.88, 0.5))
