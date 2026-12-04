class_name Projectile
extends Hitbox
## Hitbox que voa em linha reta e some ao acertar um alvo ou uma parede.

var velocity := Vector2.ZERO
var lifetime := 1.2
var color := Color("9be36a")


func _ready() -> void:
	set_collision_mask_value(1, true)
	body_entered.connect(func(_body: Node2D) -> void: queue_free())
	hit_landed.connect(func(_target: Hurtbox) -> void: queue_free())
	rotation = velocity.angle()
	activate()


func _physics_process(delta: float) -> void:
	position += velocity * delta
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()
		return
	super(delta)


func _draw() -> void:
	# Desenha apontando para +x; a rotação do nó aponta para onde ele voa.
	draw_line(Vector2(-20, 0), Vector2(4, 0), color, 4.0)
	draw_colored_polygon(PackedVector2Array([Vector2(12, 0), Vector2(2, -6), Vector2(2, 6)]), color)
