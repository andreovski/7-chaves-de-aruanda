class_name TrainingDummy
extends CharacterBody2D
## Boneco de treino: apanha, é empurrado, mostra o dano, carrega tags de status
## e "morre" (volta com a vida cheia) para testar o contágio do Contaminado.

const SIZE := Vector2(44, 88)

@export var max_health := 120
@export var regen_delay := 2.5

var health := 0
var status: StatusEffects

var _gravity := 2400.0
var _flash := 0.0
var _since_hit := 0.0


func _ready() -> void:
	add_to_group("enemies")
	collision_layer = 0
	collision_mask = 0
	set_collision_layer_value(3, true)
	set_collision_mask_value(1, true)

	var body_shape := CollisionShape2D.new()
	var body_rect := RectangleShape2D.new()
	body_rect.size = SIZE
	body_shape.shape = body_rect
	body_shape.position = Vector2(0, -SIZE.y / 2.0)
	add_child(body_shape)

	var hurtbox := Hurtbox.new()
	hurtbox.set_collision_layer_value(5, true)
	var hurt_shape := CollisionShape2D.new()
	var hurt_rect := RectangleShape2D.new()
	hurt_rect.size = SIZE
	hurt_shape.shape = hurt_rect
	hurt_shape.position = Vector2(0, -SIZE.y / 2.0)
	hurtbox.add_child(hurt_shape)
	add_child(hurtbox)
	hurtbox.hurt.connect(_on_hurt)

	status = StatusEffects.new()
	status.name = "StatusEffects"
	add_child(status)
	status.status_damage.connect(_on_status_damage)

	health = max_health


func _physics_process(delta: float) -> void:
	velocity.y = minf(velocity.y + _gravity * delta, 1000.0)
	velocity.x = move_toward(velocity.x, 0.0, 1800.0 * delta)
	move_and_slide()
	_flash = maxf(_flash - delta, 0.0)
	_since_hit += delta
	if _since_hit >= regen_delay and health < max_health:
		health = max_health
	queue_redraw()


func _on_hurt(hit: Dictionary) -> void:
	var result := status.process_hit(hit)
	var amount: int = result["damage"]
	var dir: float = result["direction"]
	var knockback: float = result["knockback"]
	velocity.x = dir * knockback
	if knockback > 400.0:
		velocity.y = -240.0
	var tint := Color("f2d04b") if result["crit"] else Color.WHITE
	_take_damage(amount, tint)
	if result["burst"]:
		# Sinergia Marcado + Contaminado: explosão de peste em volta.
		StatusEffects.affect_area(
			get_tree(), global_position, 144.0, self, 12, StatusEffects.CONTAMINADO, 4.0
		)
		Juice.shake(0.3)


func _on_status_damage(amount: int, tag: String) -> void:
	_take_damage(amount, StatusEffects.color_of(tag))


## Chamado por explosões, contágio e pela suprema.
func receive_area_effect(damage: int, tag: String, duration: float) -> void:
	status.apply(tag, duration)
	if damage > 0:
		_take_damage(damage, Color("ffe9a8"))


func _take_damage(amount: int, tint: Color) -> void:
	health -= amount
	_since_hit = 0.0
	_flash = 0.08
	DamageNumber.spawn(get_parent(), global_position + Vector2(0, -SIZE.y - 12), amount, tint)
	if health <= 0:
		_die()


func _die() -> void:
	# Contágio: morrer contaminado passa a tag para quem está perto.
	if status.has(StatusEffects.CONTAMINADO):
		StatusEffects.affect_area(
			get_tree(), global_position, 160.0, self, 0, StatusEffects.CONTAMINADO, 4.0
		)
	status.clear()
	health = max_health


func _draw() -> void:
	var col := Color.WHITE if _flash > 0.0 else Color("7a5c3e")
	draw_rect(Rect2(-SIZE.x / 2.0, -SIZE.y, SIZE.x, SIZE.y), col)
	var ratio := float(health) / float(max_health)
	draw_rect(Rect2(-28, -SIZE.y - 12, 56, 6), Color(0.1, 0.1, 0.1))
	draw_rect(Rect2(-28, -SIZE.y - 12, 56.0 * ratio, 6), Color("e0b84a"))
	var i := 0
	for tag: String in status.active:
		draw_circle(Vector2(-20 + i * 14, -SIZE.y - 24), 5.0, StatusEffects.color_of(tag))
		i += 1
