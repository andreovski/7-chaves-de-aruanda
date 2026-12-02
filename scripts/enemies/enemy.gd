class_name Enemy
extends CharacterBody2D
## Base dos inimigos: vida, tags de status, dano, cambalear, morte e drop de Axé.
## Cada inimigo define seus valores em _init() e implementa _ai(delta).
## Ataques sempre têm preparo visível (telegrafado): o corpo pisca em vermelho e aparece um "!".

signal died(enemy: Enemy)

var display_name := ""
var max_health := 60
var size := Vector2(44, 80)
var axe_drop := 5
var gravity := 2400.0
var uses_gravity := true
var body_color := Color("8a4b5e")
## 0 = cambaleia com qualquer golpe, 1 = nunca cambaleia (chefes).
var stagger_resist := 0.0

var health := 0
var status: StatusEffects
var facing := -1.0
var dead := false

var _flash := 0.0
var _stagger := 0.0
var _attack_hitboxes: Array[Hitbox] = []


func _ready() -> void:
	add_to_group("enemies")
	collision_layer = 0
	collision_mask = 0
	set_collision_layer_value(3, true)
	set_collision_mask_value(1, true)
	if not uses_gravity:
		motion_mode = CharacterBody2D.MOTION_MODE_FLOATING

	var body_shape := CollisionShape2D.new()
	var body_rect := RectangleShape2D.new()
	body_rect.size = size
	body_shape.shape = body_rect
	body_shape.position = Vector2(0, -size.y / 2.0)
	add_child(body_shape)

	var hurtbox := Hurtbox.new()
	hurtbox.set_collision_layer_value(5, true)
	var hurt_shape := CollisionShape2D.new()
	var hurt_rect := RectangleShape2D.new()
	hurt_rect.size = size
	hurt_shape.shape = hurt_rect
	hurt_shape.position = Vector2(0, -size.y / 2.0)
	hurtbox.add_child(hurt_shape)
	add_child(hurtbox)
	hurtbox.hurt.connect(_on_hurt)

	status = StatusEffects.new()
	add_child(status)
	status.status_damage.connect(_on_status_damage)

	health = max_health
	_setup()


# --- Para os inimigos sobrescreverem ------------------------------------------


func _setup() -> void:
	pass


func _ai(_delta: float) -> void:
	pass


## Chamado quando um golpe faz o inimigo cambalear: cancele o ataque em andamento.
func _on_staggered() -> void:
	pass


func _on_died() -> void:
	pass


func is_telegraphing() -> bool:
	return false


# --- Utilidades ---------------------------------------------------------------


func get_player() -> Player:
	return get_tree().get_first_node_in_group("player") as Player


func center() -> Vector2:
	return global_position + Vector2(0, -size.y / 2.0)


func face_player() -> void:
	var p := get_player()
	if p != null:
		var dx := p.global_position.x - global_position.x
		if dx != 0.0:
			facing = signf(dx)


## Hitbox de ataque presa ao inimigo, que some depois de `lifetime` segundos.
func spawn_attack(
	box_size: Vector2, offset: Vector2, damage: int, knockback: float, lifetime: float
) -> Hitbox:
	var hb := Hitbox.new()
	hb.source = self
	hb.damage = damage
	hb.knockback = knockback
	hb.direction = facing
	hb.set_collision_mask_value(4, true)
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = box_size
	cs.shape = rect
	hb.add_child(cs)
	hb.position = Vector2(offset.x * facing, offset.y)
	add_child(hb)
	hb.activate()
	_attack_hitboxes.append(hb)
	get_tree().create_timer(lifetime, false).timeout.connect(_free_attack.bind(hb))
	return hb


func clear_attacks() -> void:
	for hb in _attack_hitboxes:
		if is_instance_valid(hb):
			hb.queue_free()
	_attack_hitboxes.clear()


## Dispara um projétil que fere o jogador.
func shoot(
	from: Vector2, dir: Vector2, speed: float, damage: int, box: Vector2 = Vector2(24, 12)
) -> Projectile:
	var p := Projectile.new()
	p.source = self
	p.damage = damage
	p.knockback = 200.0
	p.velocity = dir.normalized() * speed
	p.color = Color("ff5a5a")
	p.lifetime = 2.5
	p.set_collision_mask_value(4, true)
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = box
	cs.shape = rect
	p.add_child(cs)
	p.position = from
	get_parent().add_child(p)
	return p


