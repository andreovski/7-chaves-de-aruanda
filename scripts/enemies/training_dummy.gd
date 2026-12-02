class_name TrainingDummy
extends CharacterBody2D
## Boneco de treino: apanha, é empurrado, mostra o dano e recupera a vida sozinho.

const SIZE := Vector2(22, 44)

@export var max_health := 300
@export var regen_delay := 2.5

var health := 0

var _gravity := 1200.0
var _flash := 0.0
var _since_hit := 0.0


func _ready() -> void:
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

	health = max_health


func _physics_process(delta: float) -> void:
	velocity.y = minf(velocity.y + _gravity * delta, 500.0)
	velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
	move_and_slide()
	_flash = maxf(_flash - delta, 0.0)
	_since_hit += delta
	if _since_hit >= regen_delay and health < max_health:
		health = max_health
	queue_redraw()


func _on_hurt(hit: Dictionary) -> void:
	var amount: int = hit["damage"]
	var dir: float = hit["direction"]
	var knockback: float = hit["knockback"]
	health -= amount
	if health <= 0:
		health = max_health
	_since_hit = 0.0
	_flash = 0.08
	velocity.x = dir * knockback
	if knockback > 200.0:
		velocity.y = -120.0
	DamageNumber.spawn(get_parent(), global_position + Vector2(0, -SIZE.y - 6), amount)


func _draw() -> void:
	var col := Color.WHITE if _flash > 0.0 else Color("7a5c3e")
	draw_rect(Rect2(-SIZE.x / 2.0, -SIZE.y, SIZE.x, SIZE.y), col)
	var ratio := float(health) / float(max_health)
	draw_rect(Rect2(-14, -SIZE.y - 6, 28, 3), Color(0.1, 0.1, 0.1))
	draw_rect(Rect2(-14, -SIZE.y - 6, 28.0 * ratio, 3), Color("e0b84a"))
