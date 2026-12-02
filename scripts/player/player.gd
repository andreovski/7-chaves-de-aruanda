class_name Player
extends CharacterBody2D
## Benedito. Etapa 2 do MVP: movimento, dash, combo do Orixá primário (Omolu),
## skills do secundário (Exu das Almas ou Oxóssi), cargas de cura e suprema.
## A origem do nó fica nos pés. Todos os valores de ajuste aparecem no Inspector.

signal health_changed(current: int, maximum: int)
signal dash_charges_changed(current: int, maximum: int)
signal died
signal axe_changed(amount: int)

enum State { NORMAL, DASH, ATTACK, HURT, DEAD, SKILL }

## Corpo de colisão. A arte do Benedito terá cerca de 96 px de altura.
const BODY_SIZE := Vector2(28, 80)

## Combo da arma do Orixá primário. Os valores ficam em scripts/orixas/omolu.gd.
const COMBO := Omolu.XAXARA

@export_group("Movimento")
@export var run_speed := 300.0
@export var ground_accel := 2800.0
@export var ground_friction := 3600.0
@export var air_accel := 1800.0
@export var air_friction := 1000.0

@export_group("Pulo")
## Altura máxima do pulo em pixels.
@export var jump_height := 128.0
## Tempo até o topo do pulo, em segundos.
@export var time_to_apex := 0.35
@export var fall_gravity_multiplier := 1.6
## Quanto da velocidade sobra ao soltar o pulo cedo.
@export var jump_cut_multiplier := 0.45
@export var max_fall_speed := 840.0
@export var coyote_time := 0.1
@export var jump_buffer_time := 0.12

@export_group("Dash")
@export var dash_speed := 760.0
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
@export var hurt_knockback := Vector2(320, -280)

@export_group("Cura")
@export var max_heal_charges := 2
## Fração da vida máxima recuperada por carga.
@export var heal_ratio := 0.4
@export var heal_time := 0.35

var state: State = State.NORMAL
var facing := 1.0
var health := 0
var dash_charges := 0

var heal_charges := 0
## Moeda da run. Perde tudo na morte (GDD seção 5).
var axe := 0
var ultimate_charge := 0.0
var secondary: SecondaryOrixa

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
var _skill_lock := 0.0
var _secondaries: Array[SecondaryOrixa] = []
var _secondary_index := 0


func _ready() -> void:
	add_to_group("player")
	z_index = 1
	_gravity = 2.0 * jump_height / (time_to_apex * time_to_apex)
	_jump_velocity = -2.0 * jump_height / time_to_apex

	collision_layer = 0
	collision_mask = 0
	set_collision_layer_value(2, true)
	set_collision_mask_value(1, true)
	floor_snap_length = 8.0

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
	hurt_rect.size = BODY_SIZE - Vector2(4, 8)
	hurt_shape.shape = hurt_rect
	hurt_shape.position = Vector2(0, -BODY_SIZE.y / 2.0)
	hurtbox.add_child(hurt_shape)
	add_child(hurtbox)
	hurtbox.hurt.connect(_on_hurt)

	hitbox = Hitbox.new()
	hitbox.source = self
	hitbox.front_only = true
	hitbox.set_collision_mask_value(5, true)
	var hit_shape := CollisionShape2D.new()
	_hitbox_shape = RectangleShape2D.new()
	hit_shape.shape = _hitbox_shape
	hitbox.add_child(hit_shape)
	add_child(hitbox)
	hitbox.hit_landed.connect(_on_hit_landed)

	health = max_health
	dash_charges = max_dash_charges
	heal_charges = max_heal_charges
	_secondaries = [ExuDasAlmas.new()]
	if SaveData.is_unlocked("oxossi"):
		_secondaries.append(Oxossi.new())
	secondary = _secondaries[0]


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
		State.SKILL:
			_state_skill(delta)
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
		return
	if Input.is_action_just_pressed("skill_1"):
		secondary.try_use(0, self)
	elif Input.is_action_just_pressed("skill_2"):
		secondary.try_use(1, self)
	elif Input.is_action_just_pressed("heal"):
		_try_heal()
	elif Input.is_action_just_pressed("ultimate"):
		_try_ultimate()
	elif Input.is_action_just_pressed("swap_secondary"):
		_swap_secondary()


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
	hitbox.statuses = step.get("statuses", [])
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
	secondary.tick(delta)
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
	add_ultimate(float(step["damage"]))