func _free_attack(hb: Hitbox) -> void:
	if is_instance_valid(hb):
		hb.queue_free()
	_attack_hitboxes.erase(hb)


# --- Ciclo ----------------------------------------------------------------------


func _physics_process(delta: float) -> void:
	if dead:
		return
	_flash = maxf(_flash - delta, 0.0)
	if uses_gravity:
		velocity.y = minf(velocity.y + gravity * delta, 1000.0)
	if _stagger > 0.0:
		_stagger -= delta
		velocity.x = move_toward(velocity.x, 0.0, 1800.0 * delta)
		if not uses_gravity:
			velocity.y = move_toward(velocity.y, 0.0, 1800.0 * delta)
	else:
		_ai(delta)
	move_and_slide()
	queue_redraw()


# --- Dano -----------------------------------------------------------------------


func _on_hurt(hit: Dictionary) -> void:
	if dead:
		return
	var result := status.process_hit(hit)
	var kb: float = float(result["knockback"]) * (1.0 - stagger_resist)
	var dir: float = result["direction"]
	if kb > 0.0:
		velocity.x = dir * kb
		if uses_gravity and kb > 400.0:
			velocity.y = -240.0
		_stagger = 0.2
		clear_attacks()
		_on_staggered()
	if result["burst"]:
		# Sinergia Marcado + Contaminado: explosão de peste em volta.
		StatusEffects.affect_area(
			get_tree(), global_position, 144.0, self, 12, StatusEffects.CONTAMINADO, 4.0
		)
		Juice.shake(0.3)
	var tint := Color("f2d04b") if result["crit"] else Color.WHITE
	take_damage(int(result["damage"]), tint)


func _on_status_damage(amount: int, tag: String) -> void:
	take_damage(amount, StatusEffects.color_of(tag))


## Chamado por explosões, contágio e pela suprema.
func receive_area_effect(damage: int, tag: String, duration: float) -> void:
	if dead:
		return
	status.apply(tag, duration)
	if damage > 0:
		take_damage(damage, Color("ffe9a8"))


func take_damage(amount: int, tint: Color) -> void:
	if dead:
		return
	health -= amount
	_flash = 0.08
	DamageNumber.spawn(get_parent(), global_position + Vector2(0, -size.y - 12), amount, tint)
	if health <= 0:
		die()


func die() -> void:
	dead = true
	clear_attacks()
	# Contágio: morrer contaminado passa a tag para quem está perto.
	if status.has(StatusEffects.CONTAMINADO):
		StatusEffects.affect_area(
			get_tree(), global_position, 160.0, self, 0, StatusEffects.CONTAMINADO, 4.0
		)
	AxeOrb.spawn_many(get_parent(), center(), axe_drop)
	died.emit(self)
	_on_died()
	queue_free()


# --- Visual (graybox) -----------------------------------------------------------


func _draw() -> void:
	var col := Color.WHITE if _flash > 0.0 else body_color
	if is_telegraphing():
		var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.03)
		col = col.lerp(Color("ff3b3b"), pulse)
	_draw_body(col)
	if stagger_resist < 1.0 and health < max_health:
		var ratio := float(health) / float(max_health)
		draw_rect(Rect2(-28, -size.y - 14, 56, 6), Color(0.1, 0.1, 0.1))
		draw_rect(Rect2(-28, -size.y - 14, 56.0 * ratio, 6), Color("d9534f"))
	var i := 0
	for tag: String in status.active:
		draw_circle(Vector2(-20 + i * 14, -size.y - 26), 5.0, StatusEffects.color_of(tag))
		i += 1
	if is_telegraphing():
		draw_string_outline(
			ThemeDB.fallback_font,
			Vector2(-8, -size.y - 34),
			"!",
			HORIZONTAL_ALIGNMENT_CENTER,
			16,
			32,
			6,
			Color.BLACK
		)
		draw_string(
			ThemeDB.fallback_font,
			Vector2(-8, -size.y - 34),
			"!",
			HORIZONTAL_ALIGNMENT_CENTER,
			16,
			32,
			Color("ff3b3b")
		)


func _draw_body(col: Color) -> void:
	draw_rect(Rect2(-size.x / 2.0, -size.y, size.x, size.y), col)
	draw_rect(Rect2(facing * size.x * 0.25 - 4.0, -size.y + 12.0, 8.0, 8.0), Color("1b0f14"))