func _on_hurt(hit: Dictionary) -> void:
	if state == State.DEAD or _invuln > 0.0:
		return
	var amount: int = hit["damage"]
	var dir: float = hit["direction"]
	health = maxi(health - amount, 0)
	health_changed.emit(health, max_health)
	DamageNumber.spawn(
		get_parent(),
		global_position + Vector2(0, -BODY_SIZE.y - 12),
		amount,
		Color(1.0, 0.45, 0.45)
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


# --- Skills, cura e suprema --------------------------------------------------


func _state_skill(delta: float) -> void:
	_apply_gravity(delta)
	if is_on_floor():
		velocity.x = move_toward(velocity.x, 0.0, ground_friction * delta)
	if _state_time >= _skill_lock:
		_change_state(State.NORMAL)


func _lock_in_skill(duration: float) -> void:
	_skill_lock = duration
	_change_state(State.SKILL)


func add_ultimate(amount: float) -> void:
	ultimate_charge = minf(ultimate_charge + amount, Omolu.ULTIMATE_COST)


## Estalo das Almas (Exu): empurrão em área em volta de Benedito.
func skill_burst(radius: float, damage: int, knockback: float, tint: Color) -> void:
	var circle := CircleShape2D.new()
	circle.radius = radius
	var hb := _spawn_temp_hitbox(circle, Vector2(0, -BODY_SIZE.y / 2.0), 0.1)
	hb.damage = damage
	hb.knockback = knockback
	hb.hit_landed.connect(func(_t: Hurtbox) -> void: add_ultimate(float(damage)))
	var ring := Ring.new()
	ring.radius = radius
	ring.color = tint
	ring.position = global_position + Vector2(0, -BODY_SIZE.y / 2.0)
	get_parent().add_child(ring)
	Juice.shake(0.2)
	_lock_in_skill(0.15)


## Flecha do Caçador (Oxóssi): projétil que aplica uma tag.
func skill_arrow(speed: float, damage: int, tag: String, duration: float) -> void:
	var arrow := Projectile.new()
	arrow.source = self
	arrow.damage = damage
	arrow.knockback = 80.0
	arrow.direction = facing
	arrow.statuses = [{"tag": tag, "duration": duration}]
	arrow.velocity = Vector2(facing * speed, 0.0)
	arrow.color = StatusEffects.color_of(tag)
	arrow.set_collision_mask_value(5, true)
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(24, 8)
	shape.shape = rect
	arrow.add_child(shape)
	arrow.position = global_position + Vector2(facing * 20.0, -48.0)
	arrow.hit_landed.connect(func(_t: Hurtbox) -> void: add_ultimate(float(damage)))
	get_parent().add_child(arrow)
	_lock_in_skill(0.12)


## Salto do Mato (Oxóssi): salto para trás com invulnerabilidade curta.
## launch.x é relativo a quem olha para a direita (negativo = para trás).
func skill_leap(launch: Vector2, iframes: float) -> void:
	velocity = Vector2(launch.x * facing, launch.y)
	_invuln = maxf(_invuln, iframes)
	_spawn_ghost()
	_lock_in_skill(0.25)


func _try_heal() -> void:
	if heal_charges <= 0 or health >= max_health:
		return
	heal_charges -= 1
	var amount := int(round(max_health * heal_ratio))
	health = mini(health + amount, max_health)
	health_changed.emit(health, max_health)
	DamageNumber.spawn(
		get_parent(), global_position + Vector2(0, -BODY_SIZE.y - 12), amount, Color("7bf0a0")
	)
	_lock_in_skill(heal_time)


func _try_ultimate() -> void:
	if ultimate_charge < Omolu.ULTIMATE_COST:
		return
	ultimate_charge = 0.0
	Juice.flash(Color(1.0, 0.95, 0.8, 0.75))
	Juice.hit_stop(0.12)
	Juice.shake(0.6)
	for e in get_tree().get_nodes_in_group("enemies"):
		if not e is Node2D:
			continue
		if (e as Node2D).global_position.distance_to(global_position) > Omolu.ULTIMATE_RADIUS:
			continue
		var dmg := Omolu.ULTIMATE_DAMAGE
		var status: StatusEffects = e.get("status")
		if status != null and status.has(StatusEffects.CONTAMINADO):
			dmg *= 2
		if e.has_method("receive_area_effect"):
			e.receive_area_effect(dmg, "", 0.0)
	_lock_in_skill(0.3)


func add_axe(amount: int) -> void:
	axe += amount
	axe_changed.emit(axe)


func has_secondary(display_name: String) -> bool:
	for s in _secondaries:
		if s.display_name == display_name:
			return true
	return false


## Libera Oxóssi no slot secundário (depois do primeiro chefe) e já equipa.
func unlock_oxossi() -> void:
	SaveData.unlock("oxossi")
	if not has_secondary("Oxóssi"):
		_secondaries.append(Oxossi.new())
	_secondary_index = _secondaries.size() - 1
	secondary = _secondaries[_secondary_index]


func _swap_secondary() -> void:
	_secondary_index = (_secondary_index + 1) % _secondaries.size()
	secondary = _secondaries[_secondary_index]


func _spawn_temp_hitbox(shape: Shape2D, offset: Vector2, lifetime: float) -> Hitbox:
	var hb := Hitbox.new()
	hb.source = self
	hb.set_collision_mask_value(5, true)
	var cs := CollisionShape2D.new()
	cs.shape = shape
	hb.add_child(cs)
	hb.position = offset
	add_child(hb)
	hb.activate()
	get_tree().create_timer(lifetime).timeout.connect(hb.queue_free)
	return hb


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
		State.SKILL:
			col = Color("c9b6ff")
	draw_rect(Rect2(-BODY_SIZE.x / 2.0, -BODY_SIZE.y, BODY_SIZE.x, BODY_SIZE.y), col)
	# "Olho" indica para onde Benedito está virado.
	draw_rect(Rect2(facing * 6.0 - 3.0, -68.0, 6.0, 6.0), Color("1b2a30"))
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


## Anel que se expande (efeito do Estalo das Almas).
class Ring:
	extends Node2D
	var radius := 40.0
	var color := Color.WHITE
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()
		if _t >= 0.25:
			queue_free()

	func _draw() -> void:
		var k := _t / 0.25
		draw_arc(Vector2.ZERO, radius * (0.4 + 0.6 * k), 0.0, TAU, 48, Color(color, 1.0 - k), 4.0)
